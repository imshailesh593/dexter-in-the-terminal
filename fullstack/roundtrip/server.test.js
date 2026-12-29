import test, { after, before } from 'node:test';
import assert from 'node:assert/strict';
import { once } from 'node:events';
import http from 'node:http';

process.env.DB = ':memory:';
process.env.PORT = 0;
process.env.KITCHEN = '/dev/null';
const { server } = await import('./server.js');
let url;
before(async () => { if (!server.listening) await once(server, 'listening'); url = `http://localhost:${server.address().port}`; });
after(() => { server.closeAllConnections(); server.close(); });

const post = body => fetch(`${url}/api/orders`, { method: 'POST', body: typeof body === 'string' ? body : JSON.stringify(body) });

test('an order is saved, priced by the server, and reaches the kitchen', async () => {
  const id = crypto.randomUUID();
  const live = await fetch(`${url}/api/orders/${id}/live`);
  const res = await post({ id, dish: 'thali', qty: 2, total: 1 });
  const order = await res.json();
  assert.equal(res.status, 201);
  assert.equal(order.total, 240);
  assert.equal(order.status, 'placed');
  let text = '';
  for await (const part of live.body) { text += Buffer.from(part); if (text.includes('data:')) break; }
  assert.match(text, /"status":"cooking"/);
});

test('tapping twice makes one order', async () => {
  const id = crypto.randomUUID();
  const [a, b] = await Promise.all([1, 2].map(() => post({ id, dish: 'thali', qty: 1 }).then(r => r.json())));
  assert.equal(a.no, b.no);
});

test('a phone that connects late still hears the news', async () => {
  const id = crypto.randomUUID();
  await post({ id, dish: 'thali', qty: 1 });
  await new Promise(r => setTimeout(r, 30));
  const live = await fetch(`${url}/api/orders/${id}/live`);
  const { value } = await live.body.getReader().read();
  assert.match(Buffer.from(value).toString(), /cooking/);
});

test('bad orders are refused', async () => {
  const id = crypto.randomUUID();
  for (const bad of [{ id, dish: 'pizza', qty: 1 }, { id, dish: 'constructor', qty: 1 }, { id, dish: 'thali', qty: -5 }, { id, dish: 'thali', qty: 1.5 }, { dish: 'thali', qty: 1 }]) assert.equal((await post(bad)).status, 422);
  assert.equal((await post('nonsense')).status, 400);
  assert.equal((await post('null')).status, 400);
  assert.equal((await post('x'.repeat(20_000))).status, 413);
  assert.equal((await fetch(`${url}/../db.js`)).status, 404);
});

test('a broken address does not stop the server', async () => {
  const req = http.get({ port: server.address().port, path: '//' });
  const [res] = await once(req, 'response');
  res.resume();
  assert.equal(res.statusCode, 400);
  assert.equal((await fetch(url)).status, 200);
});
