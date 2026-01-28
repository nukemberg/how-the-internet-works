#!/usr/bin/env node

const http = require('http');
const https = require('https');
const fs = require('fs');
const path = require('path');
const url = require('url');

const PORT = process.env.PORT || 3000;
const USE_HTTPS = process.env.USE_HTTPS === 'true';

// Read HTML file
const htmlPath = path.join(__dirname, 'index.html');
const htmlContent = fs.readFileSync(htmlPath, 'utf-8');

// Create server
const requestHandler = (req, res) => {
    const parsedUrl = url.parse(req.url, true);
    const pathname = parsedUrl.pathname;
    const query = parsedUrl.query;

    // Set CORS headers for all requests
    res.setHeader('Access-Control-Allow-Origin', '*');
    res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS, PUT, DELETE');
    res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization, X-Custom-Header');
    res.setHeader('Access-Control-Max-Age', '86400');
    res.setHeader('X-Frame-Options', 'SAMEORIGIN');
    res.setHeader('X-Content-Type-Options', 'nosniff');

    // Handle preflight requests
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
