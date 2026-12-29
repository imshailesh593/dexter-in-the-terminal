import { createStack, look, LAYER } from './stack.js';
import { drawThali } from './thali.js';

const API = 1, DB = 2, QUEUE = 3;

// Ask the server for real. The film slows down what comes back.
export function realServer() {
  const id = crypto.randomUUID(); // made once per order, so a second tap can't order twice
  const news = new EventSource(`/api/orders/${id}/live`);
  const listening = new Promise(done => (news.onopen = news.onerror = done)); // be ready before the order goes out
  return {
    cooking: new Promise(done => (news.onmessage = e => (news.close(), done(JSON.parse(e.data))))),
    async place(order) {
      await listening;
      const res = await fetch('/api/orders', { method: 'POST', body: JSON.stringify({ id, ...order }) });
      if (!res.ok) throw Error((await res.json()).error);
      return res.json();
    },
    close: () => news.close(),
  };
}

export async function mount(root, server = realServer) {
  root.innerHTML = `<div class="world"><canvas class="light"></canvas>
    <div class="screen"><h1>Today’s<br>thali</h1><canvas width="768" height="768"></canvas>
      <div class="row"><span>Dal, sabzi, rice, two rotis</span><b>₹120</b></div>
      <div class="flash"></div>
      <button><span>Place order</span></button></div>
    <div class="captions" role="status"></div></div>`;
  const $ = s => root.querySelector(s), world = $('.world'), screen = $('.screen'), button = $('button'), flash = $('.flash'), captions = $('.captions');
  const light = $('.light'), stack = createStack(light);
  drawThali($('.screen canvas'));

  const s = { time: 0, open: 0, row: 0, job: -999, fail: 0, trail: [], heads: [[0, 0, 0, 0], [0, 0, 0, 0]], hits: [[0, 0, -1, 0], [0, 0, -1, 0], [0, 0, -1, 0]] };
  const film = new Set(); // everything that is moving right now
  const before = [];
  let turn = 0, last = null;

  const go = (seconds, step) => new Promise(done => film.add({ t: 0, seconds, step, done }));
  const ease = x => x * x * x * (x * (6 * x - 15) + 10);
  const sound = name => window.sfx?.(name);

  function say(text, state) {
    const now = button.lastElementChild, next = document.createElement('span');
    next.className = 'next'; next.textContent = text; button.append(next); next.offsetWidth;
    next.className = ''; now.className = 'gone'; button.classList.add(state);
    setTimeout(() => now.remove(), 600);
  }
  // one caption at a time, big enough to read
  function caption(title, line = '', color = '#fff') {
    const old = captions.lastElementChild; old?.classList.add('gone'); setTimeout(() => old?.remove(), 400);
    if (!title) return;
    const el = document.createElement('div'), b = document.createElement('b'), i = document.createElement('i');
    b.textContent = title; i.textContent = line; el.style.setProperty('--c', color); el.className = 'next';
    el.append(b, i); captions.append(el); el.offsetWidth; el.className = '';
  }

  // Move one of the two lights through points in the machine. The third number is the layer.
  function travel(which, seconds, points) {
    const path = points.map(([x, y, layer]) => [x, y, layer]);
    const cut = path.slice(1).map((p, i) => Math.hypot(p[0] - path[i][0], p[1] - path[i][1], (p[2] - path[i][2]) * LAYER));
    const length = cut.reduce((a, b) => a + b);
    return go(seconds, x => {
      let left = ease(x) * length, i = 0;
      while (i < cut.length - 1 && left > cut[i]) left -= cut[i++];
      const k = Math.min(1, left / cut[i]), at = path[i].map((v, n) => v + (path[i + 1][n] - v) * k);
      s.heads[which] = [at[0], at[1], at[2], x < 1 ? 1 : 0];
    });
  }
  function land(layer, x, y) { s.hits[layer - 1] = [x, y, 0, 0]; sound(['api', 'db', 'queue'][layer - 1]); }
  function arrive(strong = 1) { sound('home'); return go(.7, x => { flash.style.opacity = (1 - x) ** 2 * strong; flash.style.scale = .15 + .85 * x ** .5; }); }

  async function order() {
    button.disabled = true;
    const call = server();
    const reply = call.place({ dish: 'thali', qty: 1 });
    reply.catch(() => {}); // handled below, once the light gets there

    sound('open');
    await go(1.25, x => (s.open = ease(x)));
    await travel(0, .62, [[0, 390, 0], [0, 390, API], [0, 158, API]]);
    land(API, 0, 158);

    try {
      const saved = await reply;
      caption('API', `checks the order in ${ms(saved.ms.api)}`, '#ff9a78');
      await travel(0, 1.25, [[0, 158, API], [0, 20, API], [65, 91, API], [65, 91, DB]]);
      land(DB, 65, 91); caption('Database', `saves it in ${ms(saved.ms.db)}`, '#5ff0d2');
      go(.6, x => (s.row = 1 - (1 - x) ** 3 * Math.cos(x * 9)));
      await go(.8, () => {});

      // One light goes home with the answer. The other leaves a job behind.
      const home = travel(0, .95, [[65, 91, DB], [65, 390, DB], [0, 390, 0]]).then(() => (say('Order placed', 'placed'), arrive(.7)));
      await travel(1, .7, [[65, 91, DB], [0, -230, DB], [0, -230, QUEUE]]);
      land(QUEUE, 0, -230); caption('Queue', 'keeps the slow work for later', '#b9a6ff');
      await go(1.6, x => (s.job = -230 + 480 * ease(x)));
      const done = await call.cooking;
      caption('Worker', done.ms ? `tells the kitchen in ${ms(done.ms)}` : 'tells the kitchen', '#b9a6ff'); sound('work');
      await travel(1, 1.25, [[0, 250, QUEUE], [0, 390, QUEUE], [0, 390, 0]]);
      s.job = -999; say('Kitchen has it', 'cooking'); arrive();
      await home;
      caption(ms(saved.ms.api + saved.ms.db + (done.ms ?? 0)), 'is all the server needed', '#ffd37a');
      await go(1.4, () => {});
    } catch (err) {
      s.fail = 1; call.close();
      await travel(0, .7, [[0, 158, API], [0, 390, API], [0, 390, 0]]);
      say(err.message || 'No connection', 'failed'); arrive(.5);
    }
    caption(); sound('close');
    const was = turn;
    await go(1.1, x => { s.open = 1 - ease(x); turn = was * s.open; });
    Object.assign(s, { row: 0, fail: 0, job: -999 });
  }

  const ms = n => n < 1 ? `${n.toFixed(2)} ms` : `${n.toFixed(1)} ms`;
  button.onclick = order;

  // drag to walk around the machine
  let hold = null;
  world.addEventListener('pointerdown', e => { if (s.open > .9) { hold = e.clientX; } });
  addEventListener('pointermove', e => { if (hold !== null) { turn = Math.max(-34, Math.min(34, turn - (e.clientX - hold) * .16)); hold = e.clientX; } });
  addEventListener('pointerup', () => (hold = null));

  function frame(now) {
    const dt = last === null ? 0 : Math.min(.05, (now - last) / 1000); last = now; s.time += dt;
    for (const f of [...film]) { f.t += dt; const x = Math.min(1, f.t / f.seconds); f.step(x); if (x === 1) { film.delete(f); f.done(); } }
    for (const h of s.hits) if (h[2] >= 0) h[2] += dt;
    const view = look(s.open, turn);
    const real = p => [p[0], p[1], -p[2] * view.gap, p[3]];
    s.heads.forEach((h, i) => { const b = before[i]; if (h[3] && b?.[3]) s.trail.push([(h[0] + b[0]) / 2, (h[1] + b[1]) / 2, (h[2] + b[2]) / 2, .97]); if (h[3]) s.trail.push([...h.slice(0, 3), 1]); before[i] = h; });
    s.trail = s.trail.map(p => [p[0], p[1], p[2], p[3] - dt * 2.4]).filter(p => p[3] > 0).slice(-96);
    const pad = Array.from({ length: 96 - s.trail.length }, () => [0, 0, 0, 0]);
    screen.style.transform = s.open ? view.css : ''; screen.style.borderRadius = Math.min(62, s.open * 400) + 'px';
    if (s.open) stack.draw(view, { ...s, trail: [...s.trail, ...pad].map(real), heads: s.heads.map(real) });
    requestAnimationFrame(frame);
  }
  const fit = () => { const k = Math.min(root.clientWidth / 440, root.clientHeight / 956); world.style.zoom = k; const d = Math.min(2, devicePixelRatio) * Math.min(1, k); light.width = 440 * d; light.height = 956 * d; };
  fit(); addEventListener('resize', fit);
  requestAnimationFrame(frame);
  return { world, button, state: s };
}
