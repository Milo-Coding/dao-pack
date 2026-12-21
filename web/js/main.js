// Boots the web app: loads the GameCore module and the content, then draws whatever state the
// bridge returns (ADR 0014). Rules live in GameCore; this file moves state and saves files.
import { Bridge } from "./bridge.js";
import { configureArt } from "./art.js";
import { Audio } from "./audio.js";
import { h } from "./dom.js";
import { render, renderToast } from "./screens.js";
import { resizeBattle } from "./battle.js";
import { applyViewport } from "./viewport.js";
import { versioned } from "./version.js";

const SAVE_PREFIX = "daopack/";
const SAVE_FILES = ["run.json", "meta.json", "settings.json", "battle.json"];

export const app = {
  bridge: null,
  catalog: null,
  state: null,
  audio: null,
  /// What only the page knows: open sheets, selection, drag, the battle's playback.
  ui: {},
};

/// Today as a day number counted in the player's own time zone. The only clock read, and it
/// stays outside GameCore, as in the iOS app.
export function today() {
  const now = new Date();
  const local = Date.UTC(now.getFullYear(), now.getMonth(), now.getDate());
  return Math.floor(local / 86400000) + 719163;
}

/// A random seed as a decimal string. Picking a seed is the only system randomness.
export function randomSeed() {
  const words = crypto.getRandomValues(new Uint32Array(2));
  const value = (BigInt(words[0] & 0x1fffff) << 32n) | BigInt(words[1]);
  return String((value % 999999999n) + 1n);
}

function applyReply(reply) {
  for (const [file, text] of Object.entries(reply.writes || {})) {
    try {
      if (text == null) localStorage.removeItem(SAVE_PREFIX + file);
      else localStorage.setItem(SAVE_PREFIX + file, text);
    } catch (error) {
      console.error("Could not save", file, error);
    }
  }
  const settings = reply.state.settings;
  for (const name of reply.effects || []) app.audio?.play(name);
  if (reply.haptic && settings.haptics && navigator.vibrate) {
    navigator.vibrate({ light: 8, medium: 15, heavy: 25, success: [10, 40, 10], warning: [20, 40, 20] }[reply.haptic] || 8);
  }
  app.state = reply.state;
  applyTheme(reply.state.theme);
  app.audio?.setTrack(reply.state.music);
  if (reply.toast) renderToast(reply.toast);
}

/// Sends an action to GameCore and redraws.
export function send(cmd, args = {}) {
  let reply;
  try {
    reply = app.bridge.call({ cmd, today: today(), ...args });
  } catch (error) {
    console.error(error);
    renderToast("Something went wrong: " + error.message);
    return null;
  }
  applyReply(reply);
  render();
  return reply.result;
}

/// Asks GameCore something without changing anything on screen.
export function query(cmd, args = {}) {
  const reply = app.bridge.call({ cmd, ...args });
  return reply.result;
}

export function setUI(changes) {
  Object.assign(app.ui, changes);
  render();
}

function applyTheme(theme) {
  const root = document.documentElement.style;
  root.setProperty("--bg", theme ? `#${theme.background}` : "rgb(23,20,33)");
  root.setProperty("--panel", theme ? `#${theme.panel}` : "rgb(41,36,56)");
  root.setProperty("--open-cell", theme ? `#${theme.cell}` : "rgba(255,255,255,0.12)");
  root.setProperty("--accent", theme ? `#${theme.accent}` : "orange");
}

async function boot() {
  const status = document.getElementById("boot-status");
  try {
    status.textContent = "Loading the game engine…";
    const wasm = fetch(versioned("DaoPackWeb.wasm"));
    const list = await (await fetch(versioned("content/files.json"))).json();
    const texts = await Promise.all(list.map((name) => fetch(versioned(`content/${name}`)).then((r) => r.text())));
    const files = Object.fromEntries(list.map((name, i) => [name, texts[i]]));
    app.bridge = await Bridge.load(wasm);
    const saves = {};
    for (const file of SAVE_FILES) {
      const text = localStorage.getItem(SAVE_PREFIX + file);
      if (text != null) saves[file] = text;
    }
    const reply = app.bridge.call({ cmd: "init", files, saves, today: today() });
    app.catalog = reply.catalog;
    configureArt(JSON.parse(files["sheets.json"]), app.catalog.poses);
    app.audio = new Audio(app.bridge);
    document.getElementById("boot").remove();
    applyReply(reply);
    render();
  } catch (error) {
    console.error(error);
    status.textContent = "";
    status.append(h("div", "The game could not start."), h("div.caption", String(error.message || error)));
  }
}

// A resized window or a turned phone is drawn again at its new size. A battle keeps playing
// and only sizes its Backpack again.
let resizeTimer = null;
addEventListener("resize", () => {
  applyViewport();
  clearTimeout(resizeTimer);
  resizeTimer = setTimeout(() => {
    if (!app.state) return;
    if (app.state.run?.battle) resizeBattle();
    else render({ resized: true });
  }, 150);
});

applyViewport();
boot();
