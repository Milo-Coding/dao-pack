// The Ambience over a Scene (GDD 14af): snow, embers, mist. Pieces are drawn in the Scene's own
// pixels, and where they are depends only on the time, as in GameCore's Ambience.pieces(at:).
const still = matchMedia("(prefers-reduced-motion: reduce)");
const wrap = (v, span) => v - Math.floor(v / span) * span;

/// A canvas the size of the Scene that `draw(now)` keeps up to date, for one Ambience.
export function makeAmbience(a) {
  const canvas = document.createElement("canvas");
  canvas.width = a.sceneWidth;
  canvas.height = a.sceneHeight;
  const ctx = canvas.getContext("2d");
  let last = -1;
  return { canvas, draw(now) {
    const frame = still.matches ? -2 : Math.floor(now / 1000 * a.framesPerSecond);
    if (frame === last) return;
    last = frame;
    ctx.clearRect(0, 0, canvas.width, canvas.height);
    // The player asked for less motion: the picture alone.
    if (still.matches) return;
    const time = frame / a.framesPerSecond;
    for (let i = 0; i < a.count; i++) {
      const pick = (k) => wrap(Math.sin(i * 12.9898 + k * 78.233) * 43758.5453, 1);
      const speed = 0.7 + 0.6 * pick(3);
      const swing = a.sway * Math.sin(time * 0.9 * speed + pick(2) * 2 * Math.PI);
      const across = a.sceneWidth + a.width, down = a.bottom - a.top + a.height;
      const x = Math.floor(wrap(pick(0) * across + a.drift * speed * time + swing, across)) - a.width;
      const y = Math.floor(wrap(pick(1) * down + a.fall * speed * time, down)) - a.height + a.top;
      ctx.globalAlpha = a.opacity * (1 - a.twinkle * (0.5 + 0.5 * Math.sin(time * 1.7 * speed + pick(4) * 2 * Math.PI)));
      ctx.fillStyle = `#${a.colors[i % a.colors.length]}`;
      a.rows.forEach(([shift, inset], row) => ctx.fillRect(x + shift + inset, y + row, a.width - 2 * inset, 1));
    }
  } };
}
