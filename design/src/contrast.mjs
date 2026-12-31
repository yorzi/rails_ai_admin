const lum = (hex) => { const [r, g, b] = [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16) / 255).map((c) => (c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4)); return 0.2126 * r + 0.7152 * g + 0.0722 * b; };
export const ratio = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((m, n) => n - m); return (x + 0.05) / (y + 0.05); };
const list = [
  ...["bg", "panel", "subtle", "accent"].flatMap((bg) => [["text", bg, 4.5], ["muted", bg, 4.5], ["brand", bg, 4.5]]),
  ["on-brand", "brand", 4.5], ["on-danger", "danger", 4.5],
  ["proposed", "proposed-bg", 4.5], ["proposed", "panel", 4.5], ["proposed", "accent", 4.5], ["muted", "proposed-bg", 4.5],
  ...["running", "success", "warning", "danger"].flatMap((fg) => [[fg, "panel", 4.5], [fg, "accent", 4.5]]),
  ["danger", "danger-bg", 4.5], ["text", "danger-bg", 4.5],
  ["proposed-line", "panel", 3], ["proposed-line", "bg", 3], ["control-line", "panel", 3], ["control-line", "bg", 3], ["control-line", "subtle", 3],
  ["focus", "panel", 3], ["focus", "bg", 3],
];
export const pairs = (tokens) => list.map(([fg, bg, min]) => ({ fg, bg, min, light: ratio(tokens.color[fg].light, tokens.color[bg].light), dark: ratio(tokens.color[fg].dark, tokens.color[bg].dark) }));
