// a hotel at night. every window is a real room, drawn inside the glass by a shader
import * as THREE from 'three';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
export const CW = 4.2,
  CH = 3.3,
  COLS = 5,
  SIDE = 4,
  FLOORS = 8,
  BASE = 5.2;
// 1 = taken. ground row first, left to right
export const BOOKED = [
  [0, 1, 0, 0, 1],
  [0, 0, 1, 1, 0],
  [0, 0, 1, 0, 0],
  [0, 1, 0, 1, 0],
  [1, 1, 0, 1, 1],
  [1, 0, 1, 1, 0],
  [0, 1, 1, 0, 1],
  [0, 0, 0, 1, 1],
];
const frag = /* glsl */ `
precision highp float; varying vec3 vP; varying vec3 vN; uniform vec3 cam; uniform vec2 cells; uniform float seed, time; uniform vec2 pick; uniform float on, side, hover, curtain; uniform float booked[${COLS * FLOORS}];
float h(vec2 p){ p = fract(p * vec2(123.34, 456.21) + seed); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
float box(vec2 p, vec2 a, vec2 b, float s){ vec2 q = smoothstep(a - s, a + s, p) * (1. - smoothstep(b - s, b + s, p)); return q.x * q.y; }
float rbox(vec2 p, vec2 c, vec2 b, float r, float s){ vec2 q = abs(p - c) - b + r; return 1. - smoothstep(-s, s, length(max(q, 0.)) + min(max(q.x, q.y), 0.) - r); }
float light(vec3 p){ vec3 a = p - vec3(-1.62, -.05, -4.05), b = p - vec3(1.62, -.05, -4.05); return .17 + 1.45 / (1. + 2.4 * dot(a, a)) + 1.45 / (1. + 2.4 * dot(b, b)) + .10 * smoothstep(-1.7, 1.7, p.y); }
void main(){
  vec2 C = vec2(${CW.toFixed(1)}, ${CH.toFixed(1)}), g = vP.xy / C, id = floor(g), uv = fract(g); vec3 rd = normalize(vP - cam);
  vec2 lo = vec2(.075, .10), hi = vec2(.925, .90); float px = fwidth(uv.x) + .0015;
  float glass = box(uv, lo, hi, px), bar = 1. - smoothstep(.006, .006 + px, abs(uv.x - .5)); float r = h(id + 3.7), r2 = h(id + 9.1), r3 = h(id * 1.7 + 21.);
  bool mine = side < .5 && all(equal(id, pick)); float lit = side < .5 ? booked[int(id.x + id.y * ${COLS.toFixed(1)} + .5)] : step(.40, r); if (mine) lit = on;
  // the room behind the glass
  vec3 o = vec3((uv - .5) * C, 0.), d = vec3(rd.xy, -abs(rd.z)); vec3 R = vec3(C.x * .5, C.y * .5, 4.6);
  float tx = ((d.x > 0. ? R.x : -R.x) - o.x) / d.x, ty = ((d.y > 0. ? R.y : -R.y) - o.y) / d.y, tz = R.z / -d.z, t = min(tx, min(ty, tz)); vec3 p = o + d * t;
  vec3 warm = mix(vec3(1., .62, .30), vec3(1., .74, .46), r2); vec3 wall = mix(vec3(.62, .52, .44), vec3(.44, .50, .52), step(.6, r3)); vec3 col;
  if (t == tz) { col = wall * (.97 + .03 * sin(p.x * 60.)); vec2 q = p.xy; float fr = box(q, vec2(-.92, .22), vec2(.92, 1.16), .012), pic = box(q, vec2(-.87, .27), vec2(.87, 1.11), .012);
    vec3 art = mix(vec3(.86, .50, .26), vec3(.95, .80, .60), smoothstep(.55, 1.05, q.y)); art = mix(art, vec3(1., .86, .62), smoothstep(.15, .135, length(q - vec2(.38, .84)))); art = mix(art, vec3(.42, .24, .20), smoothstep(.012, -.012, q.y - .66 - .10 * sin(q.x * 3.2 + r * 9.))); art = mix(art, vec3(.16, .17, .20), smoothstep(.012, -.012, q.y - .47 - .07 * sin(q.x * 4.6 + 2. + r * 5.)));
    col = mix(col, vec3(.10, .06, .04), fr); col = mix(col, art * .62, pic);
    float hb = rbox(q, vec2(0., -.95), vec2(1.32, .82), .06, .012); vec3 wood = vec3(.30, .17, .11) * (.55 + .45 * smoothstep(0., .22, abs(fract(q.x * 2.27 + .5) - .5) * 2.)); col = mix(col, wood, hb); col *= 1. - .35 * box(q, vec2(-1.36, -.16), vec2(1.36, -.10), .05); }
  else if (t == ty) col = d.y > 0. ? vec3(.80, .74, .66) : vec3(.36, .21, .13) * (.72 + .28 * smoothstep(0., .04, abs(fract(p.x * 1.6) - .5))) * (.85 + .3 * n(vec2(p.x * 9., p.z * 1.2)));
  else { col = wall * .8; float door = box(vec2(p.z, p.y), vec2(-3.6, -1.65), vec2(-2.7, .55), .02); col = mix(col, vec3(.22, .13, .09), door * step(0., d.x)); }
  if (t == ty && d.y < 0.) { float rug = rbox(p.xz, vec2(0., -2.6), vec2(1.75, 1.15), .05, .02); col = mix(col, vec3(.62, .52, .42) * (.86 + .14 * sin(p.z * 40.)), rug); col *= 1. - .55 * rbox(p.xz, vec2(0., -3.4), vec2(1.3, 1.3), .2, .16); }
  float li = light(p); col *= li;
  // the bed is a real block: a front and a top. two small tables and lamps stand beside it
  float tt = d.y < 0. ? (-.92 - o.y) / d.y : 99.; vec3 a = o + d * tt; if (tt < t && abs(a.x) < 1.16 && a.z < -2.35 && a.z > -4.55) { float w = .93 + .09 * n(a.xz * vec2(3., 5.)); vec3 k = mix(vec3(.95, .90, .84), vec3(.13, .27, .28), smoothstep(-3.25, -3.23, a.z)); col = k * w * light(a) * .95; col *= 1. - .3 * smoothstep(1.02, 1.16, abs(a.x)); }
  float tb = 2.35 / -d.z; vec3 b = o + d * tb; if (tb < t) { float bed = rbox(b.xy, vec2(0., -1.24), vec2(1.17, .33), .05, .008); vec3 k = mix(vec3(.13, .27, .28), vec3(.24, .14, .09), step(b.y, -1.40)); col = mix(col, k * (.80 + .20 * n(vec2(b.x * 7., b.y * 1.5))) * (light(b) * 1.1 + .10), bed); }
  float tp = 4.15 / -d.z; vec3 c0 = o + d * tp; if (tp < t && (tt > tp || c0.y > -.92)) for (int k = 0; k < 2; k++) { vec2 c = vec2(k == 0 ? -.55 : .55, -.70), q = c0.xy; float pl = rbox(q, c, vec2(.47, .25), .15, .012); col = mix(col, vec3(1., .95, .88) * (.62 + .5 * smoothstep(-.24, .2, q.y - c.y)) * light(c0), pl); }
  float tl = 4.0 / -d.z; vec3 q = o + d * tl; float lamp = 0.; if (tl <= t + .01) for (int k = 0; k < 2; k++) { vec2 c = q.xy - vec2(k == 0 ? -1.62 : 1.62, -.05); float tab = rbox(c, vec2(0., -1.12), vec2(.27, .36), .02, .01); col = mix(col, vec3(.27, .16, .10) * (light(q) * .8) * (1. - .5 * box(c, vec2(-.27, -1.13), vec2(.27, -1.11), .008)), tab);
    col = mix(col, vec3(.55, .40, .22), box(c, vec2(-.018, -.78), vec2(.018, -.20), .006)); float hw = .235 - .20 * (c.y + .20); lamp += smoothstep(hw + .012, hw - .012, abs(c.x)) * smoothstep(-.212, -.20, c.y) * (1. - smoothstep(.20, .212, c.y)) * (.70 + .5 * exp(-9. * dot(c, c))); }
  vec3 room = col * warm * 1.30; room = mix(room, warm * 1.55, clamp(lamp, 0., 1.)); room += warm * lamp * .35;
  // curtains
  float open = mine ? .46 * curtain : mix(.03, .40, r2 * r2); float cx = abs(uv.x - .5) * 2., edge = 1. - (0.5 - open) * 2.; edge = mix(.12, .86, clamp(open / .46, 0., 1.)); float cur = smoothstep(edge - .012, edge + .012, cx); float fold = .62 + .38 * sin(uv.x * 118. + 2. * sin(uv.y * 4. + r * 9.)); vec3 cloth = warm * mix(vec3(1., .82, .62), vec3(.9, .74, .66), r3) * fold * (.55 + .5 * smoothstep(0., .9, 1. - abs(uv.y - .45))); room = mix(room, cloth * (mine ? .85 : .62), cur * .94);
  float power = mine ? 1.55 : mix(.55, 1.0, r3); room = pow(max(room, 0.), vec3(1.75)) * vec3(1.12, .92, .74) * power * 1.15;
  float calm = mine ? 1. : 1. - .80 * clamp(on, 0., 1.); room *= calm;
  // dark room: only the night in the glass
  vec3 rf = reflect(rd, vec3(0, 0, 1)); float sky = smoothstep(-.35, .75, rf.y); vec3 night = mix(vec3(.004, .008, .016), vec3(.012, .026, .058), sky) + vec3(.020, .030, .050) * pow(n(vec2(rf.x * 7. + 3., rf.y * 9.)), 3.); float fr = .10 + .9 * pow(max(1. - abs(rd.z), 0.), 4.);
  vec3 dark = night * (1. + 1.0 * fr) + col * vec3(.004, .008, .014);
  vec3 g3 = mix(dark, room + night * .35 * fr, clamp(lit, 0., 1.3)); float rim = glass * (1. - box(uv, lo + .012, hi - .018, px)); if (mine) g3 += (vec3(1., .80, .52) * rim * 2.4 + vec3(1., .74, .44) * (.05 + .16 * smoothstep(.9, .0, length((uv - vec2(.42, .5)) * vec2(1.5, 1.3))))) * hover;
  // frame and wall
  vec3 stone = vec3(.016, .017, .021) * (.8 + .45 * n(vP.xy * vec2(2.2, 7.))); float up = smoothstep(.0, .10, uv.y) * 0. + 1.; stone *= up; vec3 spill = warm * lit * calm * .16 * smoothstep(.12, .0, abs(uv.y - lo.y) ) ; vec3 metal = vec3(.006, .007, .009);
  vec3 c = mix(stone + spill, g3, glass); c = mix(c, metal + warm * lit * calm * .05, glass * bar); c = mix(c, metal, glass * (1. - box(uv, lo + .006, hi - .009, px)) * .9 * (mine ? 1. - hover : 1.));
  if (!(c.r + c.g + c.b < 1e4)) c = vec3(0.); gl_FragColor = vec4(max(c, 0.), 1.);
}`;
export function scene(canvas, W, H, ratio = 2) {
  const R = new THREE.WebGLRenderer({ canvas, antialias: true, preserveDrawingBuffer: true });
  R.setPixelRatio(ratio);
  R.setSize(W, H, false);
  R.toneMapping = THREE.ACESFilmicToneMapping;
  R.toneMappingExposure = 1.25;
  const S = new THREE.Scene(),
    cam = new THREE.PerspectiveCamera(30, W / H, 0.5, 900);
  S.fog = new THREE.FogExp2(0x0a1220, 0.0042);
  const faces = [];
  const w = COLS * CW,
    d = SIDE * CW,
    ht = FLOORS * CH;
  const face = (cols, rows, side, seed) => {
    const g = new THREE.PlaneGeometry(cols * CW, rows * CH);
    g.translate((cols * CW) / 2, (rows * CH) / 2, 0);
    const m = new THREE.ShaderMaterial({
      vertexShader:
        'varying vec3 vP; varying vec3 vN; void main(){ vP = position; vN = normal; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
      fragmentShader: frag,
      uniforms: {
        cam: { value: new THREE.Vector3() },
        cells: { value: new THREE.Vector2(cols, rows) },
        seed: { value: seed },
        time: { value: 0 },
        pick: { value: new THREE.Vector2(2, 4) },
        on: { value: 0 },
        hover: { value: 0 },
        curtain: { value: 1 },
        booked: { value: BOOKED.flat() },
        side: { value: side },
      },
    });
    const o = new THREE.Mesh(g, m);
    faces.push(o);
    return o;
  };
  const B = new THREE.Group();
  S.add(B);
  const front = face(COLS, FLOORS, 0, 0.31);
  front.position.set(0, BASE, 0);
  B.add(front);
  const sd = face(SIDE, FLOORS, 1, 0.77);
  sd.rotation.y = Math.PI / 2;
  sd.position.set(w, BASE, 0);
  B.add(sd);
  const std = (c, o = {}) => new THREE.MeshStandardMaterial({ color: c, roughness: 0.72, metalness: 0.1, ...o }),
    box = (x, y, z, a, b, c, m) => {
      const o = new THREE.Mesh(new THREE.BoxGeometry(a, b, c), m);
      o.position.set(x + a / 2, y + b / 2, z + c / 2);
      B.add(o);
      return o;
    };
  const slab = std(0x24262c),
    glass = new THREE.MeshPhysicalMaterial({
      color: 0x9fc4d6,
      transparent: true,
      opacity: 0.075,
      roughness: 0.5,
      metalness: 0,
      specularIntensity: 0,
    }),
    rail = std(0x15171c, { metalness: 0.8, roughness: 0.35 }),
    strip = new THREE.MeshBasicMaterial({ color: new THREE.Color(1.5, 0.82, 0.42) });
  for (let f = 0; f <= FLOORS; f++) {
    const y = BASE + f * CH;
    box(-0.5, y - 0.19, -d - 0.1, w + 1.6 - 0.0, 0.38, d + 1.5, slab);
    if (f < FLOORS) {
      box(-0.45, y + 0.19, 1.3, w + 1.45, 0.95, 0.04, glass);
      box(-0.45, y + 1.14, 1.28, w + 1.5, 0.06, 0.08, rail);
      box(w + 1.0, y + 0.19, -d, 0.04, 0.95, d + 1.3, glass);
      box(w + 0.98, y + 1.14, -d, 0.08, 0.06, d + 1.36, rail);
    }
  }
  for (let c = 0; c <= COLS; c++) box(c * CW - 0.11, BASE, 0, 0.22, ht, 1.22, slab);
  for (let c = 1; c <= SIDE; c++) box(w, BASE, -c * CW - 0.11, 0.95, ht, 0.22, slab);
  box(w - 0.02, BASE, -0.1, 1.0, ht, 0.22, slab);
  box(-0.5, BASE + ht + 0.19, -d, w + 1.6, 0.9, d + 1.4, std(0x23252c));
  box(-0.55, BASE + ht + 0.3, 1.36, w + 1.7, 0.07, 0.06, strip);
  box(w + 1.08, BASE + ht + 0.3, -d, 0.06, 0.07, d + 1.4, strip);
  // lobby
  box(0, 0, -d, w, BASE - 0.19, d - 1.2, new THREE.MeshBasicMaterial({ color: new THREE.Color(0.17, 0.075, 0.026) }));
  for (let i = 0; i <= 10; i++) box((i * w) / 10 - 0.06, 0, -1.25, 0.12, BASE - 0.19, 0.12, rail);
  for (let i = 0; i < 9; i++)
    box(1.4 + i * 2.15, 3.2 + 0.5 * Math.sin(i * 2.3), -1.0, 0.26, 0.26, 0.26, new THREE.MeshBasicMaterial({ color: new THREE.Color(4, 2.5, 1.3) }));
  box(w * 0.32, 3.55, 0, w * 0.36, 0.24, 4.4, slab);
  box(w * 0.32, 3.5, 4.34, w * 0.36, 0.06, 0.07, strip);
  const sg = document.createElement('canvas');
  sg.width = 1024;
  sg.height = 160;
  const x = sg.getContext('2d');
  x.fillStyle = '#fff';
  x.font = '700 118px Title';
  x.textAlign = 'center';
  x.textBaseline = 'middle';
  x.letterSpacing = '22px';
  x.fillText('RIVERSIDE', 512, 84);
  const st = new THREE.CanvasTexture(sg);
  st.colorSpace = THREE.SRGBColorSpace;
  const sign = new THREE.Mesh(
    new THREE.PlaneGeometry(12.8, 2),
    new THREE.MeshBasicMaterial({ map: st, transparent: true, color: new THREE.Color(1.9, 1.25, 0.75) }),
  );
  sign.position.set(w * 0.5, BASE + ht + 2.35, 0.9);
  B.add(sign);
  // wet ground: the building again, upside down, broken up by ripples
  const M = B.clone();
  M.scale.y = -1;
  M.traverse((o) => {
    if (o.isMesh && o.material.side !== undefined && !(o.material instanceof THREE.ShaderMaterial)) {
      o.material = o.material.clone();
      o.material.side = THREE.DoubleSide;
    }
  });
  const mf = [];
  M.traverse((o) => {
    if (o.material instanceof THREE.ShaderMaterial) {
      o.material = o.material.clone();
      o.material.side = THREE.DoubleSide;
      mf.push(o);
    }
  });
  S.add(M);
  const gm = new THREE.ShaderMaterial({
    transparent: true,
    vertexShader:
      'varying vec3 w; void main(){ vec4 q = modelMatrix * vec4(position,1.); w = q.xyz; gl_Position = projectionMatrix * viewMatrix * q; }',
    fragmentShader: `varying vec3 w; float h(vec2 p){ p = fract(p*vec2(123.34,456.21)); p += dot(p,p+45.32); return fract(p.x*p.y);} float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);} void main(){ float k = n(w.xz*vec2(.22,1.1))*.6 + n(w.xz*vec2(1.,4.))*.4; float a = mix(.60,.96,smoothstep(.35,.72,k)); gl_FragColor = vec4(vec3(.008,.013,.022)+vec3(.03,.018,.01)*smoothstep(16.,0.,w.z), a); }`,
  });
  const gr = new THREE.Mesh(new THREE.PlaneGeometry(600, 600), gm);
  gr.rotation.x = -Math.PI / 2;
  gr.position.y = 0.01;
  S.add(gr);
  // sky and the town far away
  const sky = new THREE.Mesh(
    new THREE.SphereGeometry(700, 32, 32),
    new THREE.ShaderMaterial({
      side: THREE.BackSide,
      depthWrite: false,
      vertexShader: 'varying vec3 v; void main(){ v = normalize(position); gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.); }',
      fragmentShader: `varying vec3 v; float h(vec2 p){ p = fract(p*vec2(123.34,456.21)); p += dot(p,p+45.32); return fract(p.x*p.y);} void main(){ float y = v.y; vec3 c = mix(vec3(.050,.034,.050), vec3(.010,.021,.050), smoothstep(-.02,.22,y)); c = mix(c, vec3(.002,.005,.015), smoothstep(.10,.6,y)); vec2 q = vec2(atan(v.x,v.z)*90., y*110.); vec2 i=floor(q); float s = step(.982,h(i))*smoothstep(.35,.0,length(fract(q)-.5)); c += s*vec3(.6,.7,.9)*smoothstep(.1,.4,y)*h(i+4.); gl_FragColor = vec4(c,1.); }`,
    }),
  );
  S.add(sky);
  const pt = [],
    pc = [];
  let q = 5;
  const rnd = () => (q = (q * 16807) % 2147483647) / 2147483647;
  for (let i = 0; i < 420; i++) {
    const a = -Math.PI * 0.5 + (rnd() - 0.5) * 2.4,
      r = 190 + rnd() * 160;
    pt.push(Math.cos(a) * r, 1 + rnd() * rnd() * 22, Math.sin(a) * r);
    const k = rnd();
    pc.push(1.2, k > 0.3 ? 0.72 : 0.95, k > 0.3 ? 0.36 : 1.1);
  }
  const pg = new THREE.BufferGeometry();
  pg.setAttribute('position', new THREE.Float32BufferAttribute(pt, 3));
  pg.setAttribute('color', new THREE.Float32BufferAttribute(pc, 3));
  S.add(new THREE.Points(pg, new THREE.PointsMaterial({ size: 1.3, vertexColors: true, fog: false, transparent: true, opacity: 0.8 })));
  S.add(new THREE.HemisphereLight(0x5d7fc8, 0x2a1a10, 0.3));
  const moon = new THREE.DirectionalLight(0x8fb2ff, 0.75);
  moon.position.set(30, 50, 60);
  S.add(moon);
  const warm = new THREE.PointLight(0xffa050, 190, 40, 1.7);
  warm.position.set(w / 2, 5, 9);
  S.add(warm);
  const mine = new THREE.PointLight(0xffb870, 0, 16, 1.6);
  S.add(mine);
  const C = new EffectComposer(R, new THREE.WebGLRenderTarget(W * ratio, H * ratio, { type: THREE.HalfFloatType, samples: 4 }));
  C.setPixelRatio(ratio);
  C.setSize(W, H);
  C.addPass(new RenderPass(S, cam));
  const bloom = new UnrealBloomPass(new THREE.Vector2(W, H), 0.38, 0.75, 0.72);
  C.addPass(bloom);
  C.addPass(new OutputPass());
  const v = new THREE.Vector3();
  const resize = (w1, h1) => {
    W = w1;
    H = h1;
    R.setSize(W, H, false);
    C.setSize(W, H);
    cam.aspect = W / H;
    cam.updateProjectionMatrix();
  };
  return {
    cam,
    resize,
    w,
    d,
    ht,
    bloom,
    front,
    center: (c, f) => new THREE.Vector3((c + 0.5) * CW, BASE + (f + 0.5) * CH, 0),
    project(p) {
      v.copy(p).project(cam);
      return [((v.x + 1) / 2) * W, ((1 - v.y) / 2) * H];
    },
    draw({ pick = [-1, -1], on = 0, hover = 0, time = 0, curtain = on }) {
      cam.updateMatrixWorld();
      S.updateMatrixWorld();
      for (const o of [...faces, ...mf]) {
        const u = o.material.uniforms;
        u.cam.value.copy(cam.position);
        o.worldToLocal(u.cam.value);
        u.pick.value.set(...pick);
        u.on.value = on;
        u.hover.value = hover;
        u.curtain.value = curtain;
        u.time.value = time;
      }
      mine.position.set((pick[0] + 0.5) * CW, BASE + (pick[1] + 0.5) * CH, 2.6);
      mine.intensity = 26 * on;
      C.render();
    },
  };
}
