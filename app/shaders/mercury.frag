#version 460 core
#include <flutter/runtime_effect.glsl>
precision highp float;
uniform vec2 uSize;     // the canvas, 440 wide
uniform vec2 uDial;     // where the middle of the dial sits on it
uniform float uTime;
uniform float uVolume;  // 0 to 1
uniform float uBeat;    // counts beats: 3.5 is halfway to the fourth
uniform vec3 uRoom;     // colour of the room, seen in the metal
out vec4 fragColor;

const float POOL = 1.42, RING = 1.98, TUBE = .215, FILL = .135, LOW = .19;

float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }

// How hard the beat hits at this distance: it starts in the middle and rolls out.
float thump(float r) { float b = uBeat - r * .16, x = fract(b); return 1.35 * smoothstep(0.0, .14, x) * exp(-3.9 * x) * (mod(floor(b), 4.0) < .5 ? 1.0 : .78); }

// The liquid is a height map: a calm pool, with a hexagon of spikes pulled out of it.
float steep; // how fast the liquid can rise here, so the ray knows how far it may step
float height(vec2 p) {
  float r = length(p), rim = smoothstep(POOL, POOL - .42, r), pool = .15 * sqrt(max(0.0, 1.0 - pow(r / POOL, 6.0)));
  float a = uTime * .10 + uVolume * .9, c = cos(a), s = sin(a);
  vec2 q = mat2(c, s, -s, c) * p * 1.86, g = vec2(1.0, 1.7320508);
  q += g * .5; // one spike stands exactly in the middle
  vec2 u = mod(q, g) - g * .5, v = mod(q - g * .5, g) - g * .5, w = dot(u, u) < dot(v, v) ? u : v;
  float cone = max(0.0, 1.0 - sqrt(dot(w, w) + .0022) / .59);
  float wob = .84 + .16 * sin(q.x * 1.3 + uTime * 2.1) * sin(q.y * 1.1 - uTime * 1.7);
  float pull = uVolume * (.34 + 1.85 * exp(-r * r * 1.7)) * (.50 + .62 * thump(r)) * wob;
  float ripple = .012 * sin(r * 17.0 - uTime * 7.0) * exp(-r * 1.1) * (1.0 - uVolume * .6);
  steep = pull * 9.0;
  return pool + rim * (pull * pow(cone, 1.75) * 1.75 + pull * .06 + ripple);
}

// A studio: one big light above, a strip on each side, a dark line where the walls meet the floor.
vec3 studio(vec3 d) {
  vec3 c = d.y > 0.0 ? uRoom * mix(.62, 1.05, smoothstep(.1, .85, d.y)) : mix(uRoom, vec3(.8), .22) * mix(.80, .30, smoothstep(.1, .95, -d.y));
  c *= 1.0 - .90 * exp(-pow((d.y + .05) * 5.2, 2.0));
  vec2 up = d.xz / max(d.y, .06);
  float top = smoothstep(.06, -.06, max(abs(up.x + .15) - .62, abs(up.y - .35) - .34)) * step(.06, d.y);
  float side = atan(d.x, d.z);
  float left = smoothstep(.07, -.07, abs(side + 1.55) - .30) * smoothstep(-.92, -.70, d.y) * smoothstep(.86, .74, d.y);
  float right = smoothstep(.05, -.05, abs(side - 1.25) - .13) * smoothstep(-.95, -.75, d.y) * smoothstep(.92, .8, d.y);
  float front = smoothstep(.5, 0.0, abs(abs(side) - 2.75)) * smoothstep(-1.0, -.55, d.y) * smoothstep(.1, -.15, d.y);
  return c + vec3(1.0, .99, .97) * (top * 1.2 + left * 1.0 + right * .75 + front * .62);
}

float torus(vec3 p, float r) { return length(vec2(length(p.xz) - RING, p.y - LOW)) - r; }
// a bent tube that starts at the front left and ends at the angle "to"
float arc(vec3 p, float r, float to) {
  float a = atan(p.x, p.z), mid = (to - 2.356) * .5, reach = (to + 2.356) * .5;
  if (abs(a - mid) < reach) return torus(p, r);
  float e = abs(a - to) < abs(a + 2.356) ? to : -2.356;
  if (a > 2.5 && to < 1.2) e = -2.356;
  return length(p - vec3(sin(e) * RING, LOW, cos(e) * RING)) - r;
}
vec3 bend(vec3 p, float r, float to) {
  vec2 e = vec2(.004, 0);
  return normalize(vec3(arc(p + e.xyy, r, to) - arc(p - e.xyy, r, to), arc(p + e.yxy, r, to) - arc(p - e.yxy, r, to), arc(p + e.yyx, r, to) - arc(p - e.yyx, r, to)));
}

void main() {
  vec2 px = (FlutterFragCoord().xy - uDial) / 440.0;
  // the camera looks down at the dial; mercury_dial.dart uses the same numbers
  vec3 o = vec3(0.0, 6.4, -8.6), f = normalize(vec3(0.0, .35, 0.0) - o), r = vec3(1, 0, 0), up = cross(f, r);
  vec3 d = normalize(f * 2.18 + r * px.x - up * px.y);

  vec4 back = vec4(0), metal = vec4(0), drop = vec4(0), glass = vec4(0);
  float tm = 1e5, td = 1e5;

  // shadow on the table
  vec3 g = o + d * (-o.y / d.y); float gr = length(g.xz - vec2(.10, -.10));
  back.a = .34 * smoothstep(2.7, 1.75, gr) + .22 * smoothstep(POOL + .22, POOL, length(g.xz));

  // the liquid
  float top = .30 + 4.0 * uVolume, t = (top - o.y) / d.y, end = -o.y / d.y;
  float b = dot(o.xz, d.xz), a2 = dot(d.xz, d.xz), disc = b * b - a2 * (dot(o.xz, o.xz) - POOL * POOL);
  if (disc > 0.0) {
    t = max(t, (-b - sqrt(disc)) / a2); end = min(end, (-b + sqrt(disc)) / a2);
    float was = t; bool hit = false;
    for (int i = 0; i < 120; i++) {
      if (t > end) break;
      vec3 p = o + d * t; float gap = p.y - height(p.xz);
      if (gap < .004) { hit = true; break; }
      was = t; t += max(.004, gap / (.7 + .8 * steep));
    }
    if (hit) {
      for (int i = 0; i < 5; i++) { float m = (was + t) * .5; vec3 p = o + d * m; if (p.y < height(p.xz)) t = m; else was = m; }
      vec3 p = o + d * t; float h = height(p.xz), e = .008;
      vec3 n = normalize(vec3(h - height(p.xz + vec2(e, 0)), e, h - height(p.xz + vec2(0, e))));
      vec3 m = reflect(d, n);
      vec3 c = studio(m);
      // spikes see each other: valleys are darker, and a ray that leaves low picks up its neighbour
      float open = smoothstep(-1.0, -.2, m.y + (p.y - .15) * .6);
      c = mix(uRoom * .10 + studio(reflect(m, normalize(vec3(-m.x, .45, -m.z)))) * .38, c, open);
      c *= mix(1.0 - .45 * uVolume, 1.0, smoothstep(.05, .2 + .7 * uVolume, p.y));
      metal = vec4(c * vec3(.95, .97, 1.0), smoothstep(POOL, POOL - .02, length(p.xz))); tm = t;
    }
  }

  // loud enough, and drops jump off the tips
  for (int i = 0; i < 6; i++) {
    float k = float(i), beat = uBeat + hash(k + 3.0) * .22, n = floor(beat), x = fract(beat);
    float loud = smoothstep(.62 + .05 * k, .80 + .04 * k, uVolume); if (loud <= 0.0) continue;
    float turn = hash(n * 7.0 + k) * 6.283, far = .10 + .62 * hash(n * 3.0 + k * 5.0);
    vec3 q = vec3(sin(turn) * far * (.6 + x), .9 + loud * (1.0 + 1.3 * hash(k + n)) * 4.0 * x * (1.0 - x) + .9 * loud, cos(turn) * far * (.6 + x));
    float size = (.055 + .075 * hash(k * 9.0 + n)) * loud * smoothstep(0.0, .12, x) * smoothstep(1.0, .86, x);
    vec3 v = o - q; float vb = dot(v, d), dd = vb * vb - dot(v, v) + size * size;
    if (dd > 0.0) { float s = -vb - sqrt(dd); if (s < td) { td = s; vec3 m = normalize(o + d * s - q); drop = vec4(studio(reflect(d, m)) * (.8 + .2 * m.y), 1); } }
  }

  // the glass tube, and the mercury that fills it
  float to = -2.356 + 4.712 * uVolume, s0 = (LOW + TUBE - o.y) / d.y, s1 = (LOW - TUBE - o.y) / d.y, tg = s0; float seen = 0.0;
  vec3 cross_ = o + d * ((LOW - o.y) / d.y);
  if (abs(length(cross_.xz) - RING) < TUBE * 2.2) {
    for (int i = 0; i < 26; i++) { float k = arc(o + d * tg, TUBE, 2.47); if (k < .002) { seen = 1.0; break; } tg += k; if (tg > s1 + .2) break; }
    if (seen > 0.0) {
      vec3 n = bend(o + d * tg, TUBE, 2.47); float side = 1.0 - max(0.0, dot(n, -d)), edge = pow(side, 3.0);
      glass = vec4(mix(uRoom, vec3(1), .45) * .16 + studio(reflect(d, n)) * (.10 + .75 * edge) , .16 + .55 * edge);
      glass.rgb += vec3(1) * smoothstep(.90, 1.0, dot(n, normalize(vec3(-.35, 1.0, .25)))) * .85;
      glass.rgb *= 1.0 - .45 * smoothstep(.80, 1.0, side);
      float ti = tg; bool in_ = false;
      for (int i = 0; i < 26; i++) { float k = arc(o + d * ti, FILL, to); if (k < .002) { in_ = true; break; } ti += k; if (ti > s1 + .2) break; }
      if (in_) { vec3 m = bend(o + d * ti, FILL, to); vec3 c = studio(reflect(d, m)) * mix(.5, 1.0, smoothstep(-.4, .6, m.y)); glass = vec4(c * (1.0 - glass.a) + glass.rgb, 1); }
    }
  }

  // put them together, far to near
  vec4 c = back;
  if (glass.a > 0.0 && tg > min(tm, td)) c = glass + c * (1.0 - glass.a);
  c = mix(c, vec4(metal.rgb, 1), metal.a);
  if (td < tm) c = mix(c, drop, drop.a);
  if (glass.a > 0.0 && tg <= min(tm, td)) c = glass + c * (1.0 - glass.a);
  c.a = clamp(c.a, 0.0, 1.0);
  fragColor = vec4(min(c.rgb, vec3(c.a)), c.a);
}
