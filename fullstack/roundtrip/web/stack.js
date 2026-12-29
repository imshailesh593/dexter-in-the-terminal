// The machine under the button: three slabs of glass, one light, drawn per pixel.
const FRAG = `#version 300 es
precision highp float;
uniform vec2 size; uniform float time, open, eye, gap;
uniform mat3 inv; uniform vec3 from;
uniform vec4 trail[96];      // where the light has been: xyz, strength
uniform vec4 head[2];        // where it is now
uniform vec4 hit[3];         // per slab: x, y, seconds since the light landed
uniform float row, job, fail; // the new database row, the job on the belt
out vec4 color;

const vec3 CORAL = vec3(1., .36, .20), TEAL = vec3(.10, .86, .70), VIOLET = vec3(.56, .42, 1.);
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float box(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.)) + min(max(q.x, q.y), 0.) - r; }
float ring(float d, float w) { return exp(-d * d / (w * w)); }

// light that the travelling pulse throws on a point
vec3 lit(vec3 p) {
  vec3 c = vec3(0);
  for (int i = 0; i < 2; i++) { vec3 d = p - head[i].xyz; c += head[i].w * vec3(1., .72, .34) / (1. + dot(d, d) / 2600.); }
  return c;
}
float wave(int i, vec2 p) { float a = hit[i].z, r = length(p - hit[i].xy); return ring(r - a * 520., 26. + a * 40.) * exp(-a * 2.2) * step(0., a); }

// API: a field of checks that light up as the request passes
vec3 api(vec2 p) {
  vec2 g = mod(p, 22.) - 11.; float dot_ = smoothstep(3.4, 2.2, length(g)), w = wave(0, p);
  float a = hit[0].z, r = length(p - vec2(0, 20.)), turn = atan(p.y - 20., p.x);
  float ticks = smoothstep(.35, .5, abs(fract(turn * 36. / 6.2832 + time * .3) - .5) * 2.) * smoothstep(9., 7., abs(r - 138.));
  float sweep = smoothstep(0., .1, a - mod(turn + 1.5708, 6.2832) / 6.2832 * .75) * step(0., a);
  float rim = ring(abs(r - 112.), 2.2) + ring(abs(r - 164.), 1.6);
  return CORAL * (dot_ * (.20 + 2.6 * w) + rim * (.5 + .7 * sweep) + ticks * (.22 + 2.4 * sweep * exp(-max(a - 1., 0.) * .5))) + vec3(1., .8, .6) * w * .35;
}
// QUEUE: three belts, one job is ours
vec3 belt(vec2 p) {
  float lane = clamp(floor((p.x + 195.) / 130.), 0., 2.), x = p.x + 195. - lane * 130. - 65.;
  float y = mod(p.y - time * (26. + lane * 9.) + lane * 47., 96.) - 48., d = box(vec2(x, y), vec2(44, 32), 14.);
  float fade = smoothstep(470., 380., abs(p.y)), rail = ring(abs(abs(x) - 58.), 1.3);
  float mine = lane == 1. ? 1. : 0., on = job > -900. ? 1. : 0.;
  vec3 c = VIOLET * fade * (rail * .55 + (smoothstep(1.5, -1.5, d) * .17 + ring(abs(d), 1.6) * .7) * (1. - mine * on * smoothstep(118., 84., abs(p.y - job))));
  float me = box(vec2(x, p.y - job), vec2(46, 36), 15.);
  c += mine * on * (vec3(1., .78, .38) * (smoothstep(2., -2., me) * 1.1 + ring(max(me, 0.), 16.) * .7));
  float gate = ring(abs(p.y - 250.), 2.4) + .35 * ring(abs(p.y - 250.), 16.);
  return c + VIOLET * gate * (.7 + 2.5 * exp(-abs(job - 250.) / 30.)) * step(abs(p.x), 200.) + VIOLET * wave(2, p) * .8;
}

void main() {
  vec2 px = vec2(gl_FragCoord.x, size.y - gl_FragCoord.y) / size * vec2(440, 956) - vec2(220, 478);
  vec3 o = from, d = normalize(inv * vec3(px, -eye));
  vec3 c = vec3(0); float T = 1.; float past[4]; past[0] = 1.;

  // the phone screen itself is a slab too: here is its edge
  for (int j = 0; j < 12; j++) {
    vec3 p = o + d * ((-float(j) * 2. - o.z) / d.z); float e = box(p.xy, vec2(220, 478), 62.);
    float a = smoothstep(1., -1., e); vec3 metal = mix(vec3(.36, .20, .10), vec3(1., .76, .36), smoothstep(-3., 0., e) * (.3 + .7 * float(j < 2 || j > 10)));
    c += T * a * (metal * .8 + lit(p) * .5); T *= 1. - a;
  }
  past[0] = T;

  for (int i = 0; i < 3; i++) {
    float z0 = -gap * float(i + 1); vec3 tint = i == 0 ? CORAL : i == 1 ? TEAL : VIOLET;
    if (i == 1) for (int j = 14; j > 0; j--) {          // DATABASE: every row is a block
      float h = float(j) * 5.; vec3 p = o + d * ((z0 + h - o.z) / d.z); vec2 id = floor(p.xy / 26.), q = mod(p.xy, 26.) - 13.;
      if (box(p.xy, vec2(204, 462), 48.) > 0.) continue;
      float mine = float(id == vec2(2., 3.)), n = hash(id), w = wave(1, p.xy);
      float tall = mix(6. + 44. * n * n * n + 26. * w, 70. * row, mine), a = smoothstep(1., -1., box(q, vec2(10.2), 3.)) * step(h, tall);
      float top = smoothstep(6., 0., tall - h), edge = smoothstep(-3.2, -.4, box(q, vec2(10.2), 3.));
      vec3 k = TEAL * (.05 + .22 * h / 50. + top * (.16 + .5 * n) + edge * top * .5 + 1.5 * w) + lit(p) * (.25 + .6 * top);
      k = mix(k, vec3(1., .80, .40) * (.9 + .7 * top), mine * row);
      c += T * a * k; T *= 1. - a * .94;
    }
    for (int j = 0; j < 9; j++) {                        // the glass
      vec3 p = o + d * ((z0 - float(j) * 3. - o.z) / d.z); float e = box(p.xy, vec2(220, 478), 62.), in_ = smoothstep(1., -1., e);
      float edge = exp(-e * e / 7.) * in_; vec3 k = tint * edge * (j == 0 || j == 8 ? 1.5 : .28); float a = in_ * .055 + edge * .16;
      if (j == 0) {
        vec3 pat = i == 0 ? api(p.xy) : i == 2 ? belt(p.xy) : TEAL * ring(mod(p.x, 26.) - 13., 14.) * .02;
        k += (pat + lit(p) * (tint * .5 + .32)) * in_ + tint * .045 * in_; a = in_ * .52 + edge * .3;
        k += in_ * tint * pow(1. - abs(d.z), 3.) * .35;
        k += in_ * .06 * smoothstep(.0, 1., sin((p.x * .7 + p.y) * .008 + 1.2 + float(i)));   // a soft window reflection
      }
      c += T * k; T *= 1. - a;
    }
    past[i + 1] = T;
  }
  // the room
  vec2 u = px / 478.; vec3 bg = mix(vec3(.047, .026, .062), vec3(.115, .045, .085), exp(-dot(u - vec2(.2, -.5), u - vec2(.2, -.5)) * 1.6)) + vec3(.02, .05, .06) * exp(-dot(u - vec2(-.3, .6), u - vec2(-.3, .6)) * 2.);
  c += T * bg;

  // the light, dimmed by whatever glass is in front of it
  vec3 glow = vec3(0);
  for (int i = 0; i < 96; i++) {
    if (trail[i].w <= 0.) continue; vec3 q = trail[i].xyz - o; vec3 off = q - d * dot(q, d); float r2 = dot(off, off);
    int layer = int(clamp(floor(-trail[i].z / gap + .02), 0., 3.));
    glow += past[layer] * trail[i].w * (vec3(1., .62, .22) * exp(-r2 / 110.) * .42 + vec3(1., .40, .12) * .035 / (1. + r2 / 700.));
  }
  for (int i = 0; i < 2; i++) {
    vec3 q = head[i].xyz - o; vec3 off = q - d * dot(q, d); float r2 = dot(off, off);
    int layer = int(clamp(floor(-head[i].z / gap + .02), 0., 3.));
    glow += past[layer] * head[i].w * (vec3(1., .95, .82) * exp(-r2 / 330.) * 3.4 + vec3(1., .55, .2) * .7 / (1. + r2 / 900.));
  }
  c += mix(glow, glow.rrr * vec3(1., .16, .1), fail) * open;
  c = 1. - exp(-c * 1.35);
  color = vec4(pow(c, vec3(.92)) + (hash(gl_FragCoord.xy + time) - .5) / 170., 1);
}`;

export const EYE = 1500, LAYER = 540;

export function createStack(canvas) {
  const gl = canvas.getContext('webgl2', { antialias: false, preserveDrawingBuffer: true });
  if (!gl) return { draw() {} }; // very old browser: the order still works
  const part = (type, text) => { const s = gl.createShader(type); gl.shaderSource(s, text); gl.compileShader(s); return s; };
  const program = gl.createProgram();
  gl.attachShader(program, part(gl.VERTEX_SHADER, '#version 300 es\nvoid main(){gl_Position=vec4(vec2(gl_VertexID%2,gl_VertexID/2)*4.-1.,0,1);}'));
  gl.attachShader(program, part(gl.FRAGMENT_SHADER, FRAG));
  gl.linkProgram(program);
  if (!gl.getProgramParameter(program, gl.LINK_STATUS)) throw Error(program && gl.getShaderInfoLog(gl.getAttachedShaders(program)[1]));
  gl.useProgram(program);
  const at = name => gl.getUniformLocation(program, name);
  const u = Object.fromEntries(['size', 'time', 'open', 'eye', 'gap', 'inv', 'from', 'trail', 'head', 'hit', 'row', 'job', 'fail'].map(n => [n, at(n)]));

  return {
    draw(view, s) {
      gl.viewport(0, 0, canvas.width, canvas.height);
      gl.uniform2f(u.size, canvas.width, canvas.height);
      for (const n of ['time', 'open', 'gap', 'row', 'job', 'fail']) gl.uniform1f(u[n], n === 'gap' ? view.gap : s[n]);
      gl.uniform1f(u.eye, EYE);
      gl.uniformMatrix3fv(u.inv, false, view.inverse);
      gl.uniform3fv(u.from, view.from);
      gl.uniform4fv(u.trail, s.trail.flat());
      gl.uniform4fv(u.head, s.heads.flat());
      gl.uniform4fv(u.hit, s.hits.flat());
      gl.drawArrays(gl.TRIANGLES, 0, 3);
    },
  };
}

// One camera for both worlds: the CSS screen on top and the shader below it.
export function look(open, turn) {
  const rad = Math.PI / 180, rx = 57 * open * rad, rz = (-40 * open + turn) * rad;
  const s = 1 - .56 * open, gap = Math.max(1, LAYER * open), y = -318 * open;
  const [cx, sx, cz, sz] = [Math.cos(rx), Math.sin(rx), Math.cos(rz), Math.sin(rz)];
  const R = [[cz, -sz, 0], [cx * sz, cx * cz, -sx], [sx * sz, sx * cz, cx]];
  const back = v => [0, 1, 2].map(i => (R[0][i] * v[0] + R[1][i] * v[1] + R[2][i] * v[2]) / s);
  return {
    gap,
    css: `translate(0,${y}px) scale3d(${s},${s},${s}) rotateX(${rx}rad) rotateZ(${rz}rad)`,
    inverse: [0, 1, 2].flatMap(col => [0, 1, 2].map(row => R[col][row] / s)), // columns of the inverse
    from: back([0, -y, EYE]),
  };
}
