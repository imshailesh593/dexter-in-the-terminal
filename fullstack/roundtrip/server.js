import http from 'node:http';
import { readFile } from 'node:fs/promises';
import { saveOrder, findOrder } from './db.js';
import { startWorker } from './worker.js';

const MENU = { thali: 120 }; // prices live on the server, never on the phone
const listeners = new Map(); // order id -> the phone waiting for news

const wakeWorker = startWorker((id, news) => {
  listeners.get(id)?.write(`data: ${JSON.stringify(news)}\n\n`);
});

async function placeOrder(req, res) {
  const start = performance.now();
  const { id, dish, qty } = await readJson(req);

  if (!/^[\w-]{8,64}$/.test(id ?? '')) return send(res, 422, { error: 'Order id is missing' });
  if (!Object.hasOwn(MENU, dish)) return send(res, 422, { error: 'Not on the menu' });
  if (!Number.isInteger(qty) || qty < 1 || qty > 20) return send(res, 422, { error: 'Choose 1 to 20' });
  const checked = performance.now();

  const order = saveOrder({ id, dish, qty, total: MENU[dish] * qty });
  const saved = performance.now();

  send(res, 201, { ...order, ms: { api: checked - start, db: saved - checked } });
  setImmediate(wakeWorker); // the phone has its answer, now the slow part
}

// One open line per order. The server speaks first, the phone never has to ask.
function listen(id, req, res) {
  res.writeHead(200, { 'content-type': 'text/event-stream', 'cache-control': 'no-store' });
  listeners.set(id, res);
  const order = findOrder(id);
  res.write(order?.status === 'cooking' ? `data: ${JSON.stringify(order)}\n\n` : ':ok\n\n');
  req.on('close', () => listeners.get(id) === res && listeners.delete(id));
}

const FILES = { '/': 'index.html', '/app.js': 'app.js', '/stack.js': 'stack.js', '/thali.js': 'thali.js', '/style.css': 'style.css', '/favicon.ico': 'icon.svg', ...Object.fromEntries(['Bricolage', 'Bricolage-ext', 'Figtree', 'Figtree-ext'].map(f => [`/${f}.woff2`, `${f}.woff2`])) };
const TYPES = { html: 'text/html; charset=utf-8', js: 'text/javascript', css: 'text/css', woff2: 'font/woff2', svg: 'image/svg+xml' };

export const server = http.createServer(async (req, res) => {
  if (!URL.canParse(req.url, 'http://x')) return send(res, 400, { error: 'Bad address' });
  const { pathname } = new URL(req.url, 'http://x');
  try {
    if (req.method === 'POST' && pathname === '/api/orders') return await placeOrder(req, res);
    const live = pathname.match(/^\/api\/orders\/([\w-]{8,64})\/live$/);
    if (req.method === 'GET' && live) return listen(live[1], req, res);
    const file = Object.hasOwn(FILES, pathname) && FILES[pathname];
    if (req.method !== 'GET' || !file) return send(res, 404, { error: 'Not found' });
    res.writeHead(200, { 'content-type': TYPES[file.split('.').pop()] });
    res.end(await readFile(new URL(`web/${file}`, import.meta.url)));
  } catch (err) {
    if (!err.status) console.error(err);
    if (!res.headersSent) send(res, err.status ?? 500, { error: err.status ? err.message : 'Something broke on our side' });
  }
});

function send(res, status, body) {
  res.writeHead(status, { 'content-type': 'application/json' });
  res.end(JSON.stringify(body));
}

async function readJson(req) {
  let text = '';
  for await (const part of req) {
    text += part;
    if (text.length > 10_000) throw Object.assign(new Error('Too much data'), { status: 413 });
  }
  try {
    const body = JSON.parse(text);
    if (body && typeof body === 'object') return body;
  } catch {}
  throw Object.assign(new Error('That is not JSON'), { status: 400 });
}

const port = process.env.PORT ?? 3000;
server.listen(port, () => console.log(`Open http://localhost:${server.address().port}`));
