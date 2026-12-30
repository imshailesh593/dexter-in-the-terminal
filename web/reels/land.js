// land, sky and water drawn by one shader on a full-screen quad
import { THREE } from './kit.js';
export const COMMON = `precision highp float; varying vec2 uv0; uniform float t; uniform vec2 res;
float h1(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y);} 
float n2(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*f*(f*(f*6.-15.)+10.); return mix(mix(h1(i),h1(i+vec2(1,0)),f.x),mix(h1(i+vec2(0,1)),h1(i+vec2(1,1)),f.x),f.y);} 
const mat2 M2=mat2(.8,-.6,.6,.8);
float fb(vec2 p,int o){ float a=.5,s=0.; for(int i=0;i<9;i++){ if(i>=o)break; s+=a*n2(p); p=M2*p*2.03+7.1; a*=.5; } return s; }
// ridges: sharp, like rock
float rg(vec2 p,int o){ float a=.5,s=0.,w=1.; for(int i=0;i<9;i++){ if(i>=o)break; float n=1.-abs(2.*n2(p)-1.); n*=n; s+=a*n*w; w=clamp(n*1.6,0.,1.); p=M2*p*2.05+3.7; a*=.5; } return s; }
vec3 sky(vec3 rd, vec3 sd){ float s=sd.y, day=smoothstep(-.10,.28,s), dk=exp(-pow((s-.03)*5.5,2.)), h=max(rd.y,0.); float m=max(dot(rd,sd),0.); float az=pow(max(dot(normalize(rd.xz+1e-4),normalize(sd.xz+1e-4)),0.),6.);
 vec3 z=mix(vec3(.006,.010,.030),vec3(.045,.15,.44),day), o=mix(vec3(.020,.032,.075),vec3(.34,.53,.78),day); z=mix(z,vec3(.13,.10,.30),dk*.6); o=mix(o,mix(vec3(.34,.13,.27),vec3(1.15,.36,.09),az),dk*.9); vec3 c=mix(o,z,pow(h,.42)); vec3 sc=mix(vec3(1.,.45,.16),vec3(1.,.93,.80),smoothstep(0.,.35,s)); c+=sc*(pow(m,10.)*.22+pow(m,90.)*.35)*smoothstep(-.2,.02,s); return c; }
vec3 tone(vec3 c){ c=max(c,0.); c=pow(c,vec3(1.22))*.80; float g=dot(c,vec3(.3,.6,.1)); c=max(mix(vec3(g),c,1.18),0.); c=(c*(2.51*c+.03))/(c*(2.43*c+.59)+.14); return pow(clamp(c,0.,1.),vec3(1./2.2)); }
`;
export function screen(view, W, H, frag, uniforms, ratio = window.__tick ? 2 : 1) {
  const c = document.createElement('canvas'); view.prepend(c); const R = new THREE.WebGLRenderer({ canvas: c, preserveDrawingBuffer: true }); R.setPixelRatio(ratio); R.setSize(W, H, false); c.style.cssText = `left:0;top:0;width:${W}px;height:${H}px`; R.outputColorSpace = THREE.LinearSRGBColorSpace;
  const u = { t: { value: 0 }, res: { value: new THREE.Vector2(W, H) } }; for (const k in uniforms) u[k] = { value: uniforms[k] }; const S = new THREE.Scene(), cam = new THREE.Camera(); S.add(Object.assign(new THREE.Mesh(new THREE.PlaneGeometry(2, 2), new THREE.ShaderMaterial({ uniforms: u, vertexShader: 'varying vec2 uv0; void main(){ uv0=position.xy; gl_Position=vec4(position.xy,0.,1.); }', fragmentShader: COMMON + frag, depthTest: false })), { frustumCulled: false }));
  return { u, canvas: c, render: () => R.render(S, cam) };
}
