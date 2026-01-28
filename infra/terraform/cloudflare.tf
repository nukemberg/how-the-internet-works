# Cloudflare DNS record for the demo server
resource "cloudflare_record" "demo" {
  zone_id = var.cloudflare_zone_id
  name    = "demo"
  type    = "A"
  content = aws_eip.web.public_ip
  ttl     = 1
  proxied = true

  comment = "Internet Workshop Demo Server"
}

output "domain" {
  value       = var.domain
  description = "Demo server domain"
}

output "cloudflare_record_id" {
  value       = cloudflare_record.demo.id
  description = "Cloudflare DNS record ID"
}
