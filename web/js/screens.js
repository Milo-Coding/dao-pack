// Every screen but the Round and the battle, and the root that picks a screen. Each draws
// the JSON the bridge sends; nothing here decides a rule.
import { h, icon, elementColor, elementIcon, encounterIcon, tierColor, stars, cap } from "./dom.js";
import { app, send, query, setUI, randomSeed } from "./main.js";
import { character, sprite } from "./art.js";
import { showScene } from "./scene.js";
import { backpackView } from "./backpack.js";
import { roundScreen, fitRound, resetRoundFit, itemInfo } from "./round.js";
import { battleScreen, stopBattle } from "./battle.js";
import { columnWidth } from "./viewport.js";

const root = () => document.getElementById("app");

// MARK: Root

export function render({ resized = false } = {}) {
  if (resized) resetRoundFit();
  const el = root();
  const scrolls = {};
  for (const s of el.querySelectorAll("[data-scroll]")) scrolls[s.dataset.scroll] = s.scrollTop;
  const state = app.state;
  showScene(state);
  let screen;
  switch (state.screen) {
    case "home": screen = homeScreen(state); break;
    case "pathSelect": screen = pathSelectScreen(state); break;
    case "run": screen = runScreen(state); break;
    case "collection": screen = collectionScreen(state); break;
    case "settings": screen = settingsScreen(state); break;
    case "wardrobe": screen = wardrobeScreen(state); break;
    case "fateLots": screen = fateLotScreen(state); break;
    default: screen = h("div", state.screen);
  }
  if (!screen) return; // the battle draws itself
  // A sheet or overlay that was already up is redrawn without its opening animation.
  const steady = { sheet: !!el.querySelector(":scope > .modal-backdrop"), overlay: !!el.querySelector(".overlay-dim") };
  el.replaceChildren(screen);
  const sheet = sheetView(state);
  if (sheet) {
    if (steady.sheet) sheet.classList.add("steady");
    el.append(sheet);
  }
  if (steady.overlay) el.querySelector(".overlay-dim")?.classList.add("steady");
  for (const s of el.querySelectorAll("[data-scroll]")) if (scrolls[s.dataset.scroll]) s.scrollTop = scrolls[s.dataset.scroll];
  if (state.screen === "run" && state.run?.shop && !state.run.battle) fitRound();
}

let toastTimer = null;
export function renderToast(text) {
  let toast = document.getElementById("toast");
  if (!toast) {
    toast = h("div#toast");
    document.body.append(toast);
  }
  toast.textContent = text;
  toast.classList.add("shown");
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => toast.classList.remove("shown"), 1900);
}

// MARK: Shared pieces

export function button(label, onclick, { color = null, cls = "", disabled = false, title = null } = {}) {
  return h(`button.primary${cls ? "." + cls : ""}`, { onclick: disabled ? null : onclick, disabled, title, style: color ? { background: color } : {} }, label);
}

export function topBar(title, { back = () => send("screen", { screen: "home" }), trailing = [] } = {}) {
  return h("div.top-bar", h("button.icon-button", { onclick: back, "aria-label": "Back" }, icon.back), h("h2", title), h("div.spacer"), trailing);
}

const insightLabel = (n) => h("span.insight", `${icon.insight} ${n}`);
const jadeLabel = (n, suffix = "") => h("span.jade", { title: `${n} Immortal Jade` }, `${icon.jade} ${n}${suffix}`);

function healthBar(value, max, { shield = 0, color = "#e33", height = 14 } = {}) {
  const fraction = Math.max(0, Math.min(1, value / Math.max(1, max)));
  const shieldFraction = Math.min(1, shield / Math.max(1, max));
  return h("div.health-bar", { style: { height: `${height}px` } },
    h("div.health-fill", { style: { width: `${fraction * 100}%`, background: color } }),
    shield > 0 ? h("div.health-shield", { style: { width: `${shieldFraction * 100}%` } }) : null);
}
export { healthBar };

/// The tutorial's banner: the guided Run's step or a first-time tip (GDD 14ab).
export function tutorialBanner(banner) {
  if (!banner) return null;
  const icons = { gotIt: "💡", buy: "✋", rotate: "↻", fight: "⚔", refine: "✨", line: "☰", store: "◎", sell: "$", seal: "㊞",
                  sect: "📖", cells: "⊞", breakthrough: "⬆", encounter: "❓", boss: "♛", pavilion: "🏛", statuses: "🔥" };
  const buttons = banner.kind === "step"
    ? [banner.doneWhen === "gotIt" ? h("button.link.bold", { onclick: () => send("tutorialGotIt") }, "Got it") : null,
       h("button.link.small.secondary", { onclick: () => send("skipTutorial") }, "Skip tutorial")]
    : [h("button.link.bold", { onclick: () => send("dismissTip", { topic: banner.topic }) }, "Got it")];
  return h("div.banner", h("span.banner-icon", icons[banner.doneWhen || banner.topic] || "💡"), h("div.banner-text", banner.text), h("div.banner-buttons", buttons));
}

/// An Item's sprite in a box, or its symbols when it has none.
export function itemIcon(itemID, size, { turns = 0, silhouette = false } = {}) {
  const el = sprite(itemID, { w: size, h: size, turns });
  if (silhouette) el.classList.add("silhouette");
  return el;
}

// MARK: Home

function homeScreen(state) {
  const meta = state.meta;
  const c = app.catalog;
  const saved = state.savedRunRound;
  const view = h("div.screen.home",
    h("div.row",
      insightLabel(`${meta.insight} Insight`), jadeLabel(meta.jade, " Jade"), h("div.spacer"),
      h("button.icon-button", { onclick: () => send("screen", { screen: "settings" }), "aria-label": "Settings" }, icon.gear)),
    h("h1.title", c.title),
    h("p.tagline", "Arrange junk. Become legend."),
    h("div.spacer"),
    meta.runsFinished > 0 ? h("p.caption.secondary", `Runs ${meta.runsFinished} · Wins ${meta.victories} · Bosses ${meta.bossesDefeated} · Best Round ${meta.bestRound}`) : null,
    h("div.stack",
      state.canCheckIn ? button(`${icon.gift} Daily Check-In: Day ${meta.nextCheckInDay}`, () => send("checkIn"), { color: "rgba(191,153,255,0.8)" }) : null,
      saved != null ? button(`Continue Run (Round ${saved})`, () => send("continueRun")) : null,
      button("New Run", () => send("screen", { screen: "pathSelect" }), { color: saved == null ? null : "var(--panel)" }),
      saved != null ? h("p.caption.secondary.center", "A new Run abandons your saved one (it still pays partial Insight).") : null,
      button(`📚 Collection Log`, () => send("screen", { screen: "collection" }), { color: "var(--panel)" }),
      c.hasFateLots ? button(`${icon.seal} Fate Lots`, () => send("screen", { screen: "fateLots" }), { color: "var(--panel)" }) : null,
      c.hasWardrobe ? button(`${icon.shirt} Wardrobe`, () => send("screen", { screen: "wardrobe" }), { color: "var(--panel)" }) : null,
    ));
  return view;
}

// MARK: Sheets and alerts

function sheetView(state) {
  if (state.screen === "home" && state.askToContinue) {
    return modal(h("div.alert",
      h("h3", "Continue your Run?"),
      h("p.secondary", state.savedRunIsMidFight ? "Your fight is paused where you left it." : `You were on Round ${state.savedRunRound}.`),
      h("div.row", button("Not now", () => send("dismissContinue"), { color: "var(--panel)" }), button("Continue", () => send("continueRun")))),
    () => send("dismissContinue"));
  }
  if (state.checkInResult) return checkInSheet(state);
  if (!state.fateLotResult) lotDraw = null;
  if (state.fateLotResult && state.screen === "fateLots") return fateLotSheet(state.fateLotResult);
  const sheet = app.ui.sheet;
  if (!sheet) return null;
  if (sheet.kind === "sect") return sectSheet(sheet);
  if (sheet.kind === "collectionItem") return collectionDetail(sheet.item);
  if (sheet.kind === "help") return helpSheet(state);
  if (sheet.kind === "confirmReset") {
    return modal(h("div.alert",
      h("h3", "Reset all progress?"),
      h("p.secondary", "This erases your saved Run, Insight, unlocks, Collection Log and themes. It cannot be undone."),
      h("div.row", button("Cancel", () => setUI({ sheet: null }), { color: "var(--panel)" }),
        button("Erase everything", () => { app.ui.sheet = null; send("resetProgress"); }, { color: "rgba(220,40,40,0.85)" }))),
    () => setUI({ sheet: null }));
  }
  return null;
}

export function modal(content, onClose, { cls = "" } = {}) {
  const backdrop = h(`div.modal-backdrop${cls ? "." + cls : ""}`, { onclick: (e) => { if (e.target === backdrop) onClose(); } }, h("div.modal", content));
  return backdrop;
}

function checkInSheet(state) {
  const result = state.checkInResult;
  const rewards = app.catalog.checkInRewards;
  const sym = { insight: icon.insight, jade: icon.jade, fateLot: icon.seal };
  const close = () => send("dismissCheckIn");
  let line;
  if (result.reward.kind === "insight") line = `Day ${result.day}: +${result.reward.amount} Insight`;
  else if (result.reward.kind === "jade") line = `Day ${result.day}: +${result.reward.amount} Immortal Jade`;
  else line = `Day ${result.day}: ${result.reward.amount === 1 ? "a free Fate Lot" : `${result.reward.amount} free Fate Lots`}!`;
  return modal(h("div.stack.center",
    h("h2", "Daily Check-In"),
    h("div.checkin-days", rewards.map((r, i) => h("div.checkin-day", { class: i + 1 <= result.day ? "done" : "" },
      h("span", { class: r.kind }, sym[r.kind]), h("span.caption", String(i + 1))))),
    h("h3", line),
    result.reward.kind === "fateLot" ? button("Draw it now", () => { send("dismissCheckIn"); send("screen", { screen: "fateLots" }); }) : null,
    h("p.caption.secondary", "Missing a day never resets your progress."),
    button("Nice", close)), close);
}

function helpSheet(state) {
  const lines = state.run?.shop?.help || [];
  return modal(h("div.help", { dataset: { scroll: "help" } },
    h("h2", "How to play"),
    lines.map((l) => l.heading ? h("h3", l.heading) : l.note ? h("p.caption.secondary", l.note) : h("p", l.text))),
  () => setUI({ sheet: null }), { cls: "tall" });
}

// MARK: Sect Select

function pathSelectScreen(state) {
  const ps = state.pathSelect;
  const shuffle = app.ui.shuffle;
  const shown = shuffle ? ps.startable[shuffle.index % ps.startable.length] : null;
  const random = h("button.card.random-card", { onclick: pickRandomPath, disabled: !ps.startable.length || !!shuffle },
    h("div.card-sprite", shown ? character(shown.sprite, { pose: "idle_shop", size: 36 }) : null, !shuffle ? h("span.question", "?") : null),
    h("div.grow",
      h("div.bold", shuffle ? shown?.name : "Random Sect"),
      h("div.caption.secondary", ps.startable.length === 1 ? "Only 1 Sect is unlocked so far" : `Any of your ${ps.startable.length} unlocked Sects`)),
    h("span.big.insight", icon.dice));
  return h("div.screen",
    topBar("Choose a Sect"),
    h("div.scroll", { dataset: { scroll: "paths" } },
      random,
      ps.paths.map((p) => h("button.card", { class: p.unlocked && p.playable ? "" : "dim", onclick: () => openSect(p.id, null) },
        h("div.row",
          h("div.card-sprite", character(p.sprite, { pose: "idle_shop", size: 36 })),
          h("span.bold", p.name), h("div.spacer"),
          !p.unlocked ? h("span.caption.secondary", `${icon.lock} ${ps.bossesDefeated}/${p.unlockAfterBosses} Bosses`)
            : !p.playable ? h("span.caption.insight", `${icon.hourglass} Unlocked · coming in a later update`) : null),
        h("div.caption.accent", `Boosts ${cap(p.boostedType)} Items`),
        h("div.secondary.small", p.rule))),
      h("p.caption.secondary", "Sects unlock as you defeat Bosses, across all your Runs.")));
}

function pickRandomPath() {
  const ps = app.state.pathSelect;
  const seed = randomSeed();
  const picked = query("randomPath", { seed });
  if (!picked) return;
  const target = Math.max(0, ps.startable.findIndex((p) => p.id === picked));
  const steps = ps.startable.length > 1 ? 2 * ps.startable.length + target : 1;
  let step = 0;
  const next = () => {
    if (step < steps) {
      setUI({ shuffle: { index: step } });
      app.audio?.play("rotate");
      step += 1;
      setTimeout(next, 70 + step * 18);
    } else {
      setUI({ shuffle: { index: target } });
      setTimeout(() => { app.ui.shuffle = null; openSect(picked, seed); }, 250);
    }
  };
  next();
}

function openSect(pathID, randomSeed) {
  const data = query("sectSheet", { path: pathID, randomSeed });
  setUI({ sheet: { kind: "sect", path: pathID, randomSeed, data, chosen: data.randomCultivator, tab: "Info" } });
}

function refreshSect() {
  const sheet = app.ui.sheet;
  if (sheet?.kind === "sect") sheet.data = query("sectSheet", { path: sheet.path, randomSeed: sheet.randomSeed });
}

function sectSheet(sheet) {
  const d = sheet.data;
  const close = () => setUI({ sheet: null });
  const chosen = d.cultivators.find((c) => c.id === sheet.chosen);
  const lockLabel = () => h("p.secondary", `${icon.lock} Defeat ${d.path.unlockAfterBosses} Bosses to unlock · ${d.bossesDefeated}/${d.path.unlockAfterBosses}`);
  if (!chosen) {
    return modal(h("div.stack",
      h("div.row", h("button.icon-button", { onclick: close, "aria-label": "Back to Sect Select" }, icon.back), h("h2", `${d.path.name} Sect`), h("div.spacer"), insightLabel(d.insight)),
      h("p.caption.secondary", "Choose a Cultivator. Each starts a little differently and has their own Innate."),
      h("div.scroll.stack", { dataset: { scroll: "cultivators" } }, d.cultivators.map((c) => cultivatorCard(c, sheet))),
      !d.unlocked ? lockLabel() : null), close, { cls: "tall" });
  }
  const isRandomPick = sheet.randomSeed && chosen.id === d.randomCultivator;
  const tabs = ["Info", "Stats", "Skins"];
  let body;
  if (sheet.tab === "Info") body = pathInfoTab(d.info, d.path);
  else if (sheet.tab === "Stats") body = statsTab(chosen.stats);
  else body = skinsTab(chosen, sheet);
  let footer;
  if (!d.unlocked) footer = lockLabel();
  else if (!d.path.playable) footer = h("p.insight", `${icon.hourglass} Unlocked · coming in a later update`);
  else footer = button(`Begin Run as ${chosen.name}`, () => {
    app.ui.sheet = null;
    send("startRun", { path: d.path.id, cultivator: chosen.id, seed: isRandomPick ? sheet.randomSeed : randomSeed() });
  });
  return modal(h("div.stack.sect-details",
    h("div.row",
      h("button.icon-button", { onclick: () => setUI({ sheet: { ...sheet, chosen: null } }), "aria-label": `Back to the ${d.path.name} Cultivators` }, icon.back),
      character(chosen.sprite, { pose: "idle_shop", size: 72 }),
      h("div.grow",
        isRandomPick ? h("div.caption.bold.insight", `${icon.dice} Random pick`) : null,
        h("h2", chosen.name),
        h("div.bold.secondary.small", `${d.path.name} Sect`),
        h("div.caption.accent", `Boosts ${cap(d.path.boostedType)} Items`))),
    h("div.segmented", tabs.map((t) => h("button", { class: t === sheet.tab ? "on" : "", onclick: () => setUI({ sheet: { ...sheet, tab: t } }) }, t))),
    h("div.scroll", { dataset: { scroll: "sect-" + sheet.tab } }, body),
    footer), close, { cls: "tall" });
}

function cultivatorCard(c, sheet) {
  const card = h("div.card.cultivator-card", { class: c.picked ? "picked" : "", onclick: () => { if (c.owned) setUI({ sheet: { ...sheet, chosen: c.id, tab: "Info" } }); } },
    h("div.sprite-well", { style: { opacity: c.owned ? 1 : 0.6 } }, character(c.sprite, { pose: "idle_shop", size: 64 })),
    h("div.grow",
      h("div.bold.small", c.name),
      h("div.caption.secondary", c.flavor),
      h("div.caption.bold.accent", c.statLine),
      c.innate ? h("div.caption.insight", h("b", c.innate.name + ": "), c.innate.text) : null),
    c.owned ? h("span", { class: c.picked ? "accent big" : "secondary" }, c.picked ? "✔" : icon.chevron)
      : c.unlockCost != null ? h("button.pill.insight-fill", {
        disabled: sheet.data.insight < c.unlockCost,
        onclick: (e) => { e.stopPropagation(); send("buyCultivator", { cultivator: c.id }); refreshSect(); setUI({}); },
        "aria-label": `Buy ${c.name} for ${c.unlockCost} Insight`,
      }, `${icon.insight} ${c.unlockCost}`) : null);
  return card;
}

function pathInfoTab(info, path) {
  const section = (title, text) => h("div", h("h3", title), h("p.secondary.small", text));
  if (!info.tips) return section("Grid rule", info.rule);
  let example = null;
  if (info.example) {
    const size = Math.min(320 / info.example.columns, 240 / info.example.rows);
    const cooldown = info.example.cooldown ? Object.fromEntries(Object.entries(info.example.cooldown).map(([k, v]) => [Number(k), v])) : null;
    example = h("div", h("h3", "Example"),
      h("div.center-box", backpackView(info.example, size, { cooldown, glowing: new Set(info.example.glowing || []) })),
      h("p.caption.secondary", info.caption));
  }
  return h("div.stack",
    section("Grid rule", info.rule),
    section(info.boostedTitle, info.boostedText),
    example,
    h("div", h("h3", "Tips"), info.tips.map((t) => h("p.small", `${icon.sparkle} ${t}`))));
}

function statsTab(s) {
  const row = (title, value, sym, color) => h("div.stat-row", h("span", { style: { color } }, `${sym} ${title}`), h("div.spacer"), h("b", String(value)));
  const key = (c) => `${c[0]},${c[1]}`;
  const start = new Set(s.startingCells.map(key));
  const bt = s.breakthroughCells.map((cells) => new Set(cells.map(key)));
  const buy = new Set(s.buyableCells.map(key));
  const buyAfter = s.buyableAfterBreakthrough.map((cells) => new Set(cells.map(key)));
  const hues = ["rgb(115,242,115)", "rgb(191,153,255)", "rgb(255,102,217)"];
  const size = Math.min(300 / s.columns, 220 / s.rows);
  const grid = h("div.backpack", { style: { width: `${size * s.columns}px`, height: `${size * s.rows}px` } });
  for (let r = 0; r < s.rows; r++) for (let c = 0; c < s.columns; c++) {
    const k = `${c},${r}`;
    let color = "rgba(255,255,255,0.04)", plus = null;
    const b = bt.findIndex((set) => set.has(k));
    if (start.has(k)) color = "color-mix(in srgb, var(--accent) 55%, transparent)";
    else if (b >= 0) color = `color-mix(in srgb, ${hues[b % 3]} 45%, transparent)`;
    else if (buy.has(k)) {
      const a = buyAfter.findIndex((set) => set.has(k));
      plus = a >= 0 ? hues[a % 3] : "gray";
      color = `color-mix(in srgb, ${plus} 18%, transparent)`;
    }
    grid.append(h("div.cell", { style: { left: `${c * size + 1.5}px`, top: `${r * size + 1.5}px`, width: `${size - 3}px`, height: `${size - 3}px`, background: color } },
      plus ? h("span.cell-plus", { style: { color: plus } }, "+") : null));
  }
  const legend = (color, text, plus) => h("div.legend", h("span.swatch", { style: { background: color, color: plus || "" } }, plus ? "+" : ""), h("span.secondary", text));
  return h("div.stack",
    h("div.stack.tight",
      row("Max health", s.maxHealth, icon.heart, "#e33"),
      row("Spirit Stones", s.spiritStones, icon.stone, "var(--stone)"),
      row("Storage Ring slots", s.storageRingSlots, "◌", "white"),
      row("Free rerolls per Round", s.freeRerollsPerRound, icon.reroll, "white")),
    h("h3", "Backpack"),
    h("div.center-box", grid),
    h("div.legend-grid.caption",
      legend("color-mix(in srgb, var(--accent) 55%, transparent)", `Start: ${s.startingCells.length} cells`),
      s.breakthroughCells.map((cells, i) => legend(`color-mix(in srgb, ${hues[i % 3]} 45%, transparent)`, `Breakthrough ${i + 1}: +${cells.length}`)),
      s.buyableCells.length ? legend("rgba(128,128,128,0.18)", `Buy: +${s.buyableCells.length}`, "gray") : null));
}

function skinsTab(c, sheet) {
  const equippedDefault = c.sprite === c.defaultSprite;
  return h("div.stack",
    h("div.card.skin-card.dark", { class: equippedDefault ? "picked" : "" },
      h("div.sprite-well", character(c.defaultSprite, { pose: "idle_shop", size: 64 })),
      h("div.grow", h("div.bold.small", "Default look"), h("div.caption.bold.accent", c.name)),
      equippedDefault ? h("span.accent.big", "✔") : c.owned ? h("button.pill", { onclick: () => { send("equipSkin", { cultivator: c.id }); refreshSect(); setUI({}); } }, "Equip") : null),
    c.skins.map((s) => skinCard(s, () => { refreshSect(); setUI({}); }, "dark")));
}

function skinCard(s, after = () => {}, cls = "") {
  let action;
  if (s.equipped) action = h("span.accent.big", { title: "Equipped" }, "✔");
  else if (s.owned) {
    action = s.wearerOwned
      ? h("button.pill", { onclick: () => { send("equipSkin", { skin: s.id, cultivator: s.cultivator }); after(); } }, "Equip")
      : h("span.caption.secondary.narrow", `Equips once ${s.forName} joins you`);
  } else if (s.locked) {
    action = h("span.skin-lock.caption.secondary", `${icon.lock} Requires ${s.forName}`);
  } else {
    action = h("button.pill.jade-fill", { disabled: app.state.meta.jade < s.price, onclick: () => { send("buySkin", { skin: s.id }); after(); },
      "aria-label": `Buy ${s.name} for ${s.price} Immortal Jade` }, `${icon.jade} ${s.price}`);
  }
  return h("div.card.skin-card", { class: (s.equipped ? "picked " : "") + (s.locked ? "locked " : "") + cls },
    h("div.sprite-well", character(s.sprite, { pose: "idle_shop", size: 64 })),
    h("div.grow", h("div.bold.small", s.name), h("div.caption.bold.accent", `For ${s.forName}`), h("div.caption.secondary", s.flavor)),
    action);
}

// MARK: Collection Log

function collectionScreen(state) {
  const c = state.collection;
  const items = app.catalog.items;
  return h("div.screen",
    topBar("Collection Log", { trailing: insightLabel(c.insight) }),
    h("p.secondary.small", `Items discovered: ${c.discovered} of ${c.items.length}`),
    h("div.scroll", { dataset: { scroll: "collection" } },
      h("div.collection-grid", c.items.map((entry) => {
        const def = items[entry.id];
        const visible = entry.unlocked || entry.discovered;
        return h("button.collection-card", {
          style: { background: entry.unlocked ? `color-mix(in srgb, ${elementColor[def.element]} ${entry.discovered ? 75 : 30}%, transparent)` : "var(--panel)" },
          onclick: () => setUI({ sheet: { kind: "collectionItem", item: entry.id } }),
        },
        h("div.collection-icon", visible ? itemIcon(entry.id, 32) : icon.lock),
        h("div.collection-name", visible ? def.name : "???"),
        !entry.unlocked && def.unlockCost != null ? h("span.caption.bold.insight", `${icon.insight} ${def.unlockCost}`)
          : entry.inCollection ? h("span.caption", { style: { color: tierColor(Math.max(2, def.tier)) } }, stars(def.tier))
            : h("span.caption.secondary", "Not found yet"));
      })),
      h("h3", "Recipes"),
      h("p.caption.secondary", `Recipes discovered: ${c.recipesKnown} of ${c.recipes.length}. Place two different Items side by side to find them.`),
      h("div.stack.tight", c.recipes.map((r) => h("div.recipe-row", {
        onclick: () => { if (r.known) setUI({ sheet: { kind: "collectionItem", item: r.result } }); },
      }, h("span.yellow", r.known ? "✨" : "?"), h("span.small", `${r.names[0]} + ${r.names[1]}`), h("span.caption", "→"), h("b.small", r.names[2]))))));
}

function collectionDetail(id) {
  const def = app.catalog.items[id];
  const d = query("collectionDetail", { item: id });
  const close = () => setUI({ sheet: null });
  let unlock = null;
  if (!d.unlocked && d.cost != null) {
    unlock = d.lockedNote ? h("p.secondary", d.lockedNote) : h("div.stack",
      button(`Unlock for ${d.cost} Insight (you have ${d.insight})`, () => { app.ui.sheet = null; send("unlock", { item: id }); },
        { color: d.insight >= d.cost ? "rgba(191,153,255,0.8)" : "var(--panel)", disabled: d.insight < d.cost }),
      h("p.caption.secondary", "Unlocked Items can appear in the shop from your next Run."));
  }
  return modal(h("div.stack",
    h("div.row", itemIcon(id, 40), h("span", { style: { color: elementColor[def.element] } }, elementIcon[def.element]), h("h2", def.name),
      h("span", { style: { color: tierColor(Math.max(2, def.tier)) } }, stars(def.tier))),
    h("div.secondary.small", `${def.tierName} · ${cap(def.element)} · ${cap(def.type)}`),
    h("p.italic.secondary", def.flavor),
    def.rules.map((r) => h("p.small", "• " + r)),
    d.count ? h("p.caption.secondary", d.count) : null,
    d.sects ? h("p.caption.secondary", d.sects) : null,
    unlock), close);
}

// MARK: Wardrobe

function wardrobeScreen(state) {
  const w = state.wardrobe;
  return h("div.screen",
    topBar("Wardrobe", { trailing: jadeLabel(w.jade) }),
    h("p.caption.secondary", "Skins and themes change looks, never how anyone fights."),
    h("div.scroll.stack", { dataset: { scroll: "wardrobe" } },
      w.themes.length ? h("div.stack.tight", h("h3", "Backpack themes"), w.themes.map((t) => h("div.card.theme-card", { class: t.active ? "picked" : "" },
        h("div.swatches", t.colors.map((c) => h("span", { style: { background: `#${c}` } }))),
        h("span.bold.small", t.name), h("div.spacer"),
        t.active ? h("span.accent.big", { title: "In use" }, "✔")
          : t.owned ? h("button.pill", { onclick: () => send("selectTheme", { theme: t.id }) }, "Use")
            : t.price != null ? h("button.pill.jade-fill", { disabled: w.jade < t.price, onclick: () => send("buyTheme", { theme: t.id }) }, `${icon.jade} ${t.price}`) : null))) : null,
      w.sects.map((s) => h("div.stack.tight", h("h3", s.name), s.skins.map((skin) => skinCard(skin))))));
}

// MARK: Fate Lots

/// The last Fate Lots state with no draw on screen. It stays behind the animation, so the totals
/// do not give the prize away.
let beforeLot = null;

function fateLotScreen(current) {
  if (current.fateLotResult) startLotDraw();
  else beforeLot = { meta: current.meta, fateLots: current.fateLots };
  const state = current.fateLotResult && !lotDraw.revealed && beforeLot ? { ...current, ...beforeLot } : current;
  const f = state.fateLots;
  const free = state.meta.freeFateLots;
  return h("div.screen",
    topBar("Fate Lots", { trailing: [insightLabel(state.meta.insight), jadeLabel(state.meta.jade)] }),
    h("p.caption.secondary", f.rules),
    free > 0 ? h("p.bold.small.accent", `${icon.gift} ${free === 1 ? "You have a free Fate Lot: draw on any Sect." : `You have ${free} free Fate Lots: draw on any Sect.`}`) : null,
    h("div.scroll.stack", { dataset: { scroll: "fate" } }, f.sects.map((s) => h("div.card.stack.tight",
      h("h3", `${s.name} Sect`),
      h("div.row",
        s.cultivators.map((c) => h("div.sprite-well.small-well", { style: { opacity: c.owned ? 1 : 0.35 }, title: `${c.name}, ${c.owned ? "owned" : "not owned"}` },
          character(c.sprite, { pose: "idle_shop", size: 52 }))),
        h("div.spacer"),
        s.canDraw
          ? free > 0 ? h("button.pill.accent-fill", { onclick: () => send("drawFateLot", { path: s.id, seed: randomSeed() }) }, "Free")
            : h("button.pill.insight-fill", { disabled: state.meta.insight < f.price, onclick: () => send("drawFateLot", { path: s.id, seed: randomSeed() }) }, `${icon.insight} ${f.price}`)
          : h("span.secondary", { title: "Sect locked" }, icon.lock)),
      s.unlocked && s.untilPity != null
        ? h("p.caption.accent", s.untilPity === 1 ? "Your next draw gives a Cultivator." : `A Cultivator within ${s.untilPity} draws.`)
        : h("p.caption.secondary", `${icon.lock} Defeat ${s.unlockAfterBosses} Bosses to unlock · ${state.meta.bossesDefeated}/${s.unlockAfterBosses}`)))));
}

/// The draw on screen: when it began, and whether the prize shows yet. The page is rebuilt on
/// every render, so the animation picks up from `start`.
let lotDraw = null;
const LOT_DRAW_MS = 1950;

function revealLot(draw) {
  if (draw !== lotDraw || draw.revealed) return;
  clearTimeout(draw.timer);
  draw.revealed = true;
  app.audio?.play("boon");
  if (app.state.settings.haptics && navigator.vibrate) navigator.vibrate([10, 40, 10]);
  setUI({});
}

/// A cup of lots, shaken until one rises out of it. It shows nothing about the prize.
function lotDrawing(draw) {
  const cup = h("div.lot-cup",
    [0, 1, 2, 3, 4, 5, 6].map((i) => h(`div.lot${i === 3 ? ".drawn" : ""}`, { style: { left: `${41 + (i - 3) * 10}px`, bottom: `${46 + ((i * 5) % 3) * 5}px` } })),
    h("div.lot-cup-front", icon.seal));
  cup.style.setProperty("--elapsed", `${draw.start - performance.now()}ms`);
  return cup;
}

function startLotDraw() {
  if (lotDraw) return;
  const draw = { start: performance.now(), revealed: matchMedia("(prefers-reduced-motion: reduce)").matches };
  lotDraw = draw;
  if (draw.revealed) return;
  app.audio?.play("reroll");
  draw.timer = setTimeout(() => revealLot(draw), LOT_DRAW_MS);
}

function fateLotSheet(r) {
  const close = () => send("dismissFateLot");
  if (!lotDraw.revealed) {
    const skip = () => revealLot(lotDraw);
    return modal(h("div.stack.center", { onclick: skip }, h("h2", `${r.pathName} Fate Lot`), lotDrawing(lotDraw), h("p.caption.secondary", "Tap to skip")), skip);
  }
  let body;
  const dup = (jade) => (jade != null ? h("p.jade.small", `${icon.jade} Already yours: +${jade} Immortal Jade`) : null);
  if (r.kind === "cultivator") {
    body = [h("div.sprite-well.big-well", character(r.sprite, { pose: "idle_shop", size: 96 })),
      h("h3", r.duplicateJade == null ? `${r.name} joins you!` : r.name),
      r.byPity ? h("p.caption.secondary", "Your patience paid off.") : null, dup(r.duplicateJade)];
  } else if (r.kind === "skin") {
    body = [h("div.sprite-well.big-well", character(r.sprite, { pose: "idle_shop", size: 96 })),
      h("h3", r.duplicateJade == null ? `New Skin: ${r.name}!` : r.name), h("p.caption.accent", `For ${r.forName}`), dup(r.duplicateJade)];
  } else {
    body = [h("div.jade.huge", icon.jade), h("h3", `+${r.amount} Immortal Jade`)];
  }
  return modal(h("div.stack.center", h("h2", `${r.pathName} Fate Lot`), h("div.stack.center.lot-prize", body), button("Nice", close)), close);
}

// MARK: Settings

function settingsScreen(state) {
  const s = state.settings;
  const toggle = (title, sym, name) => h("label.toggle-row", h("span", `${sym} ${title}`), h("div.spacer"),
    h("input", { type: "checkbox", checked: s[name], onchange: (e) => send("setting", { name, value: e.target.checked }) }));
  return h("div.screen",
    topBar("Settings"),
    h("div.panel-group", toggle("Vibration", "📳", "haptics"), h("hr"), toggle("Sound effects", "🔊", "soundEffects"), h("hr"), toggle("Music", "🎵", "music")),
    button(`💡 Replay the tutorial`, () => send("replayTutorial"), { color: "var(--panel)" }),
    button(`🗑 Reset all progress`, () => setUI({ sheet: { kind: "confirmReset" } }), { color: "rgba(220,40,40,0.7)" }),
    h("p.caption.secondary", "Your progress is saved in this browser only. It is separate from the iPhone app."));
}

// MARK: Run

function runScreen(state) {
  const run = state.run;
  if (!run) return h("div");
  if (run.regionMap && !run.battle) { stopBattle(); return regionMapScreen(run); }
  if (run.battle) return battleScreen(run);
  stopBattle();
  switch (run.phase) {
    case "shop": case "pavilion": return roundScreen(run);
    case "breakthrough": return breakthroughScreen(run);
    case "encounter": return encounterScreen(run);
    case "victory": return victoryScreen(run);
    default: return summaryScreen(run);
  }
}

function fittedBackpack(pack, maxWidth, maxHeight) {
  const size = Math.min(maxWidth / pack.columns, maxHeight / pack.rows);
  return h("div.center-box", backpackView(pack, size));
}

function breakthroughScreen(run) {
  const b = run.breakthrough;
  return h("div.screen.centered",
    h("div.spacer"),
    h("div.huge.yellow", "✨"),
    h("h1", b.endless ? "Boss Defeated!" : "Breakthrough!"),
    h("p.secondary.center", b.endless ? "You are fully healed. Choose one Boon." : "Your Backpack grows and you are fully healed. Choose one Boon."),
    tutorialBanner(run.banner),
    b.boons.map((boon) => h("button.card", { onclick: () => send("chooseBoon", { boon: boon.id }) },
      h("div.row", h("span.bold", boon.name), h("div.spacer"), boon.path ? h("span.caption", { style: { color: "orange" } }, boon.path) : null),
      h("div.secondary.small", boon.text))),
    b.canCashOut ? h("button.link", { onclick: () => send("cashOut") }, "Cash Out instead") : null,
    h("div.spacer"));
}

function victoryScreen(run) {
  const v = run.victory;
  return h("div.screen.centered",
    h("div.spacer"),
    h("div.huge.yellow", icon.crown),
    h("h1.yellow", "Ascended!"),
    h("p.secondary", `You beat all ${app.catalog.rounds} Rounds.`),
    fittedBackpack(v.backpack, columnWidth() - 60, 300),
    button(`${icon.flag} Cash Out`, () => send("cashOut")),
    button(`${icon.infinity} Enter Endless`, () => send("continueEndless"), { color: "purple" }),
    h("p.caption.secondary.center", v.endlessOffer),
    h("div.spacer"));
}

function summaryScreen(run) {
  const s = run.summary;
  return h("div.screen.centered",
    h("h1", { class: s.won ? "yellow" : "red" }, s.won ? "Ascended!" : "Run Over"),
    h("p", s.subtitle),
    s.who ? h("p.bold.small.accent", s.who) : null,
    s.endNote ? h("p.secondary.center", s.endNote) : null,
    fittedBackpack(s.backpack, columnWidth() - 60, 280),
    s.boons ? h("p.caption", `Boons: ${s.boons}`) : null,
    s.rewards ? h("div.stack.tight.center",
      h("div.big.insight.bold", `${icon.insight} +${s.rewards.total} Insight`),
      h("p.caption.secondary", s.rewards.line),
      s.rewards.endless ? h("p.caption", { style: { color: "violet" } }, s.rewards.endless) : null) : null,
    h("p.caption.secondary", `Run seed ${run.seed}`),
    h("div.spacer"),
    button("Home", () => send("leaveRun")));
}

function encounterScreen(run) {
  const e = run.encounter;
  if (!e) return h("div");
  if (!app.ui.encounterInfo) app.ui.encounterInfo = { trail: [] };
  const info = app.ui.encounterInfo;
  return h("div.screen",
    h("div.scroll.stack.center", { dataset: { scroll: "encounter" } },
      h("div.scene-panel.stack.tight.center",
        h("div.huge", encounterIcon[e.kind] || "✨"),
        h("div.caption.bold.secondary", "Fortuitous Encounter"),
        h("h1", e.name),
        h("p.secondary.center", e.flavor)),
      tutorialBanner(run.banner),
      e.options.map((o) => h("div.encounter-option",
        // The Item at the side opens its info, even while the option is blocked.
        o.itemID ? h("button.card.encounter-item", {
          "aria-label": `What ${app.catalog.items[o.itemID].name} does`,
          onclick: () => { info.trail = [{ item: o.itemID, hidden: false }]; setUI({}); },
        }, itemIcon(o.itemID, 40), h("span.caption.bold.accent", `${icon.info} Info`)) : null,
        h("button.card.left", {
          class: (o.lethal ? "lethal " : "") + (o.blocked ? "dim" : ""), disabled: !!o.blocked,
          onclick: () => { info.trail = []; send("chooseEncounter", { index: o.index }); },
        },
        h("div.bold", o.title), h("div.secondary.small", o.detail),
        o.healthCost > 0 ? h("div.caption.bold.red", `💔 Costs ${o.healthCost} health`) : null,
        o.lethal ? h("div.caption.bold.red", `${icon.warn} This will kill you: the Run ends`) : null,
        o.blocked ? h("div.caption.bold.red", o.blocked) : null)))),
    h("div.scene-panel.row.bold.small", h("span.stone", `${icon.stone} ${run.spiritStones}`), h("div.spacer"), h("span.red", `${icon.heart} ${run.health}/${run.maxHealth}`)),
    info.trail.length ? itemInfo(run, null, info) : null);
}

// MARK: Region Map (GDD 14p)

let walkTimer = null;
function regionMapScreen(run) {
  const map = run.regionMap;
  const width = columnWidth() - 32, height = 260;
  const n = Math.max(1, map.nodes.length), margin = 32;
  const step = (width - margin * 2) / Math.max(1, n - 1);
  const points = map.nodes.map((_, i) => [margin + step * i, height * 0.55 + (i % 2 === 0 ? 34 : -34)]);
  const current = map.currentIndex;
  const finish = () => { clearTimeout(walkTimer); walkTimer = null; send("closeRegionMap"); };
  const svg = `<svg width="${width}" height="${height}"><polyline points="${points.map((p) => p.join(",")).join(" ")}" fill="none" stroke="var(--panel)" stroke-width="6" stroke-linecap="round" stroke-dasharray="2 10"/></svg>`;
  const field = h("div.map-field", { style: { width: `${width}px`, height: `${height}px` } });
  field.innerHTML = svg;
  const kinds = { fight: ["⚔", "var(--accent)"], encounter: ["✨", "purple"], boss: ["♛", "red"], rival: ["👥", "orange"] };
  map.nodes.forEach((node, i) => {
    const [sym, color] = kinds[node.kind];
    const size = node.kind === "boss" ? 50 : 40;
    field.append(h("div.map-node", {
      class: (node.cleared ? "cleared " : "") + (node.current ? "current" : ""),
      style: { left: `${points[i][0] - size / 2}px`, top: `${points[i][1] - size / 2}px`, width: `${size}px`, height: `${size}px`,
        background: node.cleared ? "var(--panel)" : `color-mix(in srgb, ${color} ${node.current ? 90 : 55}%, transparent)`, fontSize: `${size * 0.42}px` },
      title: `${node.kind}, Round ${node.round}${node.cleared ? ", cleared" : ""}`,
    }, sym, node.cleared ? h("span.map-check", "✔") : null));
  });
  if (map.breakthroughAfterBoss && points.length) {
    const last = points[points.length - 1];
    field.append(h("div.map-label", { style: { left: `${Math.min(last[0], width - 50) - 45}px`, top: `${last[1] - 54}px` } }, "⬆ Breakthrough"));
  }
  const to = points[current] || [0, 0];
  const from = current > 0 ? points[current - 1] : [-20, to[1]];
  const walker = h("div.map-walker", character(run.cultivatorSprite, { pose: "idle", size: 52 }));
  const place = (t) => {
    const hop = Math.abs(Math.sin(t * Math.PI * 4) * 6);
    walker.style.left = `${from[0] + (to[0] - from[0]) * t - 26}px`;
    walker.style.top = `${from[1] + (to[1] - from[1]) * t - 44 - hop - 26}px`;
  };
  field.append(walker);
  if (map.walking) {
    place(0);
    const started = performance.now();
    const animate = (now) => {
      if (!walker.isConnected) return;
      const raw = Math.min(1, (now - started) / 1500);
      place(raw < 0.5 ? 2 * raw * raw : 1 - Math.pow(-2 * raw + 2, 2) / 2);
      if (raw < 1) requestAnimationFrame(animate);
    };
    requestAnimationFrame(animate);
    clearTimeout(walkTimer);
    walkTimer = setTimeout(finish, 2100);
  } else place(1);
  const captions = { fight: "Next: a fight.", encounter: "Next: a Fortuitous Encounter.", boss: "Next: the Region's Boss.", rival: "Next: your Rival, another Cultivator of your Sect." };
  const next = map.nodes[current];
  return h("div.screen.centered.map-screen", { onclick: map.walking ? finish : null },
    h("div.spacer"),
    h("h2", map.regionName),
    h("p.secondary.small", run.isEndless ? `Endless · Round ${run.round}` : `Round ${run.round} / ${app.catalog.rounds}`),
    field,
    next ? h("p.secondary.center", captions[next.kind]) : null,
    map.walking ? h("p.caption.secondary", "Tap anywhere to continue") : h("div.narrow-button", button("Close", finish, { color: "var(--panel)" })),
    h("div.spacer"));
}
