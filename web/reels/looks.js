// what each reel looks like around the screen. read by the pages and by reels.mjs
const w = (a, b) => `radial-gradient(70% 45% at 12% 22%,${a},transparent),radial-gradient(75% 50% at 92% 80%,${b},transparent),#08090d`;
export const looks = {
  watch: { web: 'halden.watch', line: 'Scroll, and the watch<br>comes apart', wall: [w('#12473d', '#4a2f12'), w('#5a3c14', '#12473d')] },
  desk: { web: 'riverside.app/desk', line: 'Drag a guest<br>to a new room', wall: [w('#4a2f12', '#10283f'), w('#0f4a44', '#3a2a12')] },
  salary: { top: 'Where your salary goes', wall: [w('#3a1f5c', '#123a55'), w('#0f4a3c', '#3a1f5c')] },
  house: { web: 'northline.studio', line: 'Scroll, and the<br>house builds itself', wall: [w('#143a6b', '#0f2340'), w('#6b3a16', '#2a1f4a')] },
  cinema: { top: 'See it from your seat', wall: [w('#5e1828', '#2a1a4a'), w('#6b3a16', '#4a1c2c')] },
  city: { web: 'counter.app/today', line: 'Every shop you own,<br>on one map', wall: [w('#0f4a5a', '#2a1a5c'), w('#5e1828', '#0f3a5a')] },
  ring: { web: 'aurelle.in', line: 'Turn the ring.<br>Watch the light', wall: [w('#2b2b52', '#4a2f12'), w('#5a3c14', '#2b2b52')] },
  bar: { top: 'A tab bar that flows', wall: [w('#5c2a1a', '#2a1f5c'), w('#12406a', '#5c1a4a')] },
  pin: { top: 'Your PIN only sends money', wall: [w('#12406a', '#2a1f5c'), w('#5e1828', '#4a1c14')] },
  apk: { top: 'This card is an app', wall: [w('#5c1a3a', '#4a2f12'), w('#5e1828', '#1a1f4a')] },
  arrest: { top: 'Look behind the camera', wall: [w('#1c2a5c', '#3a1f1a'), w('#6b3a16', '#1a2a4a')] },
  sun: { top: 'Drag the sun to pick a time', wall: [w('#1f4a7a', '#5c3a14'), w('#6b3016', '#2a1f5c')] },
  sea: { web: 'driftwild.in', line: 'One scroll, from<br>the snow to the sea', wall: [w('#2a4a6b', '#5c3a1c'), w('#0a4a5c', '#0f2a4a')] },
  paint: { top: 'Try the paint first', wall: [w('#0f4a4c', '#4a2a16'), w('#5c2a18', '#3a3a1a')] },
  warm: { top: 'One dial, any mood', wall: [w('#1c3a6b', '#1a2a4a'), w('#6b3a14', '#4a1f14')] },
  streets: { top: 'The street lights up', wall: [w('#14305c', '#3a1f5c'), w('#6b3a14', '#14305c')] },
  order: { top: 'Track it, open it, move it', wall: [w('#4a2f12', '#12405a'), w('#12406a', '#0f4a3c')] },
  type: { web: 'counter.app/orders', line: 'Type it,<br>and it’s done', wall: [w('#2a2460', '#123a4a'), w('#0f4a3c', '#2a2460')] },
  report: { top: 'Your report, in plain words', wall: [w('#4a1c28', '#2a1f4a'), w('#6b1a22', '#3a1430')] },
  roles: { web: 'counter.app/today', line: 'Same screen,<br>two people', wall: [w('#2a3a6b', '#3a2a5c'), w('#0f4a3c', '#2a3a6b')] },
};
