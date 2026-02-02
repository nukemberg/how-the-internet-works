terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 4.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "internet-workshop"
      Environment = "demo"
      ManagedBy   = "terraform"
    }
  }
}

provider "cloudflare" {
  api_token = var.cloudflare_api_token
}

# VPC
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "internet-workshop-vpc"
  }
}

# Internet Gateway
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "internet-workshop-igw"
  }
}

# Public Subnet
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true

  tags = {
    Name = "internet-workshop-public-subnet"
  }
}

# Data source for availability zones
data "aws_availability_zones" "available" {
  state = "available"
}

# Route Table
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block      = "0.0.0.0/0"
    gateway_id      = aws_internet_gateway.main.id
  }

  tags = {
    Name = "internet-workshop-public-rt"
  }
}

# Route Table Association
resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# Security Group
resource "aws_security_group" "web" {
  name        = "internet-workshop-web-sg"
  description = "Security group for web server"
  vpc_id      = aws_vpc.main.id

  # HTTP
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # HTTPS
  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # SSH (for debugging)
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_cidr]
  }

  # Egress (all traffic)
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "internet-workshop-web-sg"
  }
}

# IAM Role for EC2
resource "aws_iam_role" "ec2_role" {
  name = "internet-workshop-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })
}

# IAM Role Policy for EC2 to access CloudWatch
resource "aws_iam_role_policy" "ec2_policy" {
  name = "internet-workshop-ec2-policy"
  role = aws_iam_role.ec2_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "cloudwatch:PutMetricData",
          "ec2messages:AcknowledgeMessage",
          "ec2messages:DeleteMessage",
          "ec2messages:FailMessage",
          "ec2messages:GetEndpoint",
          "ec2messages:GetMessages",
          "ec2messages:SendReply",
          "ssm:UpdateInstanceInformation"
        ]
        Resource = "*"
      }
    ]
  })
}

# IAM Instance Profile
resource "aws_iam_instance_profile" "ec2_profile" {
  name = "internet-workshop-ec2-profile"
  role = aws_iam_role.ec2_role.name
}

# Get latest Amazon Linux 2 AMI
data "aws_ami" "amazon_linux_2" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

# Generate SSH key pair for provisioning
resource "tls_private_key" "deployer" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "aws_key_pair" "deployer" {
  key_name   = "internet-workshop-deployer"
  public_key = tls_private_key.deployer.public_key_openssh
}

# User data script to set up the server
locals {
  user_data = <<-EOF
              #!/bin/bash
              set -e
              echo "Starting setup..." | systemd-cat -t bootstrap

              # Update system
              yum update -y | systemd-cat -t bootstrap

              # Install Node.js 16 (compatible with Amazon Linux 2 glibc 2.26)
              curl -fsSL https://nodejs.org/dist/v16.20.2/node-v16.20.2-linux-x64.tar.xz | tar -xJ -C /usr/local --strip-components=1 >> /var/log/setup.log 2>&1
              echo "Node.js installed: $(node --version)" | systemd-cat -t bootstrap

              # Create app directory
              mkdir -p /opt/demo-server
              cd /opt/demo-server

              # Create systemd service
              cat > /etc/systemd/system/demo-server.service <<'SERVICEEOF'
[Unit]
Description=Internet Workshop Demo Server
After=network.target

[Service]
Type=simple
User=ec2-user
WorkingDirectory=/opt/demo-server
ExecStart=/usr/local/bin/node /opt/demo-server/server.js
Restart=always
RestartSec=10
StandardOutput=journal
StandardError=journal
Environment="NODE_ENV=production"
Environment="PORT=3000"

[Install]
WantedBy=multi-user.target
SERVICEEOF

              # Set permissions
              chown -R ec2-user:ec2-user /opt/demo-server

              # Enable service (will start after files are uploaded)
              systemctl daemon-reload >> /var/log/setup.log 2>&1
              systemctl enable demo-server >> /var/log/setup.log 2>&1

              # Install Nginx
              amazon-linux-extras install -y nginx1 >> /var/log/setup.log 2>&1

              # Disable default server block in nginx.conf
              sed -i '38,55s/^/#/' /etc/nginx/nginx.conf

              # Create webroot for Let's Encrypt validation
              mkdir -p /var/www/certbot

              # Create initial nginx config (HTTP only, for Let's Encrypt validation)
              cat > /etc/nginx/conf.d/demo-server.conf <<'NGINXEOF'
upstream demo_server {
    server 127.0.0.1:3000;
}

server {
    listen 80;
    listen [::]:80;
    server_name demo.fewbytes.com demo1.fewbytes.com;

    # Let's Encrypt validation
    location /.well-known/acme-challenge/ {
        root /var/www/certbot;
    }

    location / {
        proxy_pass http://demo_server;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
NGINXEOF

              # Enable and start Nginx
              systemctl enable nginx >> /var/log/setup.log 2>&1
              systemctl start nginx >> /var/log/setup.log 2>&1

              # Install Certbot
              yum install -y certbot >> /var/log/setup.log 2>&1

              # Wait for DNS to propagate and nginx to be ready
              sleep 10

              # Get Let's Encrypt certificate
              certbot certonly --webroot -w /var/www/certbot \
                -d demo.fewbytes.com -d demo1.fewbytes.com \
                --non-interactive --agree-tos \
                --email noreply@fewbytes.com >> /var/log/setup.log 2>&1

              # Update nginx config with HTTPS
              cat > /etc/nginx/conf.d/demo-server.conf <<'NGINXEOF'
upstream demo_server {
    server 127.0.0.1:3000;
}

# HTTP - redirect to HTTPS
server {
    listen 80;
    listen [::]:80;
    server_name demo.fewbytes.com demo1.fewbytes.com;

    # Let's Encrypt validation
    location /.well-known/acme-challenge/ {
        root /var/www/certbot;
    }

    # Redirect all other traffic to HTTPS
    location / {
        return 301 https://$host$request_uri;
    }
}

# HTTPS - demo.fewbytes.com
server {
    listen 443 ssl;
    listen [::]:443 ssl;
    http2 on;
    server_name demo.fewbytes.com;

    # SSL certificate
    ssl_certificate /etc/letsencrypt/live/demo.fewbytes.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/demo.fewbytes.com/privkey.pem;

    # SSL configuration
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers 'ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:DHE-RSA-AES128-GCM-SHA256:DHE-RSA-AES256-GCM-SHA384';
    ssl_prefer_server_ciphers off;
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 10m;

    # Security headers
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;

    location / {
        proxy_pass http://demo_server;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}

# HTTPS - demo1.fewbytes.com (CORS demo)
server {
    listen 443 ssl;
    listen [::]:443 ssl;
    http2 on;
    server_name demo1.fewbytes.com;

    # SSL certificate
    ssl_certificate /etc/letsencrypt/live/demo.fewbytes.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/demo.fewbytes.com/privkey.pem;

    # SSL configuration
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers 'ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:DHE-RSA-AES128-GCM-SHA256:DHE-RSA-AES256-GCM-SHA384';
    ssl_prefer_server_ciphers off;
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 10m;

    # Security headers
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;

    location / {
        proxy_pass http://demo_server;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
NGINXEOF

              # Reload nginx with HTTPS config
              systemctl reload nginx >> /var/log/setup.log 2>&1

              echo "Setup complete with HTTPS" | systemd-cat -t bootstrap
              EOF
}

# EC2 Instance
resource "aws_instance" "web" {
  ami                    = data.aws_ami.amazon_linux_2.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  iam_instance_profile   = aws_iam_instance_profile.ec2_profile.name
  security_groups        = [aws_security_group.web.id]
  user_data              = base64encode(local.user_data)
  user_data_replace_on_change = true
  key_name               = aws_key_pair.deployer.key_name

  tags = {
    Name = "internet-workshop-web-server"
  }

  root_block_device {
    volume_size           = 8
    volume_type           = "gp3"
    delete_on_termination = true
    encrypted             = false
  }

  monitoring = true

  depends_on = [aws_internet_gateway.main]

  # Wait for user_data to complete and upload demo files
  provisioner "remote-exec" {
    inline = [
      "for i in {1..30}; do [ -d /opt/demo-server ] && break || sleep 2; done",
      "ls -la /opt/demo-server/"
    ]

    connection {
      type        = "ssh"
      user        = "ec2-user"
      private_key = tls_private_key.deployer.private_key_pem
      host        = self.public_ip
      timeout     = "5m"
    }
  }

  provisioner "file" {
    source      = "${path.module}/../../demo-server/index.html"
    destination = "/tmp/index.html"

    connection {
      type        = "ssh"
      user        = "ec2-user"
      private_key = tls_private_key.deployer.private_key_pem
      host        = self.public_ip
      timeout     = "2m"
    }
  }

  provisioner "file" {
    source      = "${path.module}/../../demo-server/server.js"
    destination = "/tmp/server.js"

    connection {
      type        = "ssh"
      user        = "ec2-user"
      private_key = tls_private_key.deployer.private_key_pem
      host        = self.public_ip
      timeout     = "2m"
    }
  }

  provisioner "remote-exec" {
    inline = [
      "sudo mv /tmp/index.html /opt/demo-server/index.html",
      "sudo mv /tmp/server.js /opt/demo-server/server.js",
      "sudo chown ec2-user:ec2-user /opt/demo-server/*",
      "sudo chmod +x /opt/demo-server/server.js",
      "sudo systemctl restart demo-server"
    ]

    connection {
      type        = "ssh"
      user        = "ec2-user"
      private_key = tls_private_key.deployer.private_key_pem
      host        = self.public_ip
      timeout     = "5m"
    }
  }
}

# Elastic IP
resource "aws_eip" "web" {
  instance = aws_instance.web.id
  domain   = "vpc"

  tags = {
    Name = "internet-workshop-eip"
  }

  depends_on = [aws_internet_gateway.main]
}

# Outputs
output "instance_public_ip" {
  value       = aws_eip.web.public_ip
  description = "Public IP of the EC2 instance"
}

output "instance_public_dns" {
  value       = aws_instance.web.public_dns
  description = "Public DNS of the EC2 instance"
}

output "vpc_id" {
  value       = aws_vpc.main.id
  description = "VPC ID"
}

output "security_group_id" {
  value       = aws_security_group.web.id
  description = "Security Group ID"
}

output "elastic_ip" {
  value       = aws_eip.web.public_ip
  description = "Elastic IP of the EC2 instance"
}

output "ssh_private_key" {
  value       = tls_private_key.deployer.private_key_pem
  description = "SSH private key for connecting to the instance"
  sensitive   = true
}
