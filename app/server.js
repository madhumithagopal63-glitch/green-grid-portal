'use strict';

const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const { randomUUID } = require('node:crypto');

const VERSION = process.env.APP_VERSION || require('../package.json').version;
const PUBLIC_DIR = path.join(__dirname, '..', 'public');
const facilities = Object.freeze([
  Object.freeze({ name: 'Coimbatore Solar Park', generationKw: 480, targetKw: 500, status: 'Operational' }),
  Object.freeze({ name: 'Madurai Solar Park', generationKw: 210, targetKw: 350, status: 'Warning' }),
  Object.freeze({ name: 'Tirunelveli Solar Park', generationKw: 0, targetKw: 400, status: 'Offline' })
]);

function writeJson(res, statusCode, body) {
  res.writeHead(statusCode, { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' });
  res.end(JSON.stringify(body));
}

function createServer({ failureMode = () => process.env.APP_FAIL === 'true', logger = console } = {}) {
  const metrics = { requests: 0, errors: 0, totalResponseMs: 0 };

  return http.createServer((req, res) => {
    const startedAt = process.hrtime.bigint();
    const suppliedId = req.headers['x-request-id'];
    const requestId = typeof suppliedId === 'string' && /^[\w.-]{1,80}$/.test(suppliedId)
      ? suppliedId
      : randomUUID();
    res.setHeader('x-request-id', requestId);

    const finish = (statusCode) => {
      const durationMs = Number(process.hrtime.bigint() - startedAt) / 1e6;
      metrics.requests += 1;
      metrics.errors += statusCode >= 500 ? 1 : 0;
      metrics.totalResponseMs += durationMs;
      logger.log(JSON.stringify({
        level: statusCode >= 500 ? 'error' : 'info',
        requestId,
        method: req.method,
        path: req.url,
        statusCode,
        durationMs: Number(durationMs.toFixed(2))
      }));
    };
    res.once('finish', () => finish(res.statusCode));

    if (req.method === 'GET' && req.url === '/health') {
      const failed = failureMode();
      return writeJson(res, failed ? 503 : 200, {
        status: failed ? 'unhealthy' : 'healthy',
        version: VERSION,
        requestId
      });
    }

    if (req.method === 'GET' && req.url === '/version') {
      return writeJson(res, 200, { version: VERSION });
    }

    if (req.method === 'GET' && req.url === '/api/facilities') {
      return writeJson(res, 200, { facilities });
    }

    if (req.method === 'GET' && req.url === '/api/summary') {
      return writeJson(res, 200, {
        totalFacilities: facilities.length,
        totalGenerationKw: facilities.reduce((sum, facility) => sum + facility.generationKw, 0),
        facilitiesOffline: facilities.filter((facility) => facility.status === 'Offline').length
      });
    }

    if (req.method === 'GET' && req.url === '/metrics') {
      const averageResponseMs = metrics.requests === 0 ? 0 : metrics.totalResponseMs / metrics.requests;
      res.writeHead(200, { 'content-type': 'text/plain; version=0.0.4; charset=utf-8' });
      return res.end([
        '# HELP greengrid_http_requests_total Total HTTP requests served.',
        '# TYPE greengrid_http_requests_total counter',
        `greengrid_http_requests_total ${metrics.requests}`,
        '# HELP greengrid_http_errors_total HTTP 5xx responses served.',
        '# TYPE greengrid_http_errors_total counter',
        `greengrid_http_errors_total ${metrics.errors}`,
        '# HELP greengrid_http_response_time_ms_avg Average HTTP response time in milliseconds.',
        '# TYPE greengrid_http_response_time_ms_avg gauge',
        `greengrid_http_response_time_ms_avg ${averageResponseMs.toFixed(2)}`,
        ''
      ].join('\n'));
    }

    if (req.method === 'GET' && (req.url === '/' || req.url === '/index.html')) {
      res.writeHead(200, { 'content-type': 'text/html; charset=utf-8' });
      return fs.createReadStream(path.join(PUBLIC_DIR, 'index.html')).pipe(res);
    }

    if (req.method === 'GET' && req.url === '/styles.css') {
      res.writeHead(200, { 'content-type': 'text/css; charset=utf-8' });
      return fs.createReadStream(path.join(PUBLIC_DIR, 'styles.css')).pipe(res);
    }

    return writeJson(res, 404, { error: 'Not found', requestId });
  });
}

if (require.main === module) {
  const port = Number.parseInt(process.env.PORT || '3000', 10);
  if (!Number.isInteger(port) || port < 1 || port > 65535) {
    throw new Error('PORT must be an integer between 1 and 65535');
  }
  const server = createServer();
  server.listen(port, '0.0.0.0', () => {
    console.log(JSON.stringify({ level: 'info', message: 'GreenGrid portal started', port, version: VERSION }));
  });
}

module.exports = { createServer, facilities };
