#version 460 core
#include <flutter/runtime_effect.glsl>
precision highp float;
uniform vec2 uSize; uniform float uTime; uniform float uLit; uniform float uLean; uniform float uSeed;
out vec4 fragColor;
float hash(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(hash(i), hash(i+vec2(1.0,0.0)), f.x), mix(hash(i+vec2(0.0,1.0)), hash(i+vec2(1.0,1.0)), f.x), f.y); }
void main(){
  vec2 uv = FlutterFragCoord().xy / uSize;            // wick sits at (0.5, 0.86)
  vec2 p = vec2((uv.x - 0.5) * uSize.x / uSize.y, 0.86 - uv.y) * 1.32;
  float h = clamp(p.y, 0.0, 1.0), t = uTime + uSeed * 17.0;
  p.x -= uLean * h * h * 0.9 + (noise(vec2(t * 1.7, h * 2.2 - t * 2.4)) - 0.5) * 0.20 * h;
  float tall = (0.80 + 0.07 * sin(t * 9.0) + 0.10 * noise(vec2(t * 3.0, 4.0))) * max(uLit, 0.001);
  float y = p.y / tall;
  float w = 0.155 * sqrt(max(y + 0.05, 0.0)) * pow(max(1.0 - y, 0.0), 0.78) * 1.75 * (0.45 + 0.55 * uLit);
  float d = abs(p.x) / max(w, 0.0008);
  float inside = step(-0.05, y) * step(y, 1.0);
  float body = inside * smoothstep(1.0, 0.55, d);
  float core = inside * smoothstep(0.72, 0.0, d + max(y - 0.30, 0.0) * 1.35);
  float blue = smoothstep(0.11, 0.0, length((p - vec2(0.0, 0.012)) * vec2(1.0, 1.25)));
  vec3 c = mix(vec3(1.0, 0.30, 0.03), vec3(1.0, 0.68, 0.16), smoothstep(1.0, 0.15, d + y * 0.45)) * body;
  c = mix(c, vec3(1.0, 0.95, 0.74), core * 0.96);
  c += vec3(0.10, 0.28, 1.0) * blue * 0.55 * uLit;
  float halo = exp(-length((p - vec2(0.0, tall * 0.42)) * vec2(1.0, 0.72)) * 6.2) * uLit;
  c += vec3(1.0, 0.46, 0.12) * halo * 0.55;
  float a = clamp(max(max(c.r, c.g), c.b), 0.0, 1.0);
  fragColor = vec4(min(c, vec3(1.0)) , a) * smoothstep(0.0, 0.08, uLit);
}
