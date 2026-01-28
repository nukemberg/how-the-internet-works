# Workshop: How Does the Internet Work?

**Duration:** 2 hours | **Target:** Backend/Frontend/Fullstack engineers | **Format:** Hands-on with live demos

The workshop will be guided with slides (slides.md - uses sli.dev)

## Slides
- Avoid custom HTML/CSS formatting - use [Slidev layouts](https://sli.dev/builtin/layouts) whenever possible
- If asked to add diagrams, generate inline mermaid diagrams or generate SVG images

## Summary
Practical workshop exploring internet infrastructure from URL to rendered page. Covers DNS resolution, IP routing, TLS/CDN architecture, and browser behavior (especially CORS). Uses live demos with traceroute, dig, curl, and browser dev tools against a real server.

## Outline
**Part 0: What is the Internet?** (5 min)
- The internet is a set of protocols
- The internet is a global network of interconnected computers and servers
- Who runs the internet?

**Part 1: URL Anatomy** (5 min)
- Break down: scheme, DNS, port, path, query, fragment

**Part 2: DNS Resolution** (25-30 min)
- `dig +trace` hands-on
- Record types: A, AAAA, CNAME
- Caching layers, IANA hierarchy
- Browser Secure DNS (DoH)

**Part 3: IP Routing & BGP** (15-20 min)
- `traceroute` demo
- Autonomous Systems
- Why geography ≠ network topology

**Part 4: TLS & CDNs** (20-25 min)
- TLS handshake cost (measure with dev tools)
- How CDNs reduce latency: edge termination, GeoDNS
- Cert handling: SNI, Let's Encrypt
- Demo: `curl -w` origin vs CDN

**Part 5A: Browser - CORS** (20-25 min) **[CORE]**
- Same-origin policy
- CORS headers and preflight
- Live demo: `fetch()` in console, watch OPTIONS request
- HTTP methods: GET, POST, OPTIONS

**Part 5B: Browser - Performance** (15-20 min) **[OPTIONAL - skip if short on time]**
- Connection limits (6-8 per domain)
- HTTP/2 multiplexing
- Caching: Cache-Control, ETags
- Dev tools exercise

**Wrap-up** (5-10 min)

## Technical Requirements
- sli.dev with code syntax highlighting
- Placeholder sections for live demos (not slides)
- Shell command examples
- Space for browser dev tools screenshots
- Minimal design, focus on content

## Demo Server
Will have a real URL/server for all examples
