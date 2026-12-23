'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { createServer } = require('../app/server');

async function withServer(options, run) {
  const server = createServer({ logger: { log() {} }, ...options });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  const address = server.address();
  try {
    await run(`http://127.0.0.1:${address.port}`);
  } finally {
    await new Promise((resolve, reject) => server.close((error) => error ? reject(error) : resolve()));
  }
}

test('healthy service exposes health and deployed version', async () => {
  await withServer({}, async (baseUrl) => {
    const response = await fetch(`${baseUrl}/health`);
    assert.equal(response.status, 200);
    assert.deepEqual(await response.json(), { status: 'healthy', version: '1.0.0', requestId: response.headers.get('x-request-id') });
    assert.ok(response.headers.get('x-request-id'));
  });
});

test('facility data and portfolio calculations match the synthetic source data', async () => {
  await withServer({}, async (baseUrl) => {
    const facilities = await (await fetch(`${baseUrl}/api/facilities`)).json();
    const summary = await (await fetch(`${baseUrl}/api/summary`)).json();
    assert.deepEqual(facilities.facilities.map(({ name, generationKw, targetKw, status }) => ({ name, generationKw, targetKw, status })), [
      { name: 'Coimbatore Solar Park', generationKw: 480, targetKw: 500, status: 'Operational' },
      { name: 'Madurai Solar Park', generationKw: 210, targetKw: 350, status: 'Warning' },
      { name: 'Tirunelveli Solar Park', generationKw: 0, targetKw: 400, status: 'Offline' }
    ]);
    assert.deepEqual(summary, { totalFacilities: 3, totalGenerationKw: 690, facilitiesOffline: 1 });
  });
});

test('controlled failure is detectable and error metrics are exposed', async () => {
  await withServer({ failureMode: () => true }, async (baseUrl) => {
    const response = await fetch(`${baseUrl}/health`);
    assert.equal(response.status, 503);
    assert.equal((await response.json()).status, 'unhealthy');
    const metrics = await (await fetch(`${baseUrl}/metrics`)).text();
    assert.match(metrics, /greengrid_http_errors_total 1/);
    assert.match(metrics, /greengrid_http_requests_total 1/);
  });
});

test('unknown route returns a request-correlated 404', async () => {
  await withServer({}, async (baseUrl) => {
    const response = await fetch(`${baseUrl}/missing`, { headers: { 'x-request-id': 'demo-check-123' } });
    assert.equal(response.status, 404);
    assert.equal(response.headers.get('x-request-id'), 'demo-check-123');
    assert.deepEqual(await response.json(), { error: 'Not found', requestId: 'demo-check-123' });
  });
});
