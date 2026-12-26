const http = require('http');
const https = require('https');
const fs = require('fs');
const path = require('path');

const PORT = 5173;
const DIR = __dirname;
const FLUTTER_WEB_DIR = path.resolve(DIR, '..', 'build', 'web');

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.mjs': 'application/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.wasm': 'application/wasm',
  '.gz': 'application/gzip',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.ico': 'image/x-icon',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
  '.woff2': 'font/woff2',
};

const server = http.createServer((req, res) => {
  const fullUrl = new URL(req.url || '/', `http://127.0.0.1:${PORT}`);
  const reqPath = fullUrl.pathname;

  // Serve exact Flutter Web build under /app/*
  if (reqPath === '/app' || reqPath.startsWith('/app/')) {
    let sub = reqPath.replace(/^\/app\/?/, '');
    if (!sub) sub = 'index.html';
    const filePath = path.join(FLUTTER_WEB_DIR, sub);
    if (!filePath.startsWith(FLUTTER_WEB_DIR) || !fs.existsSync(filePath) || fs.statSync(filePath).isDirectory()) {
      res.writeHead(404);
      res.end('Flutter web asset not found: ' + sub);
      return;
    }
    const ext = path.extname(filePath).toLowerCase();
    res.writeHead(200, {
      'Content-Type': MIME[ext] || 'application/octet-stream',
      'Cache-Control': 'no-cache',
    });
    fs.createReadStream(filePath).pipe(res);
    return;
  }

  // Root serves the Samsung Galaxy S24 Ultra Live Simulator wrapping the exact Flutter app!
  const target = reqPath === '/' ? 's24ultra.html' : reqPath.replace(/^\//, '');
  const filePath = path.join(DIR, target);
  if (!filePath.startsWith(DIR) || !fs.existsSync(filePath)) {
    res.writeHead(404);
    res.end('Not found');
    return;
  }
  const ext = path.extname(filePath).toLowerCase();
  res.writeHead(200, {
    'Content-Type': MIME[ext] || 'application/octet-stream',
    'Cache-Control': 'no-cache',
  });
  fs.createReadStream(filePath).pipe(res);
});

server.listen(PORT, '127.0.0.1', () => {
  console.log(`Scentora Samsung S24 Ultra Simulator running at http://localhost:${PORT}`);
});
