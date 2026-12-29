# One tap, the whole stack

You tap **Place order**. The screen lifts off and you watch the order go through the API, the database, the queue and the worker, then come back. The server is real and so are the times on screen. Only the film is slowed down.

## Run it

You need Node 22.13 or newer. There is nothing to install.

    cd fullstack/roundtrip
    node server.js

Open http://localhost:3000 and tap the button. Drag sideways to turn the machine. Run the tests with `node --test`.

## What each file does

| File | Job |
| --- | --- |
| `server.js` | The API: checks the order, uses its own prices, answers, pushes news to the phone |
| `db.js` | Saves the order and its job together, or not at all (SQLite) |
| `worker.js` | Does the slow work after the customer has an answer |
| `web/app.js` | The screen, and the light's journey |
| `web/stack.js` | The glass machine, one shader |
| `web/thali.js` | The thali, drawn in code |

## Four ideas worth copying

1. **Answer first, slow work later.** The customer never waits for the kitchen's printer.
2. **The phone makes the order id.** Two taps, one order.
3. **Prices come from the server.** The phone only says what and how many.
4. **The server speaks first.** One open line (server-sent events), no asking every second.

## Before you use it for real

Add login, HTTPS and a limit on orders per minute. With more than one server, keep the jobs and the live messages in something shared, such as Redis or Postgres. If a worker stops in the middle of a job, that job stays marked as taken, so add a time limit and a retry.
