// How the page fits the window (GDD 14af, M51b): a phone column, or two columns side by side
// when the window has room for both. The CSS follows the "wide" class set here, so the two
// never disagree about which layout is showing.

const WIDE_WIDTH = 900, WIDE_HEIGHT = 520;

export const isWide = () => innerWidth >= WIDE_WIDTH && innerHeight >= WIDE_HEIGHT;

/// The width of the column that menus, sheets and phone screens are drawn in.
export function columnWidth() {
  if (isWide()) return 640;
  return Math.min(innerWidth, innerWidth >= 700 ? 600 : 480);
}

export function applyViewport() {
  document.body.classList.toggle("wide", isWide());
  document.documentElement.style.setProperty("--column", `${columnWidth()}px`);
}
