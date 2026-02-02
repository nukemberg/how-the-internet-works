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

# Cloudflare DNS record for CORS demo
resource "cloudflare_record" "demo1" {
  zone_id = var.cloudflare_zone_id
  name    = "demo1"
  type    = "A"
  content = aws_eip.web.public_ip
  ttl     = 1
  proxied = true

  comment = "Internet Workshop CORS Demo Server"
}

# Redirect rule: /slides -> GitHub Pages
resource "cloudflare_ruleset" "demo_redirects" {
  zone_id     = var.cloudflare_zone_id
  name        = "Demo redirects"
  description = "Redirect /slides to GitHub Pages"
  kind        = "zone"
  phase       = "http_request_dynamic_redirect"

  rules {
    action = "redirect"
    description = "Redirect /slides to GitHub Pages"
    enabled = true
    expression = "(http.host eq \"demo.fewbytes.com\" and http.request.uri.path eq \"/slides\")"

    action_parameters {
      from_value {
        status_code = 301
        target_url {
          value = "https://nukemberg.github.io/how-the-internet-works/"
        }
        preserve_query_string = false
      }
    }
  }
}

output "domain" {
  value       = var.domain
  description = "Demo server domain"
}

output "cloudflare_record_id" {
  value       = cloudflare_record.demo.id
  description = "Cloudflare DNS record ID"
}

output "cloudflare_record_demo1_id" {
  value       = cloudflare_record.demo1.id
  description = "Cloudflare DNS record ID for demo1"
}
