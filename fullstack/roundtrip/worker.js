import { appendFile } from 'node:fs/promises';
import { takeJob, markOrder, findOrder } from './db.js';

// Slow work happens here, after the customer already has an answer.
export function startWorker(tell) {
  let busy = false;

  async function work() {
    if (busy) return;
    busy = true;
    try {
      for (let job; (job = takeJob()); ) {
        const start = performance.now();
        await printTicket(findOrder(job.order_id));
        markOrder(job.order_id, 'cooking');
        tell(job.order_id, { ...findOrder(job.order_id), ms: performance.now() - start });
      }
    } finally {
      busy = false;
    }
  }

  work(); // finish anything left over from before a restart
  return work;
}

// The kitchen's printer is a text file here. Swap in a real printer, WhatsApp or email.
const printTicket = ({ no, qty, dish }) => appendFile(process.env.KITCHEN ?? 'kitchen.txt', `#${no}  ${qty} x ${dish}\n`);
