# Quick Start - 5 Minutes to Live Demo

## 1. Set Environment Variables

```bash
export CLOUDFLARE_API_TOKEN="your-token-here"
export CLOUDFLARE_ZONE_ID="your-zone-id-here"
export AWS_REGION="me-south-1"  # Default is Doha, can override
```

Get Cloudflare API token from: https://dash.cloudflare.com/profile/api-tokens

Get zone ID from: https://dash.cloudflare.com/

## 2. Deploy

```bash
cd infra/terraform
terraform init
terraform apply
```

## 3. Wait for Server

The server takes ~1-2 minutes to start. Check DNS propagation:

```bash
dig demo.fewbytes.com
```

## 4. Test

```bash
# Open in browser
open https://demo.fewbytes.com

# Or use curl
curl https://demo.fewbytes.com

# DNS test
dig +trace demo.fewbytes.com

# Performance test
curl -w "Total: %{time_total}s\n" -o /dev/null -s https://demo.fewbytes.com
```

## Cleanup

```bash
cd infra/terraform
terraform destroy
```

## Endpoints

| URL | Purpose |
|-----|---------|
| https://demo.fewbytes.com | Main demo page |
| https://demo.fewbytes.com/api/headers | Echo request headers |
| https://demo.fewbytes.com/api/timing | Server timing info |
| https://demo.fewbytes.com/api/demo | CORS test endpoint |

## Browser Console Tests

```javascript
// Test CORS with preflight
fetch('https://demo.fewbytes.com/api/demo', {
  method: 'POST',
  headers: {'Content-Type': 'application/json'},
  body: JSON.stringify({test: 1})
}).then(r => r.json()).then(console.log)

// Check headers server received
fetch('https://demo.fewbytes.com/api/headers').then(r => r.json()).then(console.log)
```

## Troubleshooting

```bash
# Check Terraform state and outputs
cd infra/terraform
terraform show
terraform output

# View deployment plan without applying
terraform plan

# Check instance logs (requires AWS CLI configured)
aws ec2 describe-instances --region me-south-1 --filters "Name=tag:Name,Values=internet-workshop-web-server"

# SSH into instance for debugging
ssh ec2-user@<instance-public-ip>
# Then: journalctl -u demo-server -f
```
