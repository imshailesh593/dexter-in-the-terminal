// shared by every reel page: the frame around it, the clock, easing, and a small studio for 3D
import * as THREE from 'three';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
import { looks } from './looks.js';
export { THREE };
export const cl = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x)), io = x => (x = cl(x), x * x * x * (x * (6 * x - 15) + 10)), out = x => 1 - (1 - cl(x)) ** 4, back = x => (x = cl(x) - 1, 1 + 2 * x * x * x + x * x), mix = (a, b, k) => a + (b - a) * k, seg = (t, a, b) => io((t - a) / (b - a)), bump = (t, a, w = .08) => Math.exp(-(((t - a) / w) ** 2)), inr = n => '₹' + Math.round(n).toLocaleString('en-IN');
export const $ = (s, r = document) => r.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)];
export const el = (html, to) => { const d = document.createElement('div'); d.innerHTML = html.trim(); const n = d.firstElementChild; to?.append(n); return n; };
export const css = s => document.head.append(Object.assign(document.createElement('style'), { textContent: s }));
export const pose = (e, o, y = 0, s = 1, x = 0) => { e.style.opacity = o; e.style.visibility = o < .002 ? 'hidden' : 'visible'; e.style.transform = `translate(${x}px,${y}px) scale(${s})`; };
// keyed values with no overshoot. K = [[time, a, b, …], …]
export function track(K, t) { const n = K.length - 1, d = (i, j) => (K[i + 1][j] - K[i][j]) / (K[i + 1][0] - K[i][0]), m = (i, j) => { if (i === 0 || i === n) return 0; const p = d(i - 1, j), q = d(i, j); return p * q <= 0 ? 0 : 2 * p * q / (p + q); }; let i = 0; while (i < n - 1 && t > K[i + 1][0]) i++; const h = K[i + 1][0] - K[i][0], u = cl((t - K[i][0]) / h); return K[i].slice(1).map((a, k) => { const j = k + 1, b = K[i + 1][j]; return (2 * u ** 3 - 3 * u * u + 1) * a + (u ** 3 - 2 * u * u + u) * m(i, j) * h + (3 * u * u - 2 * u ** 3) * b + (u ** 3 - u * u) * m(i + 1, j) * h; }); }
const ST = '<div class="sbar"><b>9:41</b><svg width="66" height="14" viewBox="0 0 66 14" fill="#fff"><rect x="0" y="8" width="3" height="5" rx="1"/><rect x="5" y="5.500" width="3" height="7.500" rx="1"/><rect x="10" y="3" width="3" height="10" rx="1"/><rect x="15" y="0" width="3" height="13" rx="1"/><rect x="36.500" y=".5" width="25" height="12" rx="3.800" fill="none" stroke="#fff" opacity=".5"/><rect x="38" y="2" width="22" height="9" rx="2.500"/><rect x="63" y="4.500" width="1.800" height="4" rx=".9" opacity=".5"/></svg></div>';
export async function frame(id) {
  const L = looks[id], film = !!window.__tick, dir = film ? `build/${id}/` : `phones/${id}-`; let view, W, H, k = 1, wall;
  if (L.web) { const a = el(`<div class="full" style="background:${L.wall[0]}"></div>`, document.body), b = el(`<div class="full" style="background:${L.wall[1]};opacity:0"></div>`, document.body); wall = b; el(`<h1 class="line">${L.line}</h1>`, document.body); view = $('.view', el(`<div class="win"><div class="tab"><i></i><i></i><i></i><span>${L.web}</span></div><div class="view"></div></div>`, document.body)); W = 504; H = 678; }
  else { const s = el('<div class="sc"><div class="view"></div>' + ST + '</div>', document.body); s.append(...$$('.sbar')); view = $('.view', s); W = 440; H = 956; k = .825; el(`<img class="full" src="${dir}phone.png">`, document.body); wall = el(`<img class="full" style="opacity:0" src="${dir}phone1.png">`, document.body); }
  await Promise.all([...['700 40px B', '500 20px F'].map(f => document.fonts.load(f)), document.fonts.ready, ...[...document.images].map(i => i.decode().catch(() => 0))]);
  const dot = el('<div class="dot"></div>', view), cur = el('<svg class="cur" viewBox="0 0 30 34"><path d="M4 3v23l6-5.600 4.200 9.600 4.600-2-4.200-9.400h8.400z" fill="#111" stroke="#fff" stroke-width="2" stroke-linejoin="round"/></svg>', view); cur.style.opacity = 0;
  return { view, W, H, k, wall: x => { wall.style.opacity = x; },
    // taps = [[time, x, y], …] : a finger on the phone. held = [[from, to, x(t), y(t)]]
    finger(t, taps, held = []) { let o = 0, x = 0, y = 0, s = 1; for (const [a, X, Y] of taps) { const q = cl((t - a + .3) / .18) * cl((a + .34 - t) / .16); if (q > o) { o = q; x = X; y = Y; s = 1 - .26 * bump(t, a + .02, .075); } } for (const [a, b, fx, fy] of held) { const q = cl((t - a + .25) / .18) * cl((b + .25 - t) / .18); if (q > o) { o = q; x = fx(t); y = fy(t); s = 1 - .2 * seg(t, a - .08, a) * (1 - seg(t, b, b + .1)); } } dot.style.opacity = o; dot.style.left = x + 'px'; dot.style.top = y + 'px'; dot.style.transform = `scale(${s * (1.25 - .25 * o)})`; view.append(dot); },
    // path = [[time, x, y], …] for a mouse, clicks = [time, …]
    mouse(t, path, clicks = [], show = [0, 99]) { const [x, y] = track(path, t), p = clicks.reduce((s, a) => s + bump(t, a, .07), 0); cur.style.opacity = cl((t - show[0]) * 6) * cl((show[1] - t) * 6); cur.style.left = x - 4 + 'px'; cur.style.top = y - 3 + 'px'; cur.style.transform = `scale(${1.05 - .2 * p})`; } };
}
// draw(action time, real time). filmed on a virtual clock; in a normal browser it plays, and scrolling moves through it
export function run(dur, draw) {
  const q = JSON.parse(new URLSearchParams(location.search).get('t') || '{}'), P = q.pause || [], len = q.len || dur;
  const act = T => { let add = 0; for (const [a, l] of P) { const s = a + add; if (T <= s) break; if (T < s + l) return a; add += l; } return T - add; };
  if (window.__tick) { let s = null, T = 0; const f = n => { if (s === null) s = n; T = (n - s) / 1000; requestAnimationFrame(f); }; draw(0, 0); window.REEL = { ready: true, dur: len, play() { requestAnimationFrame(f); }, settle() { draw(act(T), T); } }; return; }
  let T = 0, last = performance.now(), hold = 0; const fit = () => { const k = Math.min(innerWidth / 540, innerHeight / 960); document.body.style.cssText = `transform:scale(${k});transform-origin:0 0;margin-left:${(innerWidth - 540 * k) / 2}px`; document.documentElement.style.overflow = 'hidden'; }; addEventListener('resize', fit); fit();
  const push = d => { T = cl(T + d, 0, len); hold = performance.now() + 1500; }; addEventListener('wheel', e => { e.preventDefault(); push(e.deltaY / 400); }, { passive: false }); let y0 = null; addEventListener('pointerdown', e => y0 = e.clientY); addEventListener('pointermove', e => { if (y0 !== null) { push((y0 - e.clientY) / 120); y0 = e.clientY; } }); addEventListener('pointerup', () => y0 = null); document.body.style.touchAction = 'none';
  const f = n => { if (n > hold) T = T >= len + 1 ? 0 : T + (n - last) / 1000; last = n; draw(cl(T, 0, len), T); requestAnimationFrame(f); }; requestAnimationFrame(f);
}
// a renderer, a black studio with soft boxes to reflect, and a little bloom
export function stage(view, W, H, { fov = 28, bg = 0x07080a, bloom = [.2, .6, .9], env = 'studio', exposure = 1.05, shadow = true, fog, ratio = 2 } = {}) {
  const c = document.createElement('canvas'); view.prepend(c); const R = new THREE.WebGLRenderer({ canvas: c, antialias: false, preserveDrawingBuffer: true }); R.setPixelRatio(ratio); R.setSize(W, H, false); c.style.cssText = `width:${W}px;height:${H}px`; R.toneMapping = THREE.ACESFilmicToneMapping; R.toneMappingExposure = exposure; R.shadowMap.enabled = shadow; R.shadowMap.type = THREE.PCFSoftShadowMap;
  const S = new THREE.Scene(), cam = new THREE.PerspectiveCamera(fov, W / H, .1, 900); S.background = new THREE.Color(bg); if (fog) S.fog = new THREE.FogExp2(bg, fog);
  const E = new THREE.Scene(), box = (x, y, z, a, b, col, k) => { const o = new THREE.Mesh(new THREE.PlaneGeometry(a, b), new THREE.MeshBasicMaterial({ color: new THREE.Color(col).multiplyScalar(k), side: 2 })); o.position.set(x, y, z); o.lookAt(0, 0, 0); E.add(o); };
  E.background = new THREE.Color(0x05060a); const B = Array.isArray(env) ? env : { studio: [[-7, 5, 4, 3, 9, 0xffffff, 7], [8, 2, 2, 1.6, 10, 0xffe2bd, 9], [0, 9, -2, 9, 2.4, 0xdfeaff, 6], [2, -8, 3, 8, 2, 0x8fb4c8, 1.6], [-2, 1, 10, 1.2, 6, 0xffffff, 3], [5, 6, 7, 2, 2, 0xffffff, 5]], soft: [[0, 10, 0, 14, 14, 0xffffff, 1.6], [-9, 3, 5, 5, 9, 0xfff0dd, 1.4], [9, 3, 3, 4, 9, 0xcfe0ff, 1.2]], night: [[0, 10, 0, 10, 4, 0x6f8fd8, 1.1], [-9, 2, 3, 2, 8, 0x7fa4ff, 1.6], [9, 1, 3, 2, 6, 0xffa860, 1.6]] }[env]; B.forEach(b => box(...b));
  S.environment = new THREE.PMREMGenerator(R).fromScene(E, .02).texture;
  const C = new EffectComposer(R, new THREE.WebGLRenderTarget(W * ratio, H * ratio, { type: THREE.HalfFloatType, samples: 4 })); C.setPixelRatio(ratio); C.setSize(W, H); C.addPass(new RenderPass(S, cam)); const bl = new UnrealBloomPass(new THREE.Vector2(W, H), ...bloom); C.addPass(bl); C.addPass(new OutputPass()); const v = new THREE.Vector3();
  return { R, S, cam, C, bloom: bl, canvas: c, render() { S.updateMatrixWorld(); cam.updateMatrixWorld(); C.render(); }, look(pos, at, f) { cam.position.set(...pos); if (f) { cam.fov = f; cam.updateProjectionMatrix(); } cam.lookAt(...at); cam.updateMatrixWorld(); }, orbit(az, el, r, at, f) { const a = az * Math.PI / 180, e = el * Math.PI / 180; this.look([at[0] + r * Math.sin(a) * Math.cos(e), at[1] + r * Math.sin(e), at[2] + r * Math.cos(a) * Math.cos(e)], at, f); },
    project(p, o) { p.isVector3 ? v.copy(p) : v.set(...p); if (o) { o.updateWorldMatrix(true, false); o.localToWorld(v); } v.project(cam); return [(v.x + 1) / 2 * W, (1 - v.y) / 2 * H]; } };
}
export const phys = (color, roughness = .3, metalness = 0, o = {}) => new THREE.MeshPhysicalMaterial({ color, roughness, metalness, ...o });
export const mesh = (to, geo, mat, x = 0, y = 0, z = 0, sh = true) => { const o = new THREE.Mesh(geo, mat); o.position.set(x, y, z); o.castShadow = o.receiveShadow = sh; to.add(o); return o; };
export const glow = (c, k = 2) => new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(k) });
export function sun(S, c, k, p, r = 10, map = 2048) { const l = new THREE.DirectionalLight(c, k); l.position.set(...p); if (r) { l.castShadow = true; l.shadow.mapSize.set(map, map); Object.assign(l.shadow.camera, { left: -r, right: r, top: r, bottom: -r, far: 200 }); l.shadow.radius = 5; l.shadow.bias = -.0005; l.shadow.normalBias = .02; } S.add(l); return l; }
export function paint(w, h, f) { const c = document.createElement('canvas'); c.width = w; c.height = h; const x = c.getContext('2d'); f(x, w, h); const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 16; t.redraw = g => { g(x, w, h); t.needsUpdate = true; }; return t; }
export const rand = s => () => (s = s * 16807 % 2147483647) / 2147483647;
