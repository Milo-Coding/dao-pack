// Plays back a finished BattleReport at 1x, 2x or 4x, then shows the debrief (BattleView in
// the iOS app, GDD section 4, 14i, 14p). The report comes from GameCore; this only draws it.
import { h, icon, elementColor, cap } from "./dom.js";
import { app, send } from "./main.js";
import { character, characterEntry, poseRow, frameIndex, poseLoops, image, spriteFile, contentURL } from "./art.js";
import { makeAmbience } from "./ambience.js";
import { backpackView } from "./backpack.js";
import { button, itemIcon } from "./screens.js";
import { columnWidth, isWide } from "./viewport.js";

let playback = null;

export function stopBattle() {
  if (playback) {
    cancelAnimationFrame(playback.frame);
    removeEventListener("visibilitychange", playback.onHide);
    removeEventListener("pagehide", playback.onHide);
    playback = null;
  }
}

const NUMBER_LIFE = 8, EFFECT_LIFE = 3, MOTION_LIFE = 7;
const OFFENSIVE = new Set(["damage", "damageAll", "burn", "poison", "stun", "chill", "weaken"]);
const STATUSES = ["burn", "poison", "stun", "chill", "weaken"];

export function battleScreen(run) {
  const b = run.battle;
  const id = `${run.seed}/${run.round}/${b.ticks}/${b.events.length}/${b.startTick}/${b.endHealth}`;
  if (playback && playback.id === id) return playback.root;
  stopBattle();
  playback = makePlayback(run, b, id);
  return playback.root;
}

function makePlayback(run, b, id) {
  const p = {
    id, run, b, tick: b.startTick, speed: 1, paused: b.startTick > 0, finished: false, debrief: false, revealing: false,
    last: performance.now(), poses: new Map(), frame: 0,
  };
  // Each item instance's definition, from the report's own map (consumed Items included).
  p.defs = Object.fromEntries(Object.entries(b.itemIDs).map(([k, v]) => [Number(k), app.catalog.items[v]]));
  p.rates = Object.fromEntries(Object.entries(b.cooldownRates).map(([k, v]) => [Number(k), v]));

  p.root = h("div.screen.battle");
  p.canvas = h("canvas.arena");
  // The place this battle was fought: kept from its start, since a win moves the Run on.
  if (app.state.scene) p.canvas.style.backgroundImage = `linear-gradient(var(--scene-tint), var(--scene-tint)), url(${contentURL(app.state.scene)})`;
  const look = app.catalog.ambiences[app.state.scene];
  p.ambience = look ? makeAmbience(look) : null;
  p.timeLabel = h("span.caption.mono");
  p.pressureLabel = h("span.caption.bold", { style: { color: "violet" } });
  p.logLine = h("div.caption.secondary.log-line");
  p.packBox = h("div.center-box.battle-pack");
  drawPack(p);
  const speeds = h("div.segmented", [1, 2, 4].map((s) => h("button", { class: s === 1 ? "on" : "", onclick: (e) => {
    p.speed = s;
    for (const btn of speeds.children) btn.classList.toggle("on", btn === e.target);
  } }, `${s}x`)));
  p.controls = h("div.row", speeds, h("div.narrow-button", button("Skip", () => { p.tick = b.ticks; p.debrief = true; finish(p); }, { color: "var(--panel)" })));
  p.arenaBox = h("div.arena-box", h("div.row", p.timeLabel, h("div.spacer"), p.pressureLabel), p.canvas, p.logLine);
  p.root.append(p.arenaBox, h("div.battle-side", p.packBox, p.controls));
  p.onHide = (event) => {
    if (document.visibilityState === "hidden" || event.type === "pagehide") {
      if (!p.finished && !p.paused) { p.paused = true; drawPause(p); }
      if (!p.finished) send("pauseBattle", { tick: p.tick });
    }
  };
  addEventListener("visibilitychange", p.onHide);
  addEventListener("pagehide", p.onHide);
  if (p.paused) drawPause(p);
  const loop = (now) => {
    if (playback !== p) return;
    step(p, now);
    p.frame = requestAnimationFrame(loop);
  };
  p.frame = requestAnimationFrame(loop);
  return p;
}

/// The Backpack strip at the size the window allows: under the arena, or beside it when wide.
function drawPack(p) {
  const pack = p.b.backpack;
  const size = isWide()
    ? Math.min(Math.min(460, innerWidth * 0.36) / pack.columns, (innerHeight - 110) / pack.rows)
    : Math.min((columnWidth() - 32) / pack.columns, Math.max(150, innerHeight * 0.28) / pack.rows);
  p.grid = backpackView(pack, size, { cooldown: Object.fromEntries(pack.items.map((i) => [i.id, 0])), glowing: new Set(p.b.activeAuras) });
  p.fx = new Map();
  for (const [itemID, tile] of p.grid._items) {
    const fx = h("img.pixel.item-fx", { alt: "" });
    fx.style.display = "none";
    tile.append(fx);
    p.fx.set(itemID, fx);
  }
  p.packBox.replaceChildren(p.grid);
}

/// The window changed size: the fight plays on with its Backpack drawn to fit.
export function resizeBattle() {
  const p = playback;
  if (!p) return;
  if (p.debrief) { showDebrief(p); return; }
  drawPack(p);
  // Behind the "turn your phone" message the fight waits, as it does in a hidden tab.
  if (getComputedStyle(document.getElementById("turn-phone")).display !== "none" && !p.finished && !p.paused) {
    p.paused = true;
    drawPause(p);
    send("pauseBattle", { tick: p.tick });
  }
}

function drawPause(p) {
  p.pauseView?.remove();
  p.pauseView = h("div.pause-dim", h("div.modal.stack.center",
    h("h1", "Paused"),
    h("p.secondary", `The fight stopped at ${(p.tick * app.catalog.tickSeconds).toFixed(1)}s.`),
    h("div.narrow-button", button("Resume", () => { p.paused = false; p.pauseView.remove(); p.pauseView = null; p.last = performance.now(); }))));
  p.root.append(p.pauseView);
}

// MARK: Playback

function step(p, now) {
  const b = p.b;
  const dt = Math.min(0.1, (now - p.last) / 1000);
  p.last = now;
  if (!p.finished && !p.paused) {
    const before = snapshot(p)?.ch ?? b.startHealth;
    const from = p.tick;
    p.tick = Math.min(b.ticks, p.tick + (p.speed * dt) / app.catalog.tickSeconds);
    const after = snapshot(p)?.ch ?? before;
    if (before - after >= 12 && app.state.settings.haptics && navigator.vibrate) navigator.vibrate(25);
    playSounds(p, from, p.tick);
    if (p.tick >= b.ticks) finish(p);
  }
  if (!p.debrief) draw(p, now);
}

function finish(p) {
  if (p.finished) {
    if (p.debrief) showDebrief(p);
    return;
  }
  p.finished = true;
  app.audio?.play(p.b.outcome === "victory" ? "victory" : "defeat");
  send("battleEnded");
  if (p.debrief) showDebrief(p);
  else setTimeout(() => { if (playback === p) { p.debrief = true; showDebrief(p); } }, 1200);
}

function playSounds(p, from, to) {
  if (to - from >= 30) return;
  for (const e of p.b.events) {
    if (e.tick <= from || e.tick > to) continue;
    if (e.kind.t === "item") app.audio?.play("hit", 0.07);
    else if ((e.kind.t === "enemy" && e.kind.ability === "attack") || e.kind.t === "pressure" || e.kind.t === "reflect") app.audio?.play("hurt", 0.1);
  }
}

function currentIndex(p) {
  const events = p.b.events;
  let index = 0;
  for (let i = 0; i < events.length; i++) if (events[i].tick <= p.tick) index = i;
  return index;
}

function snapshot(p) { return p.b.events.length ? p.b.events[currentIndex(p)] : null; }

function within(p, life) {
  const out = [];
  p.b.events.forEach((e, i) => { if (e.tick <= p.tick && e.tick > p.tick - life) out.push([i, e]); });
  return out;
}

// MARK: Drawing

function layout(w, hgt, enemies) {
  const info = 46;
  const cultivatorSize = Math.min(hgt * 0.5, w * 0.36);
  const n = Math.max(1, enemies);
  const enemySize = enemies <= 1 ? cultivatorSize : Math.min(hgt / n - info - 6, w * 0.24);
  return {
    cultivatorSize, enemySize, itemSize: Math.max(30, cultivatorSize * 0.42),
    cultivator: [w * 0.25, hgt * 0.5],
    enemy: (i) => [w * 0.74, (hgt * (i + 0.5)) / n],
    cultivatorSprite: [w * 0.25, hgt * 0.5 - info / 2],
    enemySprite: (i) => [w * 0.74, (hgt * (i + 0.5)) / n - info / 2],
  };
}

function draw(p, now) {
  const b = p.b;
  const s = snapshot(p);
  const seconds = p.tick * app.catalog.tickSeconds;
  p.timeLabel.textContent = `${seconds.toFixed(1)}s`;
  p.pressureLabel.textContent = p.tick > b.pressureTick ? "Tribulation Pressure!" : "";
  p.logLine.textContent = logLine(p, s);

  // The Backpack strip: cooldown fills, effect sprites and stunned stars.
  const fill = cooldownFill(p, s);
  const effects = itemEffects(p, s);
  for (const [itemID, tile] of p.grid._items) {
    if (tile._bar) tile._bar.style.width = `${Math.max(0, Math.min(1, fill[itemID] ?? 0)) * 100}%`;
    const fx = p.fx.get(itemID);
    const effect = effects[itemID];
    if (effect && spriteFile(effect)) {
      const src = contentURL(spriteFile(effect));
      if (fx.dataset.src !== src) { fx.src = src; fx.dataset.src = src; }
      fx.style.display = "";
      tile.style.transform = "scale(1.05)";
    } else {
      fx.style.display = "none";
      tile.style.transform = "";
    }
  }

  // The arena.
  const canvas = p.canvas;
  const rect = canvas.getBoundingClientRect();
  const dpr = devicePixelRatio || 1;
  if (canvas.width !== Math.round(rect.width * dpr) || canvas.height !== Math.round(rect.height * dpr)) {
    canvas.width = Math.round(rect.width * dpr);
    canvas.height = Math.round(rect.height * dpr);
  }
  const ctx = canvas.getContext("2d");
  // A big arena is drawn larger as a whole, names and numbers included, not only its sprites.
  const zoom = Math.max(1, Math.min(2, rect.width / 480, rect.height / 400));
  const width = rect.width / zoom, height = rect.height / zoom;
  ctx.setTransform(dpr * zoom, 0, 0, dpr * zoom, 0, 0);
  ctx.imageSmoothingEnabled = false;
  ctx.clearRect(0, 0, width, height);
  drawAmbience(ctx, p, width, height, now);
  const L = layout(width, height, b.enemies.length);
  const recent = p.b.events.filter((e) => e.tick <= p.tick && e.tick > p.tick - 2);
  const fired = recent.filter((e) => e.kind.t === "item").map((e) => p.defs[e.kind.id]).filter(Boolean);
  const struck = fired.some((d) => d.offensive);
  const action = struck ? "attack" : fired.length ? "cast" : null;
  const cultivatorHit = recent.some((e) => (e.kind.t === "enemy" && e.kind.ability === "attack") || e.kind.t === "pressure" || e.kind.t === "reflect");
  const enemiesBeaten = s ? s.eh.every((hp) => hp <= 0) : false;

  // Cultivator.
  const hp = s?.ch ?? b.startHealth;
  const afflictions = STATUSES.filter((k) => (s?.cst?.[k] ?? 0) > 0);
  const pose = showingPose(hp <= 0, enemiesBeaten, cultivatorHit, action, afflictions.length > 0);
  drawCharacter(ctx, p, "cultivator", b.cultivatorSprite, pose, L.cultivator, L.cultivatorSize, false, now, pose === "attack" ? 6 : 0);
  if (pose === "afflicted") drawSprite(ctx, `status_${afflictions[0]}`, L.cultivatorSprite, L.cultivatorSize * 0.8);
  const fx = actionEffect(p, null);
  if (fx) drawSprite(ctx, fx, L.cultivatorSprite, 48, 0.9);
  drawInfo(ctx, L.cultivator, L.cultivatorSize, Math.max(120, L.cultivatorSize * 1.25), b.cultivatorName, hp, b.maxHealth, s?.cs ?? 0, "#e33",
    [...STATUSES.map((k) => [k, s?.cst?.[k] ?? 0]).filter(([, n]) => n > 0), ...(s?.cs > 0 ? [["shield", s.cs]] : [])], false, 14);
  drawNumbers(ctx, p, null, [L.cultivatorSprite[0], L.cultivatorSprite[1] - L.cultivatorSize / 2]);

  // Enemies.
  const front = b.enemies.findIndex((_, i) => (s?.eh[i] ?? 1) > 0);
  b.enemies.forEach((info, i) => {
    const ehp = s?.eh[i] ?? info.maxHealth;
    const alive = ehp > 0;
    const hit = front === i && struck;
    let act = null;
    for (let k = recent.length - 1; k >= 0; k--) {
      const e = recent[k];
      if (e.kind.t === "enemy" && e.kind.i === i) { act = e.kind.ability === "attack" ? "attack" : "cast"; break; }
    }
    const statuses = STATUSES.map((k) => [k, s?.est?.[i]?.[k] ?? 0]).filter(([, n]) => n > 0);
    const epose = showingPose(!alive, hp <= 0 && alive, hit, act, statuses.length > 0);
    const spriteID = characterEntry(info.sprite) ? info.sprite : info.baseSprite;
    const pos = L.enemy(i);
    ctx.globalAlpha = alive ? 1 : 0.6;
    drawCharacter(ctx, p, `enemy${i}`, spriteID, epose, pos, L.enemySize, true, now, epose === "hit" ? 4 : epose === "attack" ? -6 : 0);
    if (epose === "afflicted") drawSprite(ctx, `status_${statuses[0][0]}`, L.enemySprite(i), L.enemySize * 0.8);
    ctx.globalAlpha = 1;
    const efx = actionEffect(p, i);
    if (efx) drawSprite(ctx, efx, L.enemySprite(i), L.enemySize * 0.6, 0.9);
    const badges = alive ? statuses.map(([k, n]) => [k, k === "stun" ? Math.ceil(n / 10) : n]) : [];
    if (alive && info.armor > 0) badges.push(["armor", info.armor]);
    drawInfo(ctx, pos, L.enemySize, Math.max(110, L.enemySize * 1.3), info.name, ehp, info.maxHealth, s?.es[i] ?? 0, "orange", badges, !alive, 10);
    drawNumbers(ctx, p, i, [L.enemySprite(i)[0], L.enemySprite(i)[1] - L.enemySize / 2]);
  });

  // Motions: one for each Item that fired in the last few ticks, the newest four.
  const shots = [];
  p.b.events.forEach((e, index) => {
    if (e.kind.t !== "item" || e.tick > p.tick || e.tick <= p.tick - MOTION_LIFE) return;
    const def = p.defs[e.kind.id];
    if (!def) return;
    let target;
    if (def.offensive) {
      const before = index > 0 ? p.b.events[index - 1] : e;
      const f = b.enemies.findIndex((_, k) => (before.eh[k] ?? 1) > 0);
      target = L.enemySprite(Math.max(0, f));
    } else target = L.cultivatorSprite;
    shots.push({ def, progress: Math.min(1, (p.tick - e.tick) / MOTION_LIFE), origin: L.cultivatorSprite, target });
  });
  for (const shot of shots.slice(-4)) drawMotion(ctx, shot, L.itemSize);
}

/// The Scene's Ambience, behind everyone, cropped just as the arena's background is.
function drawAmbience(ctx, p, width, height, now) {
  if (!p.ambience) return;
  p.ambience.draw(now);
  const { canvas } = p.ambience;
  const scale = Math.max(width / canvas.width, height / canvas.height);
  const w = canvas.width * scale, hgt = canvas.height * scale;
  ctx.drawImage(canvas, (width - w) * 0.53, (height - hgt) * 0.5, w, hgt);
}

function showingPose(slain, victory, hit, acting, afflicted) {
  if (slain) return "slain";
  if (victory) return "victory";
  if (hit) return "hit";
  if (acting) return acting;
  if (afflicted) return "afflicted";
  return "idle";
}

function drawCharacter(ctx, p, key, spriteID, pose, center, size, flipped, now, dx) {
  const entry = characterEntry(spriteID);
  if (!entry) return;
  // When this Pose began showing, so a Pose that plays once (slain) starts from its first frame.
  let started = p.poses.get(key);
  if (!started || started.pose !== pose) { started = { pose, at: now }; p.poses.set(key, started); }
  const img = image(entry.file);
  if (!img.complete || !img.naturalWidth) return;
  const row = poseRow(entry, pose);
  const elapsed = poseLoops(pose) ? now / 1000 : (now - started.at) / 1000;
  const frame = frameIndex(pose, elapsed, entry.frames);
  const side = size / (entry.artSize / entry.frameSize);
  const x = center[0] + dx, y = center[1] - 46 / 2;
  ctx.save();
  ctx.translate(x, y);
  if (flipped) ctx.scale(-1, 1);
  ctx.drawImage(img, frame * entry.frameSize, row * entry.frameSize, entry.frameSize, entry.frameSize, -side / 2, -side / 2, side, side);
  ctx.restore();
}

function drawSprite(ctx, id, center, size, alpha = 1, { rotation = 0, scaleX = 1, scaleY = 1, anchorBottom = false, tint = null } = {}) {
  const file = spriteFile(id);
  if (!file) return;
  const img = tint ? tinted(file, tint) : image(file);
  if (!img || (img instanceof HTMLImageElement && (!img.complete || !img.naturalWidth))) return;
  const iw = img.naturalWidth || img.width, ih = img.naturalHeight || img.height;
  const k = size / Math.max(iw, ih);
  const w = iw * k, hgt = ih * k;
  ctx.save();
  ctx.globalAlpha *= alpha;
  ctx.translate(center[0], center[1] + (anchorBottom ? hgt / 2 : 0));
  ctx.rotate((rotation * Math.PI) / 180);
  ctx.scale(scaleX, scaleY);
  ctx.drawImage(img, -w / 2, anchorBottom ? -hgt : -hgt / 2, w, hgt);
  ctx.restore();
}

const tintCache = new Map();
/// The sprite multiplied by an Element's color, as SwiftUI's colorMultiply.
function tinted(file, color) {
  const key = file + color;
  if (tintCache.has(key)) return tintCache.get(key);
  const img = image(file);
  if (!img.complete || !img.naturalWidth) return null;
  const c = document.createElement("canvas");
  c.width = img.naturalWidth;
  c.height = img.naturalHeight;
  const x = c.getContext("2d");
  x.drawImage(img, 0, 0);
  x.globalCompositeOperation = "multiply";
  x.fillStyle = color;
  x.fillRect(0, 0, c.width, c.height);
  x.globalCompositeOperation = "destination-in";
  x.drawImage(img, 0, 0);
  tintCache.set(key, c);
  return c;
}

/// Text over the Scene, with a dark edge so it reads on snow as well as at night.
function edgedText(ctx, text, x, y) {
  ctx.lineWidth = 3;
  ctx.lineJoin = "round";
  ctx.strokeStyle = "rgba(12,10,24,0.8)";
  ctx.strokeText(text, x, y);
  ctx.fillText(text, x, y);
}

function drawInfo(ctx, center, spriteSize, width, name, hp, max, shield, color, badges, struck, barHeight) {
  const top = center[1] - 46 / 2 + spriteSize / 2 + 4;
  const left = center[0] - width / 2;
  ctx.font = "bold 12px system-ui, sans-serif";
  ctx.fillStyle = "white";
  ctx.textBaseline = "top";
  ctx.textAlign = "left";
  let label = name;
  while (ctx.measureText(label).width > width - 4 - badges.length * 30 && label.length > 3) label = label.slice(0, -2);
  if (label !== name) label += "…";
  edgedText(ctx, label, left, top);
  if (struck) ctx.fillRect(left, top + 7, ctx.measureText(label).width, 1.5);
  let bx = left + width;
  ctx.font = "bold 11px system-ui, sans-serif";
  for (const [kind, count] of badges.slice().reverse()) {
    const text = String(count);
    const tw = ctx.measureText(text).width;
    bx -= tw;
    edgedText(ctx, text, bx, top + 1);
    bx -= 15;
    drawSprite(ctx, `badge_${kind}`, [bx + 6.5, top + 7], 13);
    bx -= 4;
  }
  const by = top + 17;
  roundRect(ctx, left, by, width, barHeight, barHeight / 2, "rgba(12,10,24,0.6)");
  const f = Math.max(0, Math.min(1, hp / Math.max(1, max)));
  if (f > 0) roundRect(ctx, left, by, width * f, barHeight, barHeight / 2, color);
  if (shield > 0) roundRect(ctx, left, by, width * Math.min(1, shield / Math.max(1, max)), barHeight, barHeight / 2, "rgba(0,255,255,0.55)");
  ctx.font = "11px ui-monospace, monospace";
  ctx.fillStyle = "white";
  edgedText(ctx, barHeight > 12 ? `${hp}/${max}` : String(hp), left + (barHeight > 12 ? width / 2 - 20 : 0), by + barHeight + 2);
}

function roundRect(ctx, x, y, w, hgt, r, fill) {
  ctx.beginPath();
  ctx.roundRect(x, y, Math.max(0, w), hgt, Math.min(r, w / 2));
  ctx.fillStyle = fill;
  ctx.fill();
}

const NUMBER_COLORS = { damage: "white", burn: "orange", heal: "#3c3", shield: "cyan", reflect: "violet", pressure: "red", poison: "rgb(153,230,77)" };

function drawNumbers(ctx, p, enemy, top) {
  const numbers = [];
  for (const [i, e] of within(p, NUMBER_LIFE)) {
    (e.amounts || []).forEach((a, j) => {
      if ((a.e ?? null) === enemy) numbers.push({ a, age: (p.tick - e.tick) / NUMBER_LIFE, big: a.k === "damage" && a.a >= p.b.bigHit, id: `${i}-${j}` });
    });
  }
  const shown = numbers.slice(-4);
  shown.forEach((n, index) => {
    const size = n.big ? 22 : 15;
    const x = top[0] + (index - (shown.length - 1) / 2) * 30;
    const y = top[1] - 12 - n.age * 30;
    const text = n.a.k === "heal" ? `+${n.a.a}` : n.a.k === "reflect" ? `↩${n.a.a}` : String(n.a.a);
    ctx.save();
    ctx.globalAlpha = 1 - n.age * n.age;
    ctx.font = `900 ${size}px ui-rounded, system-ui, sans-serif`;
    ctx.textAlign = "center";
    ctx.textBaseline = "middle";
    ctx.lineWidth = 3;
    ctx.strokeStyle = "black";
    let tx = x;
    if (["burn", "poison", "shield"].includes(n.a.k)) {
      drawSprite(ctx, `badge_${n.a.k}`, [x - ctx.measureText(text).width / 2 - size * 0.4, y], size * 0.8);
      tx += size * 0.3;
    }
    ctx.strokeText(text, tx, y);
    ctx.fillStyle = NUMBER_COLORS[n.a.k] || "white";
    ctx.fillText(text, tx, y);
    ctx.restore();
  });
}

function actionEffect(p, target) {
  const fx = app.catalog.effectSprites;
  const list = within(p, EFFECT_LIFE).reverse();
  for (const [, e] of list) {
    if (e.kind.t !== "enemy") continue;
    const a = e.kind.ability;
    if (target == null && ["attack", "poison", "stun", "chill", "weaken"].includes(a)) return fx[a === "attack" ? "damage" : a];
    if (target === e.kind.i && (a === "heal" || a === "shield")) return fx[a];
  }
  return null;
}

/// The effect sprite to play over each Item that just fired, from its first effect.
function itemEffects(p, s) {
  const out = {};
  for (const [, e] of within(p, EFFECT_LIFE)) {
    if (e.kind.t === "item" && p.defs[e.kind.id]?.firstEffect) out[e.kind.id] = p.defs[e.kind.id].firstEffect;
  }
  for (const id of s?.stunned || []) out[id] = app.catalog.effectSprites.stun;
  return out;
}

/// Each cooldown fills at a steady rate between events, so it is drawn from the last one.
function cooldownFill(p, s) {
  if (!s?.progress) return {};
  const since = p.tick - s.tick;
  const out = {};
  for (const [k, v] of Object.entries(s.progress)) out[k] = Math.min(1, v + since * (p.rates[k] ?? 0));
  return out;
}

function logLine(p, e) {
  if (!e) return "";
  const k = e.kind;
  if (k.t === "item") return `${p.defs[k.id]?.name ?? "Item"} fires`;
  if (k.t === "enemy") {
    const name = p.b.enemies[k.i]?.name ?? "Enemy";
    return {
      attack: `${name} hits for ${k.amount}`, heal: `${name} heals ${k.amount}`, shield: `${name} gains ${k.amount} shield`,
      poison: `${name} poisons you (${k.amount})`, stun: `${name} stuns one of your Items`, chill: `${name} chills you (${k.amount})`,
      weaken: `${name} weakens you (${k.amount})`,
    }[k.ability] ?? "";
  }
  if (k.t === "burn") {
    const kinds = new Set((e.amounts || []).map((a) => a.k));
    if (kinds.has("burn") && kinds.has("poison")) return "Burn and poison";
    if (kinds.has("burn")) return "Burn";
    if (kinds.has("poison")) return "Poison";
    return "";
  }
  if (k.t === "pressure") return `Tribulation Pressure strikes everyone for ${k.amount}`;
  if (k.t === "reflect") return `Mirror Skin bounces ${k.amount} burn onto you`;
  return "";
}

// MARK: Motions (GDD 14p, M21)

const lerp = (a, b, t) => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t];

function drawMotion(ctx, shot, size) {
  const p = shot.progress;
  const motion = shot.def.motion;
  const color = elementColor[shot.def.element];
  const impactAt = { swing: 0.45, thrust: 0.4, throw: 0.6, pounce: 0.55, quaff: 0.65 }[motion] ?? 0.75;
  const above = [shot.origin[0], shot.origin[1] - size * 1.4];
  const dx = shot.target[0] > shot.origin[0] ? -size * 1.4 : size * 1.4;
  const front = [shot.target[0] + dx, shot.target[1]];
  const sameSpot = shot.target[0] === shot.origin[0] && shot.target[1] === shot.origin[1];
  if (!shot.def.travels && !sameSpot && p > 0.35 && p < impactAt) {
    drawSprite(ctx, shot.def.impact, lerp(above, shot.target, (p - 0.35) / (impactAt - 0.35)), size * 0.6, 1, { tint: color });
  }
  if (motion === "ring") {
    for (let i = 0; i < 2; i++) {
      const r = Math.max(0, p - i * 0.2);
      ctx.save();
      ctx.globalAlpha = Math.max(0, 0.8 - r);
      ctx.strokeStyle = color;
      ctx.lineWidth = 3;
      ctx.beginPath();
      ctx.arc(above[0], above[1], (size * (0.6 + r * 2.2)) / 2, 0, Math.PI * 2);
      ctx.stroke();
      ctx.restore();
    }
  }
  if (motion === "glow") {
    ctx.save();
    ctx.globalAlpha = 0.35 * Math.sin(p * Math.PI);
    ctx.filter = "blur(8px)";
    ctx.fillStyle = color;
    ctx.beginPath();
    ctx.arc(above[0], above[1], size * 0.8, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();
  }
  let position, rotation = 0, sx = 1, sy = 1, opacity;
  switch (motion) {
    case "swing": position = [front[0], front[1] - size * 0.3]; break;
    case "thrust": { const out = Math.min(1, p / 0.4), back = Math.max(0, (p - 0.6) / 0.4); position = lerp(lerp(shot.origin, front, out), shot.origin, back); break; }
    case "throw": case "pounce": {
      const end = motion === "throw" ? 0.6 : 0.55;
      const t = Math.min(1, p / end);
      const height = motion === "throw" ? size * 0.8 : size * 1.6;
      position = lerp(shot.origin, motion === "throw" ? shot.target : front, t);
      position[1] -= Math.sin(t * Math.PI) * height;
      break;
    }
    case "quaff": position = [shot.origin[0], above[1] + Math.min(1, p / 0.65) * size * 1.1]; break;
    default: position = above;
  }
  switch (motion) {
    case "swing": { const t = Math.min(1, p / 0.5); rotation = -110 + 160 * (1 - (1 - t) * (1 - t)); break; }
    case "throw": rotation = 900 * Math.min(1, p / 0.6); break;
    case "pounce": rotation = -20 + 40 * Math.min(1, p / 0.55); break;
    case "wave": rotation = Math.sin(p * Math.PI * 4) * 25; break;
  }
  if (motion === "quaff") { sx = sy = 1 - 0.7 * Math.min(1, p / 0.65); }
  if (motion === "unfurl") sy = Math.min(1, 0.1 + p * 3);
  if (motion === "ring") { sx = sy = 1 + 0.15 * Math.sin(p * Math.PI * 6); }
  if (motion === "throw") opacity = p < 0.6 ? 1 : 0;
  else if (motion === "pounce") opacity = p < 0.75 ? 1 : Math.max(0, 1 - (p - 0.75) / 0.25);
  else if (motion === "quaff") opacity = p < 0.65 ? 1 : 0;
  else opacity = p < 0.1 ? p / 0.1 : p > 0.8 ? Math.max(0, 1 - (p - 0.8) / 0.2) : 1;
  drawSprite(ctx, shot.def.id, position, size, opacity, { rotation, scaleX: sx, scaleY: sy, anchorBottom: motion === "swing" });
  if (p >= impactAt) {
    const t = (p - impactAt) / (1 - impactAt);
    drawSprite(ctx, shot.def.impact, shot.target, size * 1.1 * (0.7 + t * 0.6), 1 - t, { tint: color });
  }
}

// MARK: Debrief

function showDebrief(p) {
  if (p.revealing && p.b.rival) return showRival(p);
  const b = p.b;
  const maxTotal = Math.max(1, b.contributions[0]?.total ?? 1);
  const rival = b.rival;
  p.root.replaceChildren(h("div.debrief.stack",
    h("h1", { style: { color: b.outcome === "victory" ? "orange" : "red" } }, b.outcome === "victory" ? "Victory" : "Defeat"),
    h("p", b.endNote),
    h("div.row.caption", h("span", { style: { color: "orange" } }, "■ damage"), h("span", { style: { color: "#3c3" } }, "■ healing"), h("span", { style: { color: "cyan" } }, "■ prevented")),
    h("div.scroll.stack.tight", { dataset: { scroll: "debrief" } },
      b.contributions.map((row) => h("div",
        h("div.row", h("span.small", row.name), h("div.spacer"), h("span.caption.mono", String(row.total))),
        h("div.contribution", ["damage", "healing", "prevented"].map((k, i) => h("span", { style: { width: `${(row[k] / maxTotal) * 100}%`, background: ["orange", "#3c3", "cyan"][i] } }))))),
      b.contributions.length ? null : h("p.secondary", "Nothing in your Backpack did anything. Buy some Items!")),
    h("p.caption.secondary", `Health ${b.startHealth} → ${b.endHealth}  ·  took ${b.damageTaken} damage`),
    rival ? [
      rival.insight > 0 ? h("p.bold.small.yellow", `${icon.insight} +${rival.insight} Insight: your first win against ${rival.name}`) : null,
      button(`See ${rival.name}'s Backpack`, () => { p.revealing = true; showRival(p); }),
    ] : button("Continue", () => { stopBattle(); send("finishBattle"); })));
}

/// The reveal after a Rival battle (GDD 14z): their Backpack, win or lose.
function showRival(p, selected = null) {
  const rival = p.b.rival;
  const won = p.b.outcome === "victory";
  const width = columnWidth() - 32;
  const size = Math.min(width / rival.backpack.columns, 300 / rival.backpack.rows);
  const grid = backpackView(rival.backpack, size, {
    selectedID: selected,
    bindItem: (tile, item) => tile.addEventListener("click", () => showRival(p, selected === item.id ? null : item.id)),
  });
  let details = h("p.caption.secondary", "Tap an Item to see what it does.");
  if (selected != null) {
    const placed = rival.backpack.items.find((i) => i.id === selected);
    const def = app.catalog.items[placed.itemID];
    details = h("div.stack.tight",
      h("div.row", itemIcon(def.id, 36), h("div", h("b", def.name), h("div.caption.secondary", `${def.tierName} · ${cap(def.element)} · ${cap(def.type)}`))),
      def.rules.map((r) => h("p.small", "• " + r)),
      rival.current[selected] ? h("p.bold.orange", rival.current[selected]) : null);
  }
  p.root.replaceChildren(h("div.debrief.stack",
    h("div.row", rival.sprite ? character(rival.sprite, { pose: won ? "slain" : "victory", size: 64, flipped: true }) : null,
      h("div", h("h2", `${rival.name}'s Backpack`), h("p.secondary.small", won ? "You won. Here is what they built." : "They won. Here is how."))),
    rival.innate ? h("p.caption.secondary", `${icon.sparkle} ${rival.innate}`) : null,
    h("div.center-box", grid),
    h("div.scroll", { dataset: { scroll: "rival" } }, details),
    button("Continue", () => { stopBattle(); send("finishBattle"); })));
}
