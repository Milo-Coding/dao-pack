// The Scene behind every screen (GDD 14af): where the Cultivator is, as GameCore picks it. It is
// drawn in full where the place matters and dimmed behind screens full of text.
import { h } from "./dom.js";
import { image, contentURL } from "./art.js";
import { makeAmbience } from "./ambience.js";
import { app } from "./main.js";

const layer = h("div#scene");
const dim = h("div#scene-dim");
document.body.prepend(layer, dim);

let shown = null;
/// What drifts over the Scene, only while it shows in full: behind text it would distract.
let ambience = null;
let full = false;
let ticking = false;

function tick(now) {
  ticking = full && !!ambience;
  if (!ticking) return;
  ambience.draw(now);
  requestAnimationFrame(tick);
}

/// Screens that show the Scene at full strength. A battle shows it in its arena instead.
function isFull(state) {
  const run = state.run;
  if (state.screen === "home") return true;
  return state.screen === "run" && !!run && !run.battle && (run.phase === "encounter" || !!run.regionMap);
}

export function showScene(state) {
  full = isFull(state);
  document.body.classList.toggle("scene-full", full);
  if (!ticking) requestAnimationFrame(tick);
  if (state.scene === shown) return;
  shown = state.scene;
  const file = shown;
  if (!file) { layer.replaceChildren(); ambience = null; return; }
  // The menus' gate stands in the middle of its picture; elsewhere the path is a little right.
  const backgroundPosition = state.screen === "run" ? "" : "center";
  // The new Scene fades in over the old one once its image is ready.
  image(file).decode().catch(() => {}).then(() => {
    if (shown !== file) return;
    const picture = h("div.scene-image", { style: { backgroundImage: `url(${contentURL(file)})`, backgroundPosition } });
    const look = app.catalog.ambiences[file];
    ambience = look ? makeAmbience(look) : null;
    if (ambience) {
      ambience.canvas.className = "ambience";
      ambience.canvas.style.objectPosition = backgroundPosition;
      picture.append(ambience.canvas);
      if (!ticking) requestAnimationFrame(tick);
    }
    layer.append(picture);
    // What it covers goes once the fade has really been drawn, however slow the page is.
    Promise.all(picture.getAnimations().map((a) => a.finished)).catch(() => {}).then(() => {
      while (picture.isConnected && layer.firstChild !== picture) layer.firstChild.remove();
    });
  });
}
