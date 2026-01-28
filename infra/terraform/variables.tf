variable "aws_region" {
  description = "AWS region"
  type        = string
#  default     = "me-south-1"
  default     = "eu-central-1"
}

variable "instance_type" {
  description = "EC2 instance type (t2.micro is free tier)"
  type        = string
  default     = "t2.micro"
}

variable "ssh_cidr" {
  description = "CIDR block for SSH access (set to your IP or 0.0.0.0/0 for testing)"
  type        = string
  default     = "0.0.0.0/0"
}

variable "cloudflare_api_token" {
  description = "Cloudflare API token"
  type        = string
  sensitive   = true
}

variable "cloudflare_zone_id" {
  description = "Cloudflare zone ID for fewbytes.com"
  type        = string
  sensitive   = true
}

variable "domain" {
  description = "Domain name for the demo server"
  type        = string
  default     = "demo.fewbytes.com"
}
