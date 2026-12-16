// The Backpack grid (BackpackView and ItemTile in the iOS app): cells, Items with their
// sprites, the selection reach highlight, Recipe hints, and battle cooldown fills.
import { h, elementColor, elementIcon, tierColor, stars } from "./dom.js";
import { sprite } from "./art.js";
import { app } from "./main.js";

const OUTGOING = "rgb(255,102,217)";
const INCOMING = "rgb(115,242,115)";

const key = (c) => `${c[0]},${c[1]}`;

/// The cell nearest the footprint's center, where the label goes.
export function labelCell(cells) {
  const cx = cells.reduce((s, c) => s + c[0], 0) / cells.length;
  const cy = cells.reduce((s, c) => s + c[1], 0) / cells.length;
  return cells.reduce((best, c) => (Math.hypot(c[0] - cx, c[1] - cy) < Math.hypot(best[0] - cx, best[1] - cy) ? c : best));
}

export function normalize(cells) {
  const minC = Math.min(...cells.map((c) => c[0])), minR = Math.min(...cells.map((c) => c[1]));
  return cells.map((c) => [c[0] - minC, c[1] - minR]);
}

/// One Item drawn over its footprint (cells with the box at 0,0), size px per cell.
export function itemTile(itemID, cells, size, { rotation = 0, tint = null, outline = null, cooldown = null } = {}) {
  const def = app.catalog.items[itemID];
  const w = (Math.max(...cells.map((c) => c[0])) + 1) * size;
  const ht = (Math.max(...cells.map((c) => c[1])) + 1) * size;
  const tile = h("div.item-tile", { style: { width: `${w}px`, height: `${ht}px` } });
  const color = elementColor[def.element];
  for (const c of cells) {
    tile.append(h("div.item-cell", {
      style: {
        left: `${c[0] * size + 2}px`, top: `${c[1] * size + 2}px`, width: `${size - 4}px`, height: `${size - 4}px`,
        background: color,
        boxShadow: `inset 0 0 0 ${outline ? 3 : def.tier > 1 ? 2.5 : 1}px ${outline || tierColor(def.tier)}`,
      },
    }, tint ? h("div.item-tint", { style: { background: tint } }) : null));
  }
  const inset = size * 0.1;
  const art = sprite(itemID, { w: w - inset * 2, h: ht - inset * 2, turns: rotation });
  art.style.left = `${inset}px`;
  art.style.top = `${inset}px`;
  tile.append(art);
  const label = labelCell(cells);
  tile.append(h("div.item-label", {
    style: { left: `${label[0] * size + 3}px`, top: `${label[1] * size + 3}px`, width: `${size - 6}px`, height: `${size - 6}px` },
  },
  h("span.item-element", { style: { fontSize: `${Math.max(8, size * 0.15)}px` } }, elementIcon[def.element]),
  h("span.item-stars", { style: { fontSize: `${Math.max(7, size * 0.13)}px`, color: tierColor(Math.max(2, def.tier)) } }, stars(def.tier))));
  if (cooldown != null) {
    const bar = h("div.cooldown-fill");
    tile.append(h("div.cooldown", {
      style: { left: `${label[0] * size + size * 0.2}px`, top: `${label[1] * size + size * 0.08}px`, width: `${size * 0.6}px`, height: `${Math.max(3, size * 0.05)}px` },
    }, bar));
    tile._bar = bar;
    bar.style.width = `${Math.max(0, Math.min(1, cooldown)) * 100}%`;
  }
  return tile;
}

/// The grid. `size` is pixels per cell. Returns the element, with `_items` (id -> element).
export function backpackView(pack, size, opts = {}) {
  const {
    hints = {}, noRoom = new Set(), selectedID = null, reach = null, illegal = new Set(), draggingID = null,
    preview = null, buyable = new Set(), selectedCell = null, cooldown = null, glowing = new Set(),
    onCell = null, bindItem = null,
  } = opts;
  const unlocked = new Set(pack.unlocked.map(key));
  const previewCells = new Set((preview?.cells || []).map(key));
  const reachCells = new Set((reach?.emptyCells || []).map(key));
  const buyableKeys = new Set([...buyable].map((c) => (Array.isArray(c) ? key(c) : c)));
  const grid = h("div.backpack", { style: { width: `${size * pack.columns}px`, height: `${size * pack.rows}px` } });
  for (let r = 0; r < pack.rows; r++) {
    for (let c = 0; c < pack.columns; c++) {
      const k = `${c},${r}`;
      const open = unlocked.has(k);
      const cell = h("div.cell", {
        class: open ? "open" : "locked",
        style: { left: `${c * size + 1.5}px`, top: `${r * size + 1.5}px`, width: `${size - 3}px`, height: `${size - 3}px` },
      });
      if (reachCells.has(k)) cell.append(h("div.cell-reach"));
      if (previewCells.has(k)) cell.append(h("div.cell-preview", { class: preview.legal ? "legal" : "illegal" }));
      if (buyableKeys.has(k)) {
        cell.append(h("span.cell-plus", "+"));
        if (onCell) cell.addEventListener("click", (e) => { e.stopPropagation(); onCell([c, r]); });
        cell.classList.add("buyable");
      } else if (!open) cell.append(h("span.cell-lock", "🔒"));
      if (selectedCell && selectedCell[0] === c && selectedCell[1] === r) cell.classList.add("selected");
      grid.append(cell);
    }
  }
  grid._items = new Map();
  for (const item of pack.items) {
    const minC = Math.min(...item.cells.map((c) => c[0])), minR = Math.min(...item.cells.map((c) => c[1]));
    const local = normalize(item.cells);
    let ring = null;
    if (selectedID != null) {
      if (item.id === selectedID) ring = "white";
      else if (reach?.countering.includes(item.id)) ring = "red";
      else if (reach?.outgoing.includes(item.id)) ring = OUTGOING;
      else if (reach?.incoming.includes(item.id)) ring = INCOMING;
    }
    const tile = itemTile(item.itemID, local, size, {
      rotation: item.rotation, outline: ring, tint: illegal.has(item.id) ? "rgba(255,0,0,0.45)" : null,
      cooldown: cooldown ? cooldown[item.id] ?? null : null,
    });
    tile.classList.add("placed");
    tile.style.left = `${minC * size}px`;
    tile.style.top = `${minR * size}px`;
    if (draggingID === item.id) tile.style.opacity = 0.3;
    const known = hints[item.id];
    if (noRoom.has(item.id)) tile.append(h("span.badge-corner.no-room", { title: "No room for the Recipe's result", style: { fontSize: `${size * 0.22}px` } }, "📥"));
    else if (known !== undefined) tile.append(h("span.badge-corner.hint", { style: { fontSize: `${size * 0.22}px` } }, known ? "✨" : "?"));
    if (known !== undefined) tile.classList.add("hinted");
    if (glowing.has(item.id)) tile.classList.add("glowing");
    // The touch area is the Item's own cells, not its bounding box (GDD 14i).
    for (const cellEl of tile.querySelectorAll(".item-cell")) cellEl.classList.add("hit");
    if (bindItem) bindItem(tile, item, [minC, minR]);
    grid._items.set(item.id, tile);
    grid.append(tile);
  }
  return grid;
}
