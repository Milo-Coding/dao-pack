// A tiny DOM builder and the icon set (the iOS app's SF Symbols, as text glyphs).

/// h("div.card.big", { onclick }, child, [children], null) builds an element.
export function h(spec, props, ...children) {
  if (props == null || typeof props !== "object" || props instanceof Node || Array.isArray(props)) {
    children.unshift(props);
    props = {};
  }
  const [head, id] = spec.split("#");
  const [tag, ...classes] = head.split(".");
  const el = document.createElement(tag || "div");
  if (id) el.id = id;
  if (classes.length) el.className = classes.join(" ");
  for (const [key, value] of Object.entries(props)) {
    if (value == null || value === false) continue;
    if (key === "class") el.className += (el.className ? " " : "") + value;
    else if (key === "style" && typeof value === "object") Object.assign(el.style, value);
    else if (key.startsWith("on")) el.addEventListener(key.slice(2), value);
    else if (key === "dataset") Object.assign(el.dataset, value);
    else if (key in el && key !== "list") el[key] = value;
    else el.setAttribute(key, value === true ? "" : value);
  }
  append(el, children);
  return el;
}

function append(el, children) {
  for (const child of children) {
    if (child == null || child === false) continue;
    if (Array.isArray(child)) append(el, child);
    else el.append(child instanceof Node ? child : document.createTextNode(String(child)));
  }
}

export const icon = {
  insight: "✦", jade: "❖", stone: "◆", heart: "♥", gear: "⚙", back: "‹", home: "⌂", map: "🗺", help: "?",
  lock: "🔒", check: "✓", chevron: "›", dice: "🎲", gift: "🎁", seal: "㊞", book: "📖", shirt: "👘",
  plus: "+", info: "ⓘ", close: "✕", reroll: "⟳", flag: "⚑", sparkles: "✨", fight: "⚔", infinity: "∞",
  crown: "♛", bulb: "💡", warn: "⚠", hourglass: "⌛", person2: "👥", sparkle: "✧", hand: "☝",
  uturn: "↷", columns: "🏛", tray: "📥", question: "?", arrowUp: "⬆",
};

export const elementIcon = { fire: "🔥", water: "💧", wood: "🍃", metal: "⬢", earth: "⛰", lightning: "⚡" };
export const elementColor = {
  fire: "rgb(219,77,61)", water: "rgb(56,128,219)", wood: "rgb(69,168,89)",
  metal: "rgb(140,148,163)", earth: "rgb(179,135,77)", lightning: "rgb(148,97,219)",
};
export const typeIcon = { weapon: "🗡", charm: "🧿", pill: "💊", beast: "🐾", flag: "🚩", scroll: "📜" };
export const encounterIcon = { gift: "🎁", spring: "💧", tomb: "🏛", library: "📚", gamble: "🎲" };

/// Mortal, Spirit, Earth, Heaven, Saint, Immortal frame colors (GDD 14k).
export function tierColor(tier) {
  return ["rgba(255,255,255,0.35)", "rgb(115,217,255)", "rgb(255,209,77)", "rgb(184,140,255)", "rgb(255,107,89)", "rgb(255,242,217)"][Math.min(5, Math.max(0, tier - 1))];
}
export const stars = (tier) => "★".repeat(tier);
export const cap = (s) => (s ? s[0].toUpperCase() + s.slice(1) : "");

export function hexColor(hex) { return `#${hex}`; }
