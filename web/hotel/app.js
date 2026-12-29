import * as THREE from 'three';
import { scene, BOOKED, CW, CH, COLS, FLOORS } from './scene.js';

const $ = id => document.getElementById(id);
const canvas = $('hotel');
await Promise.all([document.fonts.load('700 100px Title'), document.fonts.load('500 18px Text')]).catch(() => {});

const hotel = scene(canvas, innerWidth, innerHeight, Math.min(devicePixelRatio, 2));
const calm = matchMedia('(prefers-reduced-motion: reduce)').matches;

// ---- your data goes here: BOOKED in scene.js says which rooms are taken, this gives the rest
const number = ([c, f]) => `${f + 1}0${c + 1}`;
const price = ([, f]) => 2400 + f * 200;
const isFree = ([c, f]) => c >= 0 && c < COLS && f >= 0 && f < FLOORS && !BOOKED[f][c];
const nth = n => n + (['th', 'st', 'nd', 'rd'][n] || 'th');

let step = 'look'; // look, offer, key, open
let pick = null, on = 0, hover = null, curtain = 0, yaw = 34, drag = null;

// where the camera stands in each step: angle, height angle, distance, what it looks at, lens
function view() {
  const [c, f] = pick || [2, 4], x = (c + .5) * CW, y = 5.2 + (f + .5) * CH;
  const wide = Math.max(1, .62 / (innerWidth / innerHeight) * .75); // stand further back on narrow screens
  if (step === 'look') return [yaw, 5.2, 117 * wide, 11.6, 14.4, -5, 33];
  if (step === 'offer') return [24, 8.5, 54, x + 1.2, y - 4.6, -2, 25];
  return [step === 'open' ? 1 : 5, 8, step === 'open' ? 11.8 : 12.8, x, y - 1.55, -2, 40];
}
let cam = view();

function go(next) {
  step = next;
  document.body.classList.toggle('busy', step !== 'look');
  $('card').hidden = false;
  $('card').classList.toggle('away', step === 'look');
  $('offer').hidden = step !== 'offer' && step !== 'look';
  $('key').hidden = step !== 'key' && step !== 'open';
  $('open').textContent = step === 'open' ? 'Door open' : 'Open the door';
  $('open').classList.toggle('done', step === 'open');
}

function choose(room) {
  pick = room; on = 0; curtain = 0; hover = null;
  $('name').textContent = 'Room ' + number(room);
  $('number').textContent = number(room);
  $('price').textContent = '₹' + price(room).toLocaleString('en-IN');
  $('about').textContent = `${nth(room[1] + 1)} floor · River view · King bed`;
  go('offer');
}

for (let f = FLOORS - 1; f >= 0; f--) for (let c = 0; c < COLS; c++) if (isFree([c, f])) $('rooms').add(new Option(`${number([c, f])} · ₹${price([c, f]).toLocaleString('en-IN')}`, `${c},${f}`));
$('rooms').onchange = e => { if (e.target.value) choose(e.target.value.split(',').map(Number)); e.target.value = ''; };
$('book').onclick = () => go('key');     // call your booking API here
$('open').onclick = () => go('open');    // call your door lock's own SDK here
$('close').onclick = () => { go('look'); pick = null; };

// which window is under the finger
const ray = new THREE.Raycaster();
function windowAt(e) {
  ray.setFromCamera(new THREE.Vector2(e.clientX / innerWidth * 2 - 1, 1 - e.clientY / innerHeight * 2), hotel.cam);
  const hit = ray.intersectObject(hotel.front)[0];
  if (!hit) return null;
  const room = [Math.floor(hit.point.x / CW), Math.floor((hit.point.y - 5.2) / CH)];
  return isFree(room) ? room : null;
}
canvas.onpointerdown = e => { drag = { x: e.clientX, y: e.clientY, yaw, moved: false }; canvas.setPointerCapture(e.pointerId); };
canvas.onpointermove = e => {
  if (step !== 'look') return;
  if (!drag) { hover = windowAt(e); canvas.style.cursor = hover ? 'pointer' : 'grab'; return; }
  if (Math.hypot(e.clientX - drag.x, e.clientY - drag.y) > 6) drag.moved = true;
  if (drag.moved) yaw = Math.max(8, Math.min(58, drag.yaw - (e.clientX - drag.x) * .12));
};
canvas.onpointerup = e => { const tap = drag && !drag.moved; drag = null; if (tap && (step === 'look' || step === 'offer')) { const room = windowAt(e); if (room) choose(room); } };
canvas.onpointercancel = () => { drag = null; };
addEventListener('resize', () => hotel.resize(innerWidth, innerHeight));
addEventListener('keydown', e => { if (e.key === 'Escape' && step !== 'look') $('close').click(); });

let last = performance.now();
function frame(now) {
  const dt = Math.min(.05, (now - last) / 1000); last = now;
  const ease = (a, b, speed) => calm ? b : a + (b - a) * (1 - Math.exp(-speed * dt));
  const to = view();
  cam = cam.map((v, i) => i === 2 ? Math.exp(ease(Math.log(v), Math.log(to[i]), 3.2)) : ease(v, to[i], 3.2));
  const [yawNow, up, far, x, y, z, lens] = cam, a = yawNow * Math.PI / 180, b = up * Math.PI / 180;
  hotel.cam.position.set(x + far * Math.sin(a) * Math.cos(b), y + far * Math.sin(b), z + far * Math.cos(a) * Math.cos(b));
  hotel.cam.fov = lens; hotel.cam.updateProjectionMatrix(); hotel.cam.lookAt(x, y, z);
  on = ease(on, pick ? 1 : 0, 5);
  curtain = ease(curtain, step === 'open' ? 1 : pick ? .42 : 0, 3);
  hotel.draw({ pick: pick || hover || [-1, -1], on: pick ? on : 0, hover: !pick && hover ? 1 : 0, curtain, time: now / 1000 });
  requestAnimationFrame(frame);
}
requestAnimationFrame(frame);
