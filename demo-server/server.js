#!/usr/bin/env node

const http = require('http');
const https = require('https');
const fs = require('fs');
const path = require('path');
const url = require('url');

const PORT = process.env.PORT || 3000;
const USE_HTTPS = process.env.USE_HTTPS === 'true';

// Read HTML files
const htmlPath = path.join(__dirname, 'index.html');
const htmlContent = fs.readFileSync(htmlPath, 'utf-8');
const corsHtmlPath = path.join(__dirname, 'cors-demo.html');
let corsHtmlContent = '';
try {
    corsHtmlContent = fs.readFileSync(corsHtmlPath, 'utf-8');
} catch (err) {
    console.log('cors-demo.html not found, skipping');
}

// Helper function to read request body
const getRequestBody = (req) => {
    return new Promise((resolve, reject) => {
        let body = '';
        req.on('data', chunk => body += chunk.toString());
        req.on('end', () => resolve(body));
        req.on('error', reject);
    });
};

// Create server
const requestHandler = async (req, res) => {
    const parsedUrl = url.parse(req.url, true);
    const pathname = parsedUrl.pathname;
    const query = parsedUrl.query;

    // Default security headers (not CORS)
    res.setHeader('X-Frame-Options', 'SAMEORIGIN');
    res.setHeader('X-Content-Type-Options', 'nosniff');

    // CORS endpoints with different configurations
    // 1. /api/cors/no-cors - No CORS headers (will be blocked by browser)
    if (pathname === '/api/cors/no-cors') {
        // Deliberately no CORS headers
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({
            message: 'Server responded successfully, but browser will block this!',
            method: req.method,
            timestamp: new Date().toISOString(),
            note: 'No CORS headers - request blocked by browser'
        }, null, 2));
        return;
    }

    // 2. /api/cors/simple - Simple CORS (GET only, no preflight)
    if (pathname === '/api/cors/simple') {
        res.setHeader('Access-Control-Allow-Origin', '*');
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({
            message: 'Simple CORS request - no preflight needed',
            method: req.method,
            timestamp: new Date().toISOString(),
            corsType: 'simple'
        }, null, 2));
        return;
    }

    // 3. /api/cors/preflight - Requires preflight (POST with JSON)
    if (pathname === '/api/cors/preflight') {
        if (req.method === 'OPTIONS') {
            // Handle preflight
            res.setHeader('Access-Control-Allow-Origin', '*');
            res.setHeader('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, PATCH');
            res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');
            res.setHeader('Access-Control-Max-Age', '10'); // Short cache for demo purposes
            res.writeHead(200);
            res.end();
            return;
        }

        // Actual request
        res.setHeader('Access-Control-Allow-Origin', '*');
        const body = await getRequestBody(req);
        let parsedBody = null;
        try {
            parsedBody = body ? JSON.parse(body) : null;
        } catch (e) {
            // Ignore parse errors
        }

        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({
            message: 'Preflight CORS request successful',
            method: req.method,
            timestamp: new Date().toISOString(),
            receivedData: parsedBody,
            corsType: 'preflight',
            note: 'Check Network tab for OPTIONS request'
        }, null, 2));
        return;
    }

    // 4. /api/cors/custom-headers - Requires custom header
    if (pathname === '/api/cors/custom-headers') {
        if (req.method === 'OPTIONS') {
            res.setHeader('Access-Control-Allow-Origin', '*');
            res.setHeader('Access-Control-Allow-Methods', 'GET, POST');
            res.setHeader('Access-Control-Allow-Headers', 'X-Workshop-Token, X-Custom-Header, Content-Type');
            res.setHeader('Access-Control-Max-Age', '10'); // Short cache for demo purposes
            res.writeHead(200);
            res.end();
            return;
        }

        res.setHeader('Access-Control-Allow-Origin', '*');
        const customToken = req.headers['x-workshop-token'];
        const customHeader = req.headers['x-custom-header'];

        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({
            message: 'Custom headers CORS request',
            method: req.method,
            timestamp: new Date().toISOString(),
            receivedHeaders: {
                'X-Workshop-Token': customToken || 'not provided',
                'X-Custom-Header': customHeader || 'not provided'
            },
            corsType: 'preflight-custom-headers'
        }, null, 2));
        return;
    }

    // 5. /api/cors/specific-origin - Only allows demo.fewbytes.com
    if (pathname === '/api/cors/specific-origin') {
        const origin = req.headers.origin;
        const allowedOrigin = 'https://demo.fewbytes.com';

        if (req.method === 'OPTIONS') {
            if (origin === allowedOrigin) {
                res.setHeader('Access-Control-Allow-Origin', allowedOrigin);
                res.setHeader('Access-Control-Allow-Methods', 'GET, POST');
                res.setHeader('Access-Control-Allow-Headers', 'Content-Type');
                res.setHeader('Access-Control-Max-Age', '10'); // Short cache for demo purposes
            }
            res.writeHead(200);
            res.end();
            return;
        }

        if (origin === allowedOrigin) {
            res.setHeader('Access-Control-Allow-Origin', allowedOrigin);
            res.writeHead(200, { 'Content-Type': 'application/json' });
            res.end(JSON.stringify({
                message: 'Specific origin CORS - only demo.fewbytes.com allowed',
                method: req.method,
                timestamp: new Date().toISOString(),
                allowedOrigin: allowedOrigin,
                yourOrigin: origin
            }, null, 2));
        } else {
            // No CORS headers for disallowed origins
            res.writeHead(200, { 'Content-Type': 'application/json' });
            res.end(JSON.stringify({
                message: 'Origin not allowed',
                yourOrigin: origin,
                allowedOrigin: allowedOrigin,
                note: 'Browser will block this response'
            }, null, 2));
        }
        return;
    }

    // 6. /api/cors/credentials - Requires credentials
    if (pathname === '/api/cors/credentials') {
        const origin = req.headers.origin || 'https://demo.fewbytes.com';

        if (req.method === 'OPTIONS') {
            res.setHeader('Access-Control-Allow-Origin', origin);
            res.setHeader('Access-Control-Allow-Methods', 'GET, POST');
            res.setHeader('Access-Control-Allow-Headers', 'Content-Type');
            res.setHeader('Access-Control-Allow-Credentials', 'true');
            res.setHeader('Access-Control-Max-Age', '10'); // Short cache for demo purposes
            res.writeHead(200);
            res.end();
            return;
        }

        res.setHeader('Access-Control-Allow-Origin', origin);
        res.setHeader('Access-Control-Allow-Credentials', 'true');
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({
            message: 'Credentials CORS request',
            method: req.method,
            timestamp: new Date().toISOString(),
            cookies: req.headers.cookie || 'no cookies',
            note: 'Access-Control-Allow-Credentials: true'
        }, null, 2));
        return;
    }

    // 7. /api/cors/public - Wide open CORS (existing behavior)
    if (pathname === '/api/cors/public') {
        res.setHeader('Access-Control-Allow-Origin', '*');
        res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS, PUT, DELETE');
        res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization, X-Custom-Header');
        res.setHeader('Access-Control-Max-Age', '10'); // Short cache for demo purposes

        if (req.method === 'OPTIONS') {
            res.writeHead(200);
            res.end();
            return;
        }

        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({
            message: 'Public CORS endpoint - allows all origins',
            method: req.method,
            timestamp: new Date().toISOString(),
            corsType: 'public-wildcard'
        }, null, 2));
        return;
    }

    // Set default CORS headers for other API endpoints
    res.setHeader('Access-Control-Allow-Origin', '*');
    res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS, PUT, DELETE');
    res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization, X-Custom-Header');
    res.setHeader('Access-Control-Max-Age', '10'); // Short cache for demo purposes

    // Handle preflight requests for other endpoints
    if (req.method === 'OPTIONS') {
        res.writeHead(200, { 'Content-Type': 'text/plain' });
        res.end('OK');
        return;
    }

    // API: Echo request headers
    if (pathname === '/api/headers') {
        res.writeHead(200, { 'Content-Type': 'application/json' });
        const headers = {};
        for (const [key, value] of Object.entries(req.headers)) {
            headers[key] = value;
        }
        res.end(JSON.stringify({ headers, method: req.method, url: req.url }, null, 2));
        return;
    }

    // API: Return server timing info
    if (pathname === '/api/timing') {
        const startTime = Date.now();
        setTimeout(() => {
            res.writeHead(200, { 'Content-Type': 'application/json' });
            const processingTime = Date.now() - startTime;
            res.end(JSON.stringify({
                timestamp: new Date().toISOString(),
                serverProcessingTime: processingTime + 'ms',
                uptime: process.uptime() + 's',
                environment: process.env.NODE_ENV || 'production'
            }, null, 2));
        }, 10);
        return;
    }

    // API: Demo endpoint for CORS testing
    if (pathname === '/api/demo') {
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({
            message: 'CORS request successful!',
            method: req.method,
            timestamp: new Date().toISOString(),
            success: true
        }, null, 2));
        return;
    }

    // Serve CORS demo page
    if (pathname === '/cors-demo' || pathname === '/cors-demo.html') {
        if (corsHtmlContent) {
            res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
            res.end(corsHtmlContent);
        } else {
            res.writeHead(404, { 'Content-Type': 'text/plain' });
            res.end('CORS demo page not found\n');
        }
        return;
    }

    // Serve HTML for root and other paths
    if (pathname === '/' || pathname.startsWith('/path/') || pathname === '/resource') {
        res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
        res.end(htmlContent);
        return;
    }

    // 404
    res.writeHead(404, { 'Content-Type': 'text/plain' });
    res.end('Not Found\n');
};

// Create server (HTTP or HTTPS)
let server;

if (USE_HTTPS && fs.existsSync(path.join(__dirname, 'cert.pem')) && fs.existsSync(path.join(__dirname, 'key.pem'))) {
    const options = {
        cert: fs.readFileSync(path.join(__dirname, 'cert.pem')),
        key: fs.readFileSync(path.join(__dirname, 'key.pem'))
    };
    server = https.createServer(options, requestHandler);
} else {
    server = http.createServer(requestHandler);
}

server.listen(PORT, () => {
    const protocol = USE_HTTPS ? 'HTTPS' : 'HTTP';
    console.log(`Server running at ${protocol}://localhost:${PORT}/`);
});

// Graceful shutdown
process.on('SIGTERM', () => {
    console.log('SIGTERM received, shutting down gracefully');
    server.close(() => {
        console.log('Server closed');
        process.exit(0);
    });
});
