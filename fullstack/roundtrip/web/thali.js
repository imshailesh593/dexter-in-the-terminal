// A steel thali, drawn from above with nothing but circles and patience.
export function drawThali(canvas) {
  const c = canvas.getContext('2d'); let seed = 9;
  const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647, T = Math.PI * 2;
  c.scale(canvas.width / 400, canvas.height / 400);
  const disc = (x, y, r, fill) => { c.beginPath(); c.arc(x, y, r, 0, T); c.fillStyle = fill; c.fill(); };
  const round = (x, y, r, stops) => { const g = c.createRadialGradient(x - r * .3, y - r * .35, r * .05, x, y, r); stops.forEach((s, i) => g.addColorStop(i / (stops.length - 1), s)); return g; };
  const steel = (x, y, turn) => { const g = c.createConicGradient(turn, x, y); ['#f7f4ee', '#9d9a97', '#e9e5de', '#7f7c7b', '#fffdf8', '#a8a5a1', '#dedad3', '#8a8786', '#f7f4ee'].forEach((s, i, a) => g.addColorStop(i / (a.length - 1), s)); return g; };
  const shadow = (blur, y, color) => { c.shadowBlur = blur * canvas.width / 400; c.shadowOffsetY = y * canvas.width / 400; c.shadowColor = color; };
  const none = () => shadow(0, 0, 'transparent');

  shadow(26, 18, '#6b3a0099'); disc(200, 196, 186, steel(200, 196, .6)); none();
  disc(200, 196, 179, steel(200, 196, 2.4)); disc(200, 196, 172, '#6d6a69'); disc(200, 197, 170, steel(200, 196, 1.1));
  c.globalAlpha = .10; for (let r = 8; r < 168; r += 2.2) { c.beginPath(); c.arc(200, 196, r, 0, T); c.lineWidth = .7; c.strokeStyle = r % 4 < 2 ? '#000' : '#fff'; c.stroke(); } c.globalAlpha = 1;

  function bowl(x, y, r, stops, bits) {
    shadow(10, 6, '#0007'); disc(x, y, r, steel(x, y, 1.9)); none(); disc(x, y, r - 4, '#5d5a58'); disc(x, y + 1, r - 6, round(x, y, r - 6, stops));
    c.save(); c.beginPath(); c.arc(x, y, r - 7, 0, T); c.clip(); bits(x, y, r); c.restore();
    c.beginPath(); c.arc(x, y, r - 12, 3.6, 4.7); c.lineWidth = 3; c.lineCap = 'round'; c.strokeStyle = '#ffffff70'; c.stroke();
  }
  const scatter = (n, x, y, r, draw) => { for (let i = 0; i < n; i++) { const a = rnd() * T, d = Math.sqrt(rnd()) * r; c.save(); c.translate(x + Math.cos(a) * d, y + Math.sin(a) * d); c.rotate(rnd() * T); draw(i); c.restore(); } };
  const oval = (w, h, fill) => { c.beginPath(); c.ellipse(0, 0, w, h, 0, 0, T); c.fillStyle = fill; c.fill(); };
  const leaf = () => { oval(5 + rnd() * 4, 2.4, rnd() > .5 ? '#3f7d24' : '#5fa036'); };

  bowl(112, 116, 57, ['#ffd45c', '#f0a51d', '#c87505'], (x, y, r) => { scatter(90, x, y, r - 8, () => oval(3.2, 2.2, rnd() > .5 ? '#ffd97a99' : '#b8690066')); scatter(9, x, y, 34, leaf); scatter(4, x, y, 30, () => oval(10, 2.4, '#a3190f')); });
  bowl(226, 82, 52, ['#e2622a', '#a92c0e', '#6d1505'], (x, y, r) => { scatter(9, x, y, r - 18, () => { shadow(4, 2, '#3008'); c.beginPath(); c.roundRect(-9, -8, 18, 16, 3); c.fillStyle = round(0, 0, 14, ['#fffaf0', '#f4dfb8', '#d3a46a']); c.fill(); none(); }); scatter(10, x, y, 34, leaf); });
  bowl(319, 146, 46, ['#ffffff', '#f7f1e3', '#ddd2bd'], (x, y) => { scatter(26, x, y, 28, () => oval(1.7, 1.2, '#a5442a')); scatter(5, x, y, 24, leaf); });

  // rice: a heap of grains, darker underneath
  shadow(14, 8, '#0006'); disc(262, 262, 62, '#e6d8b8'); none();
  for (let k = 0; k < 5; k++) scatter(230, 262, 262 - k * 2, 66 - k * 10, () => { oval(6.4, 1.9, '#c9b88f'); c.translate(0, -.7); oval(6, 1.6, ['#fffdf5', '#f6eeda', '#fff8e4'][Math.floor(rnd() * 3)]); });
  scatter(12, 262, 256, 40, leaf);

  // two rotis, folded
  for (const [x, y, turn] of [[106, 246, -.5], [124, 270, -.16]]) {
    c.save(); c.translate(x, y); c.rotate(turn); shadow(11, 6, '#0006'); c.beginPath(); c.moveTo(-68, -20); c.arc(0, -20, 68, Math.PI, 0, true); c.closePath(); c.fillStyle = round(0, 10, 74, ['#f6d79c', '#e8bd77', '#c98f47']); c.fill(); none(); c.clip();
    scatter(38, 0, 12, 60, () => { c.globalAlpha = .25 + rnd() * .5; oval(2 + rnd() * 7, 1.5 + rnd() * 4, rnd() > .4 ? '#8a4a17' : '#5e2d0c'); }); c.globalAlpha = 1; c.restore();
  }
  // lemon and a chilli
  c.save(); c.translate(196, 160); c.rotate(.4); shadow(6, 4, '#0006'); disc(0, 0, 19, '#e8c51c'); none(); disc(0, 0, 16.5, '#fff7bd'); for (let i = 0; i < 8; i++) { c.rotate(T / 8); c.beginPath(); c.moveTo(0, -2); c.lineTo(-4.8, -14); c.quadraticCurveTo(0, -17, 4.8, -14); c.fillStyle = '#f3d83c'; c.fill(); } c.restore();
}
