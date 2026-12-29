import { DatabaseSync } from 'node:sqlite';

const db = new DatabaseSync(process.env.DB ?? 'orders.db');
db.exec(`
  PRAGMA journal_mode = WAL;
  CREATE TABLE IF NOT EXISTS orders (
    no INTEGER PRIMARY KEY AUTOINCREMENT,
    id TEXT UNIQUE NOT NULL,
    dish TEXT NOT NULL, qty INTEGER NOT NULL, total INTEGER NOT NULL,
    status TEXT NOT NULL DEFAULT 'placed'
  );
  CREATE TABLE IF NOT EXISTS jobs (
    id INTEGER PRIMARY KEY, order_id TEXT NOT NULL, taken INTEGER NOT NULL DEFAULT 0
  );
`);

const addOrder = db.prepare('INSERT INTO orders (id, dish, qty, total) VALUES (?, ?, ?, ?) ON CONFLICT (id) DO NOTHING');
const addJob = db.prepare('INSERT INTO jobs (order_id) VALUES (?)');
const nextJob = db.prepare('UPDATE jobs SET taken = 1 WHERE id = (SELECT id FROM jobs WHERE taken = 0 ORDER BY id LIMIT 1) RETURNING *');
const setStatus = db.prepare('UPDATE orders SET status = ? WHERE id = ?');

export const findOrder = id => db.prepare('SELECT * FROM orders WHERE id = ?').get(id);

// The order and its job are saved together, or not at all.
export function saveOrder({ id, dish, qty, total }) {
  db.exec('BEGIN IMMEDIATE');
  try {
    const isNew = addOrder.run(id, dish, qty, total).changes === 1;
    if (isNew) addJob.run(id); // a second tap sends the same id, so no second job
    db.exec('COMMIT');
  } catch (err) {
    db.exec('ROLLBACK');
    throw err;
  }
  return findOrder(id);
}

export const takeJob = () => nextJob.get();
export const markOrder = (id, status) => setStatus.run(status, id);
