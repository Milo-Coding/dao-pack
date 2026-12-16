// Draws the higher resolution art (ADR 0007): Item and effect PNGs, and character sheets
// with one row per Pose, animated at about 6 frames a second.
import { h } from "./dom.js";
import { versioned } from "./version.js";

let index = null;
let poses = {};
const images = new Map();

export function configureArt(sheetIndex, poseTable) {
  index = sheetIndex;
  poses = poseTable;
}

export function contentURL(file) { return versioned(`content/${file}`); }

/// A loaded image, for the battle canvas. Starts loading on first ask.
export function image(file) {
  let img = images.get(file);
  if (!img) {
    img = new Image();
    img.src = contentURL(file);
    images.set(file, img);
  }
  return img;
}

export function hasSprite(id) { return !!(index && (index.items[id] || index.effects[id])); }
export function hasCharacter(id) { return !!(index && index.characters[id]); }
export function spriteFile(id) { return index && (index.items[id] || index.effects[id]); }

/// An Item or effect sprite filling a w x h box, turned by clockwise quarter turns.
export function sprite(id, { w, h: height, turns = 0, flipped = false, cls = "" } = {}) {
  const file = spriteFile(id);
  if (!file) return h("div.sprite-missing", { style: { width: `${w}px`, height: `${height}px` } });
  const odd = ((turns % 4) + 4) % 2 === 1;
  const iw = odd ? height : w, ih = odd ? w : height;
  const img = h("img.pixel", {
    src: contentURL(file), alt: "", draggable: false,
    style: {
      width: `${iw}px`, height: `${ih}px`, left: `${(w - iw) / 2}px`, top: `${(height - ih) / 2}px`,
      transform: `rotate(${turns * 90}deg)${flipped ? " scaleX(-1)" : ""}`,
    },
  });
  return h(`div.sprite${cls ? "." + cls : ""}`, { style: { width: `${w}px`, height: `${height}px` } }, img);
}

/// The sheet row of a Pose, following the Pose fallbacks when it has none (SPRITES.md).
export function poseRow(entry, pose) {
  let current = pose;
  while (current) {
    const row = entry.poses.indexOf(current);
    if (row >= 0) return row;
    current = poses[current]?.fallback || null;
  }
  return 0;
}

export function poseLoops(pose) { return poses[pose]?.loops ?? true; }

/// The frame to show `elapsed` seconds after the Pose began (GameCore's Pose.frameIndex).
export function frameIndex(pose, elapsed, count) {
  if (count <= 1) return 0;
  const step = Math.max(0, Math.floor(elapsed * 6));
  return poseLoops(pose) ? step % count : Math.min(step, count - 1);
}

const animated = new Set();

/// A character in a Pose, size x size, looping its frames.
export function character(id, { pose = "idle", size = 64, flipped = false, cls = "" } = {}) {
  const entry = index?.characters[id];
  const box = h(`div.character${cls ? "." + cls : ""}`, { style: { width: `${size}px`, height: `${size}px` } });
  if (!entry) { box.append(h("div.character-missing", "🧘")); return box; }
  // The frame has a margin round the drawing, so it is drawn larger to keep the drawing `size`.
  const side = size / (entry.artSize / entry.frameSize);
  const row = poseRow(entry, pose);
  const inner = h("div.character-frame", {
    style: {
      width: `${side}px`, height: `${side}px`, left: `${(size - side) / 2}px`, top: `${(size - side) / 2}px`,
      backgroundImage: `url(${contentURL(entry.file)})`,
      backgroundSize: `${side * entry.frames}px auto`,
      backgroundPositionY: `${-row * side}px`,
      transform: flipped ? "scaleX(-1)" : "",
    },
  });
  inner._sprite = { frames: entry.frames, side, pose, start: performance.now() };
  animated.add(inner);
  box.append(inner);
  return box;
}

function tick(now) {
  for (const el of animated) {
    if (!el.isConnected) { animated.delete(el); continue; }
    const s = el._sprite;
    const f = frameIndex(s.pose, poseLoops(s.pose) ? now / 1000 : (now - s.start) / 1000, s.frames);
    el.style.backgroundPositionX = `${-f * s.side}px`;
  }
  requestAnimationFrame(tick);
}
requestAnimationFrame(tick);

/// A character's sheet entry, for the battle canvas.
export function characterEntry(id) { return index?.characters[id]; }
