// The Round screen (RoundView in the iOS app): stats on top, Backpack in the middle, Storage
// Ring and shop at the bottom (GDD section 11). Tap selects, hold opens details, double-tap
// rotates, drag moves, buys, stores or sells. R rotates while dragging, on a keyboard.
import { h, icon, elementColor, elementIcon, encounterIcon, tierColor, stars, cap } from "./dom.js";
import { app, send, query, setUI } from "./main.js";
import { sprite } from "./art.js";
import { backpackView, itemTile, normalize } from "./backpack.js";
import { columnWidth, isWide } from "./viewport.js";
import { button, healthBar, tutorialBanner, itemIcon, modal } from "./screens.js";

/// The Round's own view state, kept between redraws.
function ui() {
  if (!app.ui.round) app.ui.round = { selection: null, selectedCell: null, trail: [], offerRotation: {}, offersKey: "" };
  return app.ui.round;
}

const same = (a, b) => a && b && a.kind === b.kind && a.id === b.id;

export function roundScreen(run) {
  const shop = run.shop;
  const r = ui();
  // A redrawn shop holds new Items, so their rotations reset (as in the iOS app).
  const offersKey = shop.offers.map((o) => o?.itemID ?? "-").join("|") + shop.isPavilionOpen;
  if (offersKey !== r.offersKey) { r.offersKey = offersKey; r.offerRotation = {}; if (r.selection?.kind === "offer" && !shop.offers[r.selection.id]?.sealed) r.selection = null; }
  const selected = resolveSelection(run);
  if (!selected) { r.selection = null; r.trail = []; }

  const pack = shop.backpack;
  // The grid takes the height the rest of the screen leaves (fitRound), so the Fight button
  // stays on screen; the first draw at a window size guesses.
  const size = isWide() ? wideGridSize(pack) : r.gridSize ?? gridSize(pack, innerHeight * 0.36);
  const placedInfo = Object.fromEntries(shop.placed.map((p) => [p.id, p]));
  const selectedPlaced = r.selection?.kind === "placed" ? r.selection.id : null;
  const grid = backpackView(pack, size, {
    hints: Object.fromEntries(Object.entries(shop.hints).map(([k, v]) => [Number(k), v])),
    noRoom: new Set(shop.noRoom), selectedID: selectedPlaced, reach: selectedPlaced != null ? placedInfo[selectedPlaced]?.reach : null,
    illegal: new Set(shop.illegal), buyable: new Set(shop.buyableCells.map((c) => `${c[0]},${c[1]}`)), selectedCell: r.selectedCell,
    onCell: (cell) => {
      r.selection = null; r.trail = [];
      r.selectedCell = r.selectedCell && r.selectedCell[0] === cell[0] && r.selectedCell[1] === cell[1] ? null : cell;
      setUI({});
    },
    bindItem: (tile, item, topLeftCell) => bindGestures(tile, { kind: "placed", id: item.id }, {
      itemID: item.itemID, rotation: item.rotation, cells: normalize(item.cells), topLeftCell,
    }),
  });
  grid.id = "round-grid";
  grid._size = size;

  const box = h("div.center-box.grid-box", grid);
  const [top, banner, ...rest] = [header(run), tutorialBanner(run.banner), storageRing(run), infoCard(run, selected), shopStrip(run), actionButtons(run)];
  // Wide, the Backpack has the left side to itself; on a phone it sits between the two halves.
  const screen = isWide() ? h("div.screen.round", box, h("div.round-side", top, banner, rest)) : h("div.screen.round", top, banner, box, rest);
  if (isWide() && innerHeight < SHORT_WIDE) screen.classList.add(...FIT_LEVELS);
  else if (r.fitLevel) screen.classList.add(...FIT_LEVELS.slice(0, r.fitLevel));
  if (r.trail.length && selected) screen.append(itemInfo(run, selected, r));
  return screen;
}

/// The smallest cell a finger can still drag an Item onto, and the size worth giving up spacing for.
const MIN_CELL = 26, GOOD_CELL = 32;
/// What a short phone gives up, in order: spacing first, then long tips. See style.css.
const FIT_LEVELS = ["compact", "tight"];
/// Below this height a wide window needs both to hold everything beside the Backpack.
const SHORT_WIDE = 680;

function gridSize(pack, height) {
  return Math.floor(Math.min((columnWidth() - 16) / pack.columns, Math.max(MIN_CELL * pack.rows, height) / pack.rows));
}

function wideGridSize(pack) {
  return Math.floor(Math.min(110, (Math.min(innerWidth, 1240) * 0.56 - 40) / pack.columns, (innerHeight - 40) / pack.rows));
}

/// Forgets the grid's size, for a window of another size.
export function resetRoundFit() {
  if (app.ui.round) Object.assign(app.ui.round, { gridSize: null, fitLevel: 0, fitKey: null });
}

/// After a Round screen is drawn: measures everything but the grid, and draws again once if
/// the grid should be another size to fill the screen without pushing the buttons off it.
export function fitRound() {
  const screen = document.querySelector(".screen.round");
  const grid = document.getElementById("round-grid");
  if (!screen || !grid || drag || isWide()) return;
  const r = ui();
  const pack = app.state.run.shop.backpack;
  // A new Round or tip starts from full spacing again; within one, it only ever gets tighter.
  const fitKey = `${app.state.run.round}/${app.state.run.banner?.text ?? ""}`;
  if (fitKey !== r.fitKey) {
    r.fitKey = fitKey;
    r.fitLevel = 0;
    screen.classList.remove(...FIT_LEVELS);
  }
  let other = heightWithoutGrid(screen, grid);
  while (r.fitLevel < FIT_LEVELS.length && (innerHeight - other) / pack.rows < GOOD_CELL) {
    screen.classList.add(FIT_LEVELS[r.fitLevel]);
    r.fitLevel += 1;
    other = heightWithoutGrid(screen, grid);
  }
  const before = grid._size;
  const after = gridSize(pack, innerHeight - other);
  // Small changes (a selection's taller info card) leave the grid alone, so Items do not
  // shift under the finger; it shrinks only when the buttons would leave the screen.
  const overflows = other + grid.offsetHeight > innerHeight + 1;
  if ((after < before && overflows) || after >= before + 3) {
    r.gridSize = after;
    render();
  } else r.gridSize = before;
}

function heightWithoutGrid(screen, grid) {
  const style = getComputedStyle(screen);
  const parts = [...screen.children].filter((c) => getComputedStyle(c).position !== "absolute");
  return Math.ceil(parts.reduce((sum, c) => sum + (c.contains(grid) ? 0 : c.offsetHeight), 0)
    + (parts.length - 1) * parseFloat(style.rowGap || 0) + parseFloat(style.paddingTop) + parseFloat(style.paddingBottom));
}

// MARK: Header

function header(run) {
  const shop = run.shop;
  const next = shop.next;
  let nextView;
  if (next.kind === "encounter") {
    nextView = h("div.row", h("span.chip", { style: { background: "purple" } }, "Next"), h("span", encounterIcon[next.encounterKind]), h("span.small", `Fortuitous Encounter: ${next.name}`));
  } else if (next.kind === "rival") {
    nextView = h("div.stack.tight",
      h("div.row", h("span.chip", { style: { background: "orange" } }, "RIVAL"), h("span.small", next.name)),
      h("div.caption.secondary", `${icon.person2} Another Cultivator of your Sect, with a real Backpack under your rules. You see it after the battle.`),
      next.innate ? h("div.caption.secondary", `${icon.sparkle} ${next.innate}`) : null,
      next.firstWin ? h("div.caption.yellow", `${icon.insight} First win: +${next.firstWin} Insight`) : null);
  } else {
    nextView = h("div.stack.tight",
      h("div.row", h("span.chip", { style: { background: next.boss ? "red" : "var(--panel)" } }, next.boss ? "BOSS" : "Next"), h("span.small", next.names)),
      next.tips.map((tip) => h("div.caption", { style: { color: next.boss ? "orange" : "" }, class: next.boss ? "" : "secondary" }, `💡 ${tip}`)));
  }
  return h("div.round-header",
    h("div.row",
      h("button.icon-button", { onclick: () => send("leaveRun"), "aria-label": "Home" }, icon.home),
      run.isEndless ? h("b", { style: { color: "violet" } }, `Endless · Round ${run.round}`) : h("b", `Round ${run.round} / ${app.catalog.rounds}`),
      h("div.spacer"),
      h("b.stone", `${icon.stone} ${run.spiritStones}`),
      h("button.icon-button", { onclick: () => send("showRegionMap"), "aria-label": "Region Map" }, icon.map),
      h("button.icon-button", { onclick: () => setUI({ sheet: { kind: "help" } }), "aria-label": "How to play" }, "?")),
    run.region ? h("div.caption.ellipsis",
      h("b.accent", `${run.cultivatorName} · `), h("b", run.region.name), h("span.secondary", ` · ${run.region.favoredElement} Items more common`)) : null,
    h("div.row", h("span.red", icon.heart), healthBar(run.health, run.maxHealth, { color: "#e33" }), h("span.caption.mono", `${run.health}/${run.maxHealth}`)),
    nextView,
    shop.patterns ? h("div.row.caption.bold", shop.patterns.map((p) => h("span", { class: p.on ? "accent" : "secondary" }, `${p.on ? "✔" : "○"} ${p.name}`))) : null);
}

// MARK: Storage Ring

function storageRing(run) {
  const shop = run.shop;
  const r = ui();
  const slots = [];
  for (let i = 0; i < shop.storageSlots; i++) {
    const s = shop.storage[i];
    if (!s) { slots.push(h("div.storage-slot.empty")); continue; }
    const def = app.catalog.items[s.itemID];
    const isSelected = same(r.selection, { kind: "stored", id: s.id });
    const slot = h("div.storage-slot", {
      style: { background: `color-mix(in srgb, ${elementColor[def.element]} 80%, transparent)`, boxShadow: `inset 0 0 0 ${isSelected ? 3 : 1}px ${isSelected ? "white" : tierColor(def.tier)}` },
    }, itemIcon(s.itemID, 34), h("span.slot-stars", { style: { color: tierColor(Math.max(2, def.tier)) } }, stars(def.tier)));
    bindGestures(slot, { kind: "stored", id: s.id }, { itemID: s.itemID, rotation: s.rotation });
    slots.push(slot);
  }
  return h("div.storage-ring#storage", h("span.secondary", "◎"), h("span.caption.bold.secondary", "Storage Ring"), slots);
}

// MARK: Selection and info card

function resolveSelection(run) {
  const sel = ui().selection;
  if (!sel) return null;
  const shop = run.shop;
  if (sel.kind === "placed") {
    const item = shop.backpack.items.find((i) => i.id === sel.id);
    return item ? { ...sel, itemID: item.itemID, info: shop.placed.find((p) => p.id === sel.id) } : null;
  }
  if (sel.kind === "stored") {
    const item = shop.storage.find((s) => s.id === sel.id);
    return item ? { ...sel, itemID: item.itemID, info: item } : null;
  }
  const offer = shop.offers[sel.id];
  return offer ? { ...sel, itemID: offer.itemID, info: offer } : null;
}

function toggle(target) {
  const r = ui();
  if (performance.now() - (r.lastHold || 0) < 600) return;
  if (same(r.selection, target)) r.selection = null;
  else r.selection = target;
  r.trail = [];
  r.selectedCell = null;
  setUI({});
}

function open(target, itemID) {
  const r = ui();
  r.lastHold = performance.now();
  r.selection = target;
  r.selectedCell = null;
  r.trail = [{ item: itemID, hidden: false }];
  if (app.state.settings.haptics && navigator.vibrate) navigator.vibrate(15);
  setUI({});
}

function infoCard(run, selected) {
  const shop = run.shop;
  const r = ui();
  let content;
  const cell = r.selectedCell;
  if (cell && shop.buyableCells.some((c) => c[0] === cell[0] && c[1] === cell[1])) {
    content = h("div.row",
      h("span.big.stone", "⬚"),
      h("div.grow", h("div.bold.small", "Locked cell"), h("div.caption.secondary.clamp2", shop.cellOffer)),
      h("button.pill.stone-fill", { disabled: !shop.canAffordCell, onclick: () => { r.selectedCell = null; send("buyCell", { cell }); } }, `${icon.stone} Buy ${shop.cellPrice}`));
  } else if (selected) {
    const def = app.catalog.items[selected.itemID];
    let summary;
    if (selected.kind === "placed") summary = selected.info?.summary;
    else if (selected.kind === "stored") summary = `${cap(def.element)} ${cap(def.type)} · In the Storage Ring: no effect in battle.`;
    else summary = selected.info.summary;
    const offer = selected.kind === "offer" && !shop.isPavilionOpen ? selected.info : null;
    content = h("div.row.top",
      itemIcon(selected.itemID, 36),
      h("div.grow",
        h("div.row.tight", h("b.small.ellipsis", def.name), h("span.caption", { style: { color: tierColor(Math.max(2, def.tier)) } }, stars(def.tier))),
        h("div.caption.secondary.clamp3", summary)),
      offer ? h("button.icon-button.seal-button", {
        class: offer.sealed ? "sealed" : "", onclick: () => send("toggleSeal", { slot: selected.id }),
        "aria-label": `${offer.sealed ? "Unseal" : "Seal"} ${def.name}`,
      }, offer.sealed && app.catalog.sealSprite ? sprite(app.catalog.sealSprite, { w: 22, h: 22 }) : icon.seal) : null,
      h("button.icon-button", { onclick: () => { r.trail = [{ item: def.id, hidden: false }]; setUI({}); }, "aria-label": `Details for ${def.name}` }, icon.info));
  } else {
    content = h("div.row",
      h("span", { class: shop.isLegal ? "secondary" : "red" }, shop.isLegal ? icon.hand : icon.warn),
      h("span.caption.secondary", shop.isLegal ? "Tap to select · Hold for details · Double-tap to rotate · Drag to move, buy or sell"
        : "Items in red overlap or sit on locked cells. Move them to fight."));
  }
  return h("div.info-card",
    !shop.isLegal && selected ? h("div.caption.bold.red", `${icon.warn} Items in red overlap or sit on locked cells. Move them to fight.`) : null,
    content);
}

// MARK: Shop

function shopStrip(run) {
  const shop = run.shop;
  const r = ui();
  const cards = shop.offers.map((offer, slot) => {
    if (!offer) return h("div.shop-card.sold", h("span.caption.secondary", "Sold"));
    const def = app.catalog.items[offer.itemID];
    const rotation = r.offerRotation[slot] || 0;
    const isSelected = same(r.selection, { kind: "offer", id: slot });
    const footprint = def.rotations[rotation];
    const fw = Math.max(...footprint.map((c) => c[0])) + 1, fh = Math.max(...footprint.map((c) => c[1])) + 1;
    const mini = h("div.footprint", { style: { width: `${fw * 7}px`, height: `${fh * 7}px` } },
      footprint.map((c) => h("span", { style: { left: `${c[0] * 7}px`, top: `${c[1] * 7}px` } })));
    const card = h("div.shop-card", {
      class: (isSelected ? "selected " : "") + (offer.sealed && !shop.isPavilionOpen ? "sealed " : "") + (shop.isPavilionOpen ? "pavilion" : ""),
      style: { background: `color-mix(in srgb, ${elementColor[def.element]} ${offer.affordable ? 75 : 30}%, transparent)` },
    },
    h("div.shop-icon", itemIcon(offer.itemID, 34, { turns: rotation })),
    h("div.shop-name", def.name),
    h("div.footprint-box", mini),
    h("span.caption", { style: { color: tierColor(Math.max(2, def.tier)) } }, stars(def.tier)),
    h("b.caption.stone", `${icon.stone} ${offer.price}`),
    offer.resonance != null ? h("span.resonance", offer.resonance ? "Recipe!" : "?") : null,
    offer.sealed && !shop.isPavilionOpen ? h("span.seal-mark", sprite(app.catalog.sealSprite, { w: 20, h: 20 })) : null);
    bindGestures(card, { kind: "offer", id: slot }, { itemID: offer.itemID, rotation });
    return card;
  });
  return h("div.shop-area",
    shop.isPavilionOpen ? h("div.row.caption", h("span.yellow", "🏛"), h("b.yellow", "Treasure Pavilion"), h("span.secondary", "· buy one Evolved Item, or Pass")) : null,
    h("div.shop-strip#shop", cards));
}

function actionButtons(run) {
  const shop = run.shop;
  const r = ui();
  const buttons = [];
  if (shop.isPavilionOpen) {
    buttons.push(button(`${icon.uturn} Pass`, () => { if (r.selection?.kind === "offer") { r.selection = null; r.trail = []; } send("passPavilion"); }, { color: "var(--panel)" }));
  } else {
    buttons.push(button(`${icon.reroll} ${shop.rerollCost === 0 ? "Reroll (free)" : `Reroll (${shop.rerollCost})`}`, () => {
      if (r.selection?.kind === "offer" && !shop.offers[r.selection.id]?.sealed) { r.selection = null; r.trail = []; }
      send("reroll");
    }, { color: "var(--panel)", disabled: !shop.canReroll, cls: shop.canReroll ? "" : "faded" }));
  }
  if (shop.canCashOut) buttons.push(button(`${icon.flag} Cash Out`, () => send("cashOut"), { color: "var(--panel)" }));
  if (shop.isEncounterRound) {
    buttons.push(button(`${icon.sparkles} Go on`, () => { r.selection = null; send("enterEncounter"); }, { color: "purple", disabled: !shop.canEnterEncounter, cls: shop.canEnterEncounter ? "" : "faded" }));
  } else {
    buttons.push(button(`${icon.fight} ${shop.isBossRound ? "Fight Boss" : "Fight"}`, () => { r.selection = null; r.trail = []; send("fight"); },
      { color: shop.isBossRound ? "red" : "orange", disabled: !shop.canFight, cls: shop.canFight ? "" : "faded" }));
  }
  return h("div.row.action-row", buttons);
}

// MARK: Gestures

let pending = null;
let drag = null;
let lastTap = null;
let tapTimer = null;

/// Tap selects, double-tap rotates, hold opens the overlay, drag moves (GDD 11, 14n).
function bindGestures(el, target, info) {
  el.addEventListener("pointerdown", (e) => {
    if (e.button !== 0 || ui().trail.length) return;
    e.preventDefault();
    pending = { target, info, el, x: e.clientX, y: e.clientY, moved: false, held: false };
    pending.holdTimer = setTimeout(() => {
      if (!pending || pending.moved) return;
      pending.held = true;
      open(target, info.itemID);
    }, 400);
    addEventListener("pointermove", onMove);
    addEventListener("pointerup", onUp);
    addEventListener("pointercancel", onCancel);
  });
}

function onMove(e) {
  if (!pending) return;
  if (!drag) {
    if (Math.hypot(e.clientX - pending.x, e.clientY - pending.y) < 8 || pending.held) return;
    clearTimeout(pending.holdTimer);
    startDrag(pending, e);
  }
  drag.x = e.clientX;
  drag.y = e.clientY;
  updateDrag();
}

function onUp(e) {
  removeEventListener("pointermove", onMove);
  removeEventListener("pointerup", onUp);
  removeEventListener("pointercancel", onCancel);
  if (!pending) return;
  clearTimeout(pending.holdTimer);
  const p = pending;
  pending = null;
  if (drag) { drag.x = e.clientX; drag.y = e.clientY; endDrag(); return; }
  if (p.held) return;
  // A second tap on the same target soon after rotates; otherwise the tap selects.
  const now = performance.now();
  if (lastTap && same(lastTap.target, p.target) && now - lastTap.time < 300) {
    clearTimeout(tapTimer);
    lastTap = null;
    rotate(p.target);
    return;
  }
  lastTap = { target: p.target, time: now };
  clearTimeout(tapTimer);
  tapTimer = setTimeout(() => { lastTap = null; toggle(p.target); }, 250);
}

function onCancel() {
  removeEventListener("pointermove", onMove);
  removeEventListener("pointerup", onUp);
  removeEventListener("pointercancel", onCancel);
  if (pending) clearTimeout(pending.holdTimer);
  pending = null;
  if (drag) { drag.ghost.remove(); drag = null; render(); }
}

function render() { setUI({}); }

function rotate(target) {
  if (target.kind === "offer") {
    const r = ui();
    r.offerRotation[target.id] = ((r.offerRotation[target.id] || 0) + 1) % 4;
    send("rotatedOffer");
  } else {
    send("rotate", { id: target.id });
  }
}

function gridInfo() {
  const grid = document.getElementById("round-grid");
  return grid ? { el: grid, rect: grid.getBoundingClientRect(), size: grid._size } : null;
}

function startDrag(p, e) {
  const g = gridInfo();
  const size = g.size;
  const def = app.catalog.items[p.info.itemID];
  let cells = p.info.cells || def.rotations[p.info.rotation];
  let grab;
  if (p.target.kind === "placed") {
    grab = { x: p.x - (g.rect.left + p.info.topLeftCell[0] * size), y: p.y - (g.rect.top + p.info.topLeftCell[1] * size) };
  } else {
    grab = centerGrab(cells, size);
  }
  drag = { target: p.target, itemID: p.info.itemID, rotation: p.info.rotation, cells, grab, x: e.clientX, y: e.clientY, source: p.el, origin: null, preview: null };
  p.el.style.opacity = p.target.kind === "offer" ? 0.4 : 0.3;
  drag.ghost = h("div.drag-ghost");
  document.body.append(drag.ghost);
  drawGhost();
  addEventListener("keydown", onKey);
}

function centerGrab(cells, size) {
  const w = Math.max(...cells.map((c) => c[0])) + 1, hgt = Math.max(...cells.map((c) => c[1])) + 1;
  // Held by its center, lifted a little above the finger so it stays visible.
  return { x: (w * size) / 2, y: (hgt * size) / 2 + size * 0.6 };
}

function drawGhost() {
  const g = gridInfo();
  drag.ghost.replaceChildren(itemTile(drag.itemID, drag.cells, g.size, { rotation: drag.rotation, tint: drag.preview && !drag.preview.legal ? "rgba(255,0,0,0.45)" : null }));
}

function onKey(e) {
  if (!drag || (e.key !== "r" && e.key !== "R")) return;
  drag.rotation = (drag.rotation + 1) % 4;
  const def = app.catalog.items[drag.itemID];
  drag.cells = def.rotations[drag.rotation];
  drag.grab = centerGrab(drag.cells, gridInfo().size);
  drag.rotated = true;
  drag.origin = undefined;
  updateDrag();
}

function updateDrag() {
  const g = gridInfo();
  if (!g) return;
  drag.ghost.style.left = `${drag.x - drag.grab.x}px`;
  drag.ghost.style.top = `${drag.y - drag.grab.y}px`;
  const origin = dropOrigin(g);
  const key = origin ? `${origin[0]},${origin[1]},${drag.rotation}` : null;
  if (key === drag.origin) return;
  drag.origin = key;
  for (const el of g.el.querySelectorAll(".cell-preview.drag")) el.remove();
  drag.preview = null;
  if (origin) {
    drag.preview = query("canOccupy", {
      item: drag.itemID, origin, rotation: drag.rotation, ignoring: drag.target.kind === "placed" ? drag.target.id : undefined,
    });
    const cellEls = g.el.querySelectorAll(".cell");
    const columns = Math.round(g.rect.width / g.size);
    for (const c of drag.preview.cells) {
      cellEls[c[1] * columns + c[0]]?.append(h("div.cell-preview.drag", { class: drag.preview.legal ? "legal" : "illegal" }));
    }
  }
  drawGhost();
}

/// The cell the dragged Item's top-left would land on, if the finger is over the grid.
function dropOrigin(g) {
  const s = g.size;
  const r = g.rect;
  if (drag.x < r.left - s / 2 || drag.x > r.right + s / 2 || drag.y < r.top - s / 2 || drag.y > r.bottom + s / 2) return null;
  return [Math.round((drag.x - drag.grab.x - r.left) / s), Math.round((drag.y - drag.grab.y - r.top) / s)];
}

function inside(id, x, y) {
  const el = document.getElementById(id);
  if (!el) return false;
  const r = el.getBoundingClientRect();
  return x >= r.left && x <= r.right && y >= r.top && y <= r.bottom;
}

/// Over the Backpack it moves or buys; over the Storage Ring it stores or buys into the ring;
/// over the shop it sells. A Backpack Item dropped anywhere else goes to the Storage Ring.
function endDrag() {
  const d = drag;
  drag = null;
  removeEventListener("keydown", onKey);
  d.ghost.remove();
  const g = gridInfo();
  const origin = g ? dropOrigin({ ...g, size: g.size }) ?? null : null;
  const t = d.target;
  const fallback = () => render();
  if (origin) {
    if (t.kind === "placed") send("move", { id: t.id, origin, rotation: d.rotated ? d.rotation : undefined });
    else if (t.kind === "stored") send("move", { id: t.id, origin, rotation: d.rotation });
    else send("buy", { slot: t.id, origin, rotation: d.rotation });
  } else if (inside("storage", d.x, d.y)) {
    if (t.kind === "placed") send("store", { id: t.id });
    else if (t.kind === "offer") send("buyToStorage", { slot: t.id, rotation: d.rotation });
    else fallback();
  } else if (inside("shop", d.x, d.y)) {
    if (t.kind === "placed" || t.kind === "stored") send("sell", { id: t.id });
    else fallback();
  } else if (t.kind === "placed") {
    send("store", { id: t.id });
  } else fallback();
  function dropOrigin(grid) {
    const s = grid.size, r = grid.rect;
    if (d.x < r.left - s / 2 || d.x > r.right + s / 2 || d.y < r.top - s / 2 || d.y > r.bottom + s / 2) return null;
    return [Math.round((d.x - d.grab.x - r.left) / s), Math.round((d.y - d.grab.y - r.top) / s)];
  }
}

// MARK: Item info overlay (GDD 14k)

/// `r.trail` is the back trail. `selected` is null in a Fortuitous Encounter, where the Item is
/// not the player's yet.
export function itemInfo(run, selected, r) {
  const close = () => { r.trail = []; setUI({}); };
  const page = r.trail[r.trail.length - 1];
  const data = query("codex", { item: page.item, hidden: page.hidden });
  const def = app.catalog.items[page.item];
  const isRoot = r.trail.length === 1;
  const back = r.trail.length > 1 ? r.trail[r.trail.length - 2] : null;
  const push = (slot) => {
    if (slot.tap === "none") return;
    const next = { item: slot.itemID, hidden: slot.tap === "recipe" };
    if (page.item === next.item && page.hidden === next.hidden) return;
    r.trail.push(next);
    setUI({});
  };
  const slotView = (slot, role) => {
    const d = app.catalog.items[slot.itemID];
    return h("button.recipe-slot", { onclick: () => push(slot), disabled: slot.tap === "none" },
      h("div.recipe-icon", { style: { background: slot.shown ? `color-mix(in srgb, ${elementColor[d.element]} 50%, transparent)` : "rgba(255,255,255,0.12)" } },
        itemIcon(slot.itemID, 40, { silhouette: !slot.shown })),
      h("div.recipe-name", slot.shown ? d.name : "???"),
      role ? h("div.recipe-role", role) : null);
  };
  const recipeRow = (e) => h("div.recipe-strip",
    h("div.row.top.tight", slotView(e.ingredients[0], "Vessel"), h("b.recipe-op", "+"), slotView(e.ingredients[1], "Reagent"), h("span.recipe-op", "→"), slotView(e.result)),
    e.resonates ? h("div.caption.yellow", `${icon.sparkles} Something you own resonates. Try placing them side by side.`) : null);

  let body;
  if (page.hidden) {
    body = [h("div.row", itemIcon(page.item, 44, { silhouette: true }), h("div", h("h3", "???"), h("div.caption.secondary", "An Evolved Item you have not crafted yet."))),
      data.recipe ? recipeRow(data.recipe) : null];
  } else {
    let rootDetails = null;
    if (isRoot && selected) {
      const sellButton = (id, value) => h("button.link.red.bold.small", { onclick: () => { r.trail = []; send("sell", { id }); } }, `Sell for ${value} Spirit Stone${value === 1 ? "" : "s"}`);
      if (selected.kind === "placed") rootDetails = [selected.info?.current ? h("p.bold.orange", selected.info.current) : null, sellButton(selected.id, selected.info.sellValue)];
      else if (selected.kind === "stored") rootDetails = [h("p.secondary", "In the Storage Ring: no effect in battle."), sellButton(selected.id, selected.info.sellValue)];
      else if (!run.shop.isPavilionOpen) rootDetails = h("button.link.bold.small", { onclick: () => send("toggleSeal", { slot: selected.id }) }, selected.info.sealed ? "Unseal" : "Seal: keep it through rerolls and new Rounds");
    }
    body = [
      h("div.row.top", itemIcon(page.item, 44), h("div",
        h("div.row.tight", h("h3", def.name), h("span.caption", { style: { color: tierColor(Math.max(2, def.tier)) } }, stars(def.tier))),
        h("div.caption.secondary", `${def.tierName} · ${cap(def.element)} · ${cap(def.type)}`))),
      h("p.caption.italic.secondary", def.flavor),
      def.rules.map((rule) => h("p.small", "• " + rule)),
      rootDetails,
      h("h3", "Recipes"),
      !data.discovered ? h("p.caption.secondary", "Buy or find this Item to see its Recipes.")
        : !data.strip.length ? h("p.caption.secondary", "No Recipe uses this Item.") : data.strip.map(recipeRow),
    ];
  }
  const backTitle = back ? (back.hidden ? "???" : app.catalog.items[back.item].name) : null;
  const panel = h("div.item-overlay",
    h("div.row", back ? h("button.link.bold.small", { onclick: () => { r.trail.pop(); setUI({}); } }, `‹ ${backTitle}`) : null, h("div.spacer"),
      h("button.icon-button.secondary", { onclick: close, "aria-label": "Close" }, icon.close)),
    h("div.scroll", { dataset: { scroll: "overlay" } }, body));
  return h("div.overlay-dim", { onclick: (e) => { if (e.target.classList.contains("overlay-dim")) close(); } }, panel);
}
