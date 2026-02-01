---
lineNumbers: false
info: |
  ## How Does the Internet Work?
  Workshop slides.
drawings:
  persist: false
transition: slide-left
title: How Does the Internet Work?
mdc: true
---

# How Does the Internet Work?

From URL to Rendered Page

---
layout: two-cols-header
---

# Workshop Overview

**Duration:** 2 hours | **Format:** Hands-on with live demos

::left::

### What we'll cover
- **Part 0:** What is the Internet?
- **Part 1:** URL Anatomy
- **Part 2:** DNS Resolution (`dig`)
- **Part 3:** IP Routing & BGP (`traceroute`)
- **Part 4:** TLS & CDNs (`curl`)
- **Part 5:** Browser Behavior (CORS & Perf)

::right::

### Technical Requirements
- Terminal with `dig`, `traceroute`, `curl`
- Browser DevTools
- Curiosity!


---
layout: center
---

# Part 0: What is the internet?

<v-click>

## The internet is a set of protocols

</v-click>

---
layout: two-cols-header
---

# Who Runs the Internet?

Governance and Administration: ICANN & IANA

::left::

### ICANN
*Internet Corporation for Assigned Names and Numbers*

- Non-profit organization that coordinates the Internet's unique identifiers.
- Manages the **Root Server** system.
- Policy development for TLDs (Top-Level Domains).

::right::

### IANA
*Internet Assigned Numbers Authority*

- A function/department within ICANN.
- **DNS Root Zone:** Manages the "top" of the DNS tree.
- **IP Addressing:** Allocates blocks to Regional Registries (RIRs).
- **Protocol Registry:** Manages port numbers (e.g., 80, 443).

---
layout: two-cols-header
---

# RFCs & Internet Working Groups

How the Internet evolves

::left::

### RFCs
*Request for Comments*

- Living documentation of Internet standards
- Peer-reviewed technical specifications
- Examples:
  - **RFC 2616:** HTTP/1.1
  - **RFC 9110:** HTTP Semantics
  - **RFC 8446:** TLS 1.3

::right::

### IETF
*Internet Engineering Task Force*

- Open community developing Internet standards
- Organized into Working Groups (WGs)
- **IESG:** Internet Engineering Steering Group
- Anyone can participate & propose standards

---
layout: two-cols-header
---

# HTML & Browser Standards

Who decides what HTML can do?

::left::

### W3C vs WHATWG
- **W3C:** Formal standardization
- **WHATWG:** Living standards (browser vendors)
- Reality: Browsers lead, specs follow

::right::

### Key Bodies
- **W3C/WHATWG:** HTML, CSS
- **TC39:** JavaScript
- **Khronos:** WebGL, WebXR

---
layout: center
class: text-center
---

# Part 1: URL Anatomy

What exactly are we typing?

---

# Deconstructing the URL

```
https://www.example.com:443/path/to/resource?query=param#fragment
|_____|  |__________________|___|  |_______________||__________|
Scheme        Host          Port      Path          Query Fragment
```

**Key points:**
- **Scheme:** Protocol (http/https)
- **Host:** Domain name → resolved by DNS
- **Port:** 443 (HTTPS default)
- **Fragment:** Never sent to server (client-side only!)

---
layout: section
---

# Part 2: DNS Resolution

The Phonebook of the Internet

A global distributed cooperative database

---

# DNS Hierarchy

```
www.example.com.
         |
     ┌───┼───┐
     ▼   ▼   ▼
   Root  TLD  Authoritative
    |    |     |
  ICANN Verisign  Your registrar
```

**3 levels of servers:**
1. **Root (`.`)** → Tells you who handles `.com`
2. **TLD (`.com`)** → Tells you who handles `example.com`
3. **Authoritative** → Tells you the actual IP address

---
layout: two-cols-header
---

# Exploring TLDs

There are over 1,500 Top-Level Domains today.

::left::

### gTLDs & New gTLDs
*Generic*
- `.com`, `.org`, `.net`
- `.wtf`, `.pizza`, `.dev`

::right::

### ccTLDs
*Country Code*
- `.io` (British Indian Ocean Territory)
- `.uk` (United Kingdom)
- `.de` (Germany)

<p class="note">Fun fact: .io and .ai are technically country codes but are used globally by tech companies.</p>

---
layout: two-cols-header
---

# Record Types

Different records for different needs.

[List of DNS record types](https://en.wikipedia.org/wiki/List_of_DNS_record_types)

::left::

### Common Records
- **A**: IPv4 Address
- **AAAA**: IPv6 Address
- **CNAME**: Canonical Name (Alias)
- **NS**: Nameserver
- **MX**: Mail Exchange

::right::

### TXT Records
Arbitrary Text Data
- **Verification:** `google-site-verification=...`
- **SPF:** `v=spf1 include:_spf.google.com ~all`
- **DKIM/DMARC:** Email security.

---

# Live Demo: `dig +trace`

Let's trace the resolution path for a domain.

```bash
# Hands-on: Trace the DNS resolution
dig +trace www.google.com
```

<v-click>

### Look for:
1.  Root servers returning TLD NS
2.  TLD servers returning Authoritative NS
3.  Authoritative NS returning the A record

</v-click>

---

# Visualizing DNS

See the full resolution tree.

### DNS Squish
[http://dns.squish.net/](http://dns.squish.net/)

- Visualizes the delegation path from Root -> TLD -> Authoritative.
- Helps debug misconfigured delegations.
- Shows exactly which servers are being queried.

<div class="note" >

Different clients often see different DNS topology and answers!

</div>

---

# DNS Caching Layers

Browser → OS → Router → ISP → Internet

Each layer caches answers to avoid repeated queries.

**Check your caches:**
- Browser: `chrome://net-internals/#dns`
- macOS: `mDNSResponder`
- Linux: `sudo resolvectl show-cache`
- Public resolvers: 8.8.8.8, 1.1.1.1

---
layout: two-cols-header
---

# TTL & Negative Caching

How long do DNS answers stick around?

::left::

### Time To Live (TTL)
- **What:** How long a resolver can cache an answer (in seconds)
- **Common values:**
  - 300 (5 min): Frequently changing IPs
  - 3600 (1 hour): Standard
  - 86400 (24 hours): Stable infrastructure
- **Tradeoff:** Low TTL = faster updates, more queries; High TTL = fewer queries, slower propagation

::right::

### Negative Caching & Zone Serial
- **NXDOMAIN:** "Domain doesn't exist" is also cached (usually ~300s)
- **Zone Serial:** Version number in SOA record
  - Incremented when zone is updated
  - Replicas use it to detect zone changes
  - Format: YYYYMMDDNN (e.g., 2025012601)

---

# Secure DNS (DoH)

Traditional DNS is unencrypted (UDP 53).

### DNS over HTTPS (DoH)
- Encrypts DNS queries inside HTTPS traffic (Port 443).
- Prevents ISPs from seeing which domains you visit.

### Browser Implementation
- Modern browsers (Chrome, Firefox) have built-in DoH clients.
- **Implication:** The browser might ignore your OS/Router DNS settings!
- *Check your browser settings:* `Privacy and security` -> `Use Secure DNS`.

---
layout: two-cols-header
---

# DNS and Your Backend

Backend apps have their own DNS caches!

::left::

### Browser vs Backend
- **Browser cache:** What we covered
- **Backend cache:** Separate, independent
- Apps don't share the browser's DNS answers

::right::

### Key Gotcha
DNS changes don't propagate instantly to backends.

Example:
- `api.example.com` → Browser sees 1.2.3.4
- `api.example.com` → Backend sees 1.2.3.5 ✗

---

# Backend DNS: The JVM Trap

Java caches DNS **forever** by default.

```bash
# Check your JVM settings
java -Dsun.net.inetaddr.ttl=60 MyApp
```

Other platforms vary. Kubernetes adds **another** resolver layer (CoreDNS).

**Plan for DNS changes** during deployments!

---
layout: section
---

# Part 3: IP Routing & BGP

How packets find their way

---

# Routing & Autonomous Systems (AS)

The internet is a "network of networks".

- **Autonomous System (AS):** A collection of IP networks under a single policy (e.g., an ISP, a University, a Tech Giant).
- **BGP (Border Gateway Protocol):** The protocol used to exchange routing information between AS.

### Geography $\neq$ Topology
Packets don't always take the shortest physical path. They follow the path of business agreements (peering/transit).

---
layout: two-cols-header
---

# Geography vs. Topology

Why does my traffic go to London via Amsterdam?

::left::

### Physical World
- **Distance:** London -> Manchester (~200 miles)
- **Path:** Direct rail/road links.

::right::

### Network World
- **Path:** London -> Amsterdam -> Manchester (~800 miles)
- **Why?**
  - **Peering:** ISPs exchange traffic at major Internet Exchange Points (IXPs) like AMS-IX (Amsterdam).
  - **Capacity:** Submarine cables are the "highways".

---
layout: image-right
image: https://upload.wikimedia.org/wikipedia/commons/thumb/d/d2/Internet_map_1024.jpg/1200px-Internet_map_1024.jpg
backgroundSize: cover
---

- [Internet infrastracture map](https://map.kmcd.dev/?year=2025)
- [Infrastracture connectivity map](https://bbmaps.itu.int/bbmaps/)

Submarine cables make up most of the internet backbone

<Youtube id="1ex7uTQf4bQ" height="300" width="400" />

---

# The Internet Backbone

Who connects the networks?

### Tier 1 Networks (The "Big Boys")
- Networks that can reach every other network on the Internet *without paying for transit*.
- Examples: Level3 (Lumen), Telia, NTT, Tata.
- They trade traffic exclusively via **Settlement-Free Peering**.

### Tier 2 & 3
- **Tier 2:** Pays for some transit, peers for other traffic.
- **Tier 3:** Strictly purchases transit (e.g., your home ISP, small datacenter).

---

# Live Demo: `traceroute`

Follow the hops from your machine to the server.

```bash
# macOS / Linux
traceroute google.com

# Windows
tracert google.com
```

<div class="note">
Note: Some hops might show `* * *` if they block ICMP packets.
</div>

---

# BGP Looking Glass

View the network from the outside in.

### What is a Looking Glass?
A server on a remote network that allows you to run `ping`, `traceroute`, and `show ip bgp` commands from *their* perspective.

### Useful for:
- Verifying if your advertised routes are visible globally.
- Troubleshooting connectivity issues from specific regions.

**Try it:** [Hurricane Electric Looking Glass](http://lg.he.net/)

---
layout: section
---

# Part 4: TLS & CDNs

Security and Speed

---
layout: two-cols-header
---

# TLS & PKI: The Problem

Why do we need certificates?

::left::

### The Problem: Man-in-the-Middle (MITM)
- You connect to `bank.com` but how do you know it's actually the bank?
- Without TLS, an attacker on your WiFi could intercept traffic
- Could impersonate any server on the network

### What TLS Solves
- **Encryption:** No one can read your data in transit
- **Authentication:** Proves the server is who it claims to be
- **Integrity:** Data can't be modified without detection

::right::

### How It Works
- Server has a **private key** (secret)
- Server has a **public certificate** (shared with you)
- Certificate is **cryptographically signed** by a trusted authority
- Your browser verifies the signature

---
layout: two-cols-header
---

# The Certificate Trust Chain

Browsers trust certificates through a chain.

::left::

### 3 Levels
1. **Root CA** (pre-installed in OS)
2. **Intermediate CA** (signs your cert)
3. **Your Certificate** (on your server)

::right::

### Why a Chain?
- Root CA stays offline (secure)
- Intermediate CA can be revoked if hacked
- Simple but powerful

---

# Let's Encrypt: Free HTTPS

Automated certificate management for everyone.

- **90-day certificates** (forces automation)
- **Free and open-source**
- Powers ~43% of websites
- **ACME protocol** handles renewals automatically

```bash
certbot renew  # That's it!
```

---

# TLS Handshake Cost

HTTPS adds a "handshake" before data transfer.

1.  **TCP Handshake** (SYN, SYN-ACK, ACK) - 1 RTT
2.  **TLS Handshake** (ClientHello, ServerHello, Key Exchange) - 1-2 RTT
3.  **Data Transfer**

### Latency Matters
If RTT is 100ms:
- TCP Connect: 100ms
- TLS Setup: ~200ms
- **Total Overhead:** ~300ms before first byte!

---

# The Latency Surprise

**It's not just distance.**

Speed of light: ~200,000 km/s
London ↔ NYC: ~55ms RTT

But physics is fast. **Processing delays** are the real killer:
- Router queuing (Bufferbloat)
- Network congestion
- Packet retransmission

**Rule of thumb:** A 10km path through bad routers is slower than a 1000km direct link.

---

# How CDNs Help

Content Delivery Networks (CDNs) move the "server" closer to you.

- **Edge Termination:** TCP/TLS connections terminate at a nearby PoP (Point of Presence).
- **GeoDNS:** DNS resolves to the closest IP based on your location.
- **SNI (Server Name Indication):** Allows multiple certs on one IP.

---

# CDN Architecture: Browser → PoP → Origin

```mermaid
graph LR
    Browser["🖥️ Browser<br/>(Your Machine)"]
    PoP["🌐 CDN PoP<br/>(Edge Server)"]
    Origin["🏢 Origin Server<br/>(Real Data Center)"]

    Browser -->|Request + DNS GeoDNS| PoP
    PoP -->|Cache Hit?<br/>Serve Locally| Browser
    PoP -->|Cache Miss<br/>Fetch from Origin| Origin
    Origin -->|Response| PoP
    PoP -->|Cache & Forward| Browser

    style Browser fill:#e1f5ff
    style PoP fill:#fff3e0
    style Origin fill:#f3e5f5
```

**Key Points:**
- Browser connects to nearest PoP (low latency)
- PoP terminates TLS connection (no long crypto over internet backbone)
- PoP caches content (repeat requests are fast)
- Only cache misses go to distant origin

---

# Live Demo: `curl -w`

Measure the timing phases.

```bash
# Create a format file or use this one-liner
curl -w "DNS: %{time_namelookup} \
TCP: %{time_connect} \
TLS: %{time_appconnect} \
Total: %{time_total}\\n" \
-o /dev/null -s https://www.google.com
```

Compare a site served via CDN vs. a distant origin server.

---
layout: section
---

# Part 5A: Browser - CORS

Cross-Origin Resource Sharing

---

# Same-Origin Policy (SOP)

A security mechanism that restricts how a document or script loaded from one origin can interact with a resource from another origin.

**Origin** = Protocol + Host + Port

| URL | Origin | Same Origin? |
| --- | --- | --- |
| `https://a.com` | `https://a.com:443` | ✅ |
| `http://a.com` | `http://a.com:80` | ❌ (Protocol) |
| `https://a.com:8080` | `https://a.com:8080` | ❌ (Port) |
| `https://b.com` | `https://b.com:443` | ❌ (Host) |

---
layout: two-cols-header
---

# CORS Headers

To allow cross-origin requests, the server must explicitly allow it.

::left::

### Simple Requests
*GET, POST, HEAD*

Browser sends Origin. Server responds with:
- `Access-Control-Allow-Origin: https://my-site.com`

::right::

### Preflight Requests
*OPTIONS*

For complex requests (custom headers, JSON):
1.  Browser sends `OPTIONS` request.
2.  Server approves methods/headers.
3.  Browser sends actual request.

---

# Live Demo: `fetch()` & Preflight

Open your Browser DevTools Console.

```javascript
// This might fail if the server doesn't allow your origin
fetch('https://api.example.com/data', {
  method: 'POST',
  headers: {
    'Content-Type': 'application/json'
  },
  body: JSON.stringify({ a: 1 })
})
.then(res => res.json())
.then(console.log)
.catch(console.error);
```

Watch the **Network Tab** for the `OPTIONS` request.

---
layout: section
---

# Part 5B: Browser - Performance

(Optional)

---

# Browser Optimization: The Basics

### Connection Limits
Browsers limit to ~6 parallel connections per domain.

**Solution:** HTTP/2 multiplexes many requests over one connection.

### Caching Headers
```
Cache-Control: max-age=3600      # Cache for 1 hour
ETag: "abc123"                   # Check if file changed
If-None-Match: "abc123" → 304    # Not modified, use cache
```

DevTools tip: Check the **Network tab** to see what's cached.

---
layout: end
---

# Wrap-up

The journey of a packet is complex!

Questions?