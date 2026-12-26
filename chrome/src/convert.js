// What a piece of selected text converts to. Pure: no Chrome APIs, tested by chrome/test.mjs.
export const DEFAULT_CURRENCIES = ["USD", "EUR", "UAH"];
/** Length units the user can turn off in the popup → how they are asked for. */
export const LENGTHS = { mm: "mm", cm: "cm", m: "m", in: "in 1/16", ft: "ft in 1/16" };
/** The same for weights. */
export const WEIGHTS = { kg: "kg", g: "g", lb: "lb", oz: "oz" };
const MAX_LENGTH = 60, MAX_ROWS = 5;

// Targets for each source unit, best first. Units that are not here are not offered (time, data, angles…).
const TARGETS = {
  mm: ["in 1/16", "cm", "m"], cm: ["in 1/16", "ft in 1/16", "m"], dm: ["in 1/16", "cm"], m: ["ft in 1/16", "cm", "yd"], km: ["mi", "m"],
  in: ["mm", "cm", "m"], ft: ["m", "cm", "mm", "in 1/16"], yd: ["m", "ft"], mi: ["km", "m"], nmi: ["km", "mi"],
  "cm²": ["in²", "m²"], "m²": ["ft²", "acre"], "km²": ["mi²", "ha"], ha: ["acre", "m²"], "сотка": ["m²", "acre"],
  "ft²": ["m²"], "in²": ["cm²"], "yd²": ["m²"], acre: ["ha", "m²"], "mi²": ["km²"],
  ml: ["fl oz", "cup"], cl: ["ml", "fl oz"], l: ["gal", "qt", "fl oz"], "m³": ["ft³", "l", "gal"], "cm³": ["ml", "in³"],
  "ft³": ["m³", "l"], "in³": ["cm³"], "yd³": ["m³"], gal: ["l"], qt: ["l", "ml"], pt: ["l", "ml"], cup: ["ml"], "fl oz": ["ml"], tbsp: ["ml"], tsp: ["ml"], bbl: ["l", "gal"],
  mg: ["g"], g: ["oz", "lb"], kg: ["lb", "lb oz"], t: ["lb", "kg"], lb: ["kg", "g"], oz: ["g", "kg"], st: ["kg", "lb"], ct: ["g"],
  "°C": ["°F"], "°F": ["°C"], K: ["°C", "°F"],
  "m/s": ["km/h", "mph"], "km/h": ["mph", "m/s"], mph: ["km/h", "m/s"], kn: ["km/h", "mph"], "ft/s": ["m/s", "km/h"], "km/s": ["km/h"],
  J: ["cal"], kJ: ["kcal"], cal: ["J"], kcal: ["kJ"], kWh: ["BTU", "kJ"], BTU: ["kWh", "kJ"],
  W: ["hp"], kW: ["hp"], hp: ["kW"], MW: ["hp"], "BTU/h": ["W", "kW"], PS: ["kW", "hp"],
  Pa: ["psi"], kPa: ["psi", "bar"], MPa: ["psi", "bar"], bar: ["psi", "atm"], atm: ["bar", "psi"], psi: ["bar", "kPa"], mmHg: ["kPa"],
  "l/min": ["gpm"], "l/s": ["gpm"], "m³/h": ["gpm", "cfm"], gpm: ["l/min"], cfm: ["m³/h"],
  "km/l": ["mpg", "l/100km"], "l/100km": ["mpg"], mpg: ["l/100km"], "mpg uk": ["l/100km"],
};

/** Page text → an expression the engine reads. null: certainly not for a calculator. */
export function normalize(raw) {
  let s = String(raw).trim();
  if (!s || s.length > MAX_LENGTH || /[\n\r]/.test(s) || !/[\p{Nd}½¼¾⅓⅔⅛⅜⅝⅞]/u.test(s)) return null;
  s = s.replace(/[\u00a0\u2007\u2009\u200a\u202f]/g, " ").replace(/[\u200b-\u200f\u2060\ufeff]/g, "")
    .replace(/[’‘′]/g, "'").replace(/''/g, '"').replace(/[”“″]/g, '"')
    .replace(/^[\s,;:!?«»]+|[\s.,;:!?«»]+$/g, "");
  s = s.replace(/^\p{L}[^\d:]{0,20}:\s*/u, "");   // "Price: $20"
  if (s.startsWith("(") && s.endsWith(")") && !/[()]/.test(s.slice(1, -1))) s = s.slice(1, -1).trim();
  if (s.startsWith('"') && !/\d"/.test(s)) s = s.slice(1);
  // Drawings: 5'-10 1/2" and 10'1/2" (ten feet and half an inch).
  s = s.replace(/(\d)'\s*-\s*(?=\d)/g, "$1' ").replace(/(\d)'\s*(?=\d+\/\d+\s*")/g, "$1' 0 ").replace(/(\d)'\s*(?=[½¼¾⅓⅔⅛⅜⅝⅞]\s*")/g, "$1' 0");
  if (/[=#]|\/\//.test(s)) return null;
  // Ranges, phone and part numbers, dates: 10-12, $10–$20, 555-1234, 2026-12-23.
  if (/[\p{L}\d%°"'$€£₴¥]\s*[–—]\s*[$€£₴¥]?\d/u.test(s) || /[\p{L}\d%°"'$€£₴¥]-[$€£₴¥]?\d/u.test(s)) return null;
  // 3D, 4K, 5G, 1990s, B2B: names, not quantities.
  if (/^\d+[DKGBbds]$/.test(s)) return null;
  return s;
}

/** Arithmetic worth an answer; not 1/2, 24/7, 12/23/2026 or 1920x1080. */
function isMath(s) {
  if (/^[\d.,]+\s*[x×х]\s*[\d.,]+$/i.test(s)) return false;
  return /[\d)%$€£₴¥\p{L}°²³'"½¼¾]\s*[+*×÷^−-]\s*[$€£₴¥]?[\d(.√]/u.test(s) || /\d\s*%\s*\p{L}+\s*\d/u.test(s) || /[()]/.test(s) && /\//.test(s) || /\d\s+\/\s+\d/.test(s);
}

const NUM = /^[\d.,\s\/½¼¾⅓⅔⅛⅜⅝⅞]+$/, NUM_UNIT = /^[\d.,\s\/½¼¾⅓⅔⅛⅜⅝⅞]+(\p{L}+\.?|["'])$/u;

/** Sizes of a thing, not a product: 42*27.5*71 Inch, 42"D x 27.5"W x 71"H, 8.5 x 11 in. → [{ text, unit }] or null. */
function sides(s, engine) {
  const parts = s.replace(/\s*\([^()\d]*\)$/, "").split(/\s*[x×х*]\s*/i)
    .map((p) => p.replace(/(?<=[\d"'\s.]|\p{L}\s)\s*\(?(?:[LWHD]|length|width|height|depth|long|wide|high|tall|deep)\)?\.?$/iu, "").trim());
  if (parts.length < 2 || parts.length > 3 || parts.some((p) => !/^[\d.½¼¾⅓⅔⅛⅜⅝⅞]/.test(p))) return null;
  const bare = parts.filter((p) => NUM.test(p)).length;
  // One unit for all the sides, usually after the last one.
  const unit = bare ? parts.map((p) => NUM_UNIT.exec(p)?.[1]).find(Boolean) : "";
  if (unit === undefined) return null;
  const list = parts.map((p) => {
    const text = NUM.test(p) ? `${p} ${unit}` : p, v = engine.evaluateOne(text).value;
    return v?.unit?.dim === "length" && v.num > 0 ? { text, unit: v.unit.id } : null;
  });
  // 5 * 3 in may also be five pieces of 3 in.
  return list.every(Boolean) ? { list, product: parts.length === 2 && bare === 1 && s.includes("*") } : null;
}

function convertSides({ list, product }, s, engine, lengths) {
  const id = list[0].unit, rows = [];
  const add = (t, any) => {
    const r = list.map((p) => engine.evaluateOne(`(${p.text}) in ${t}`));
    if (rows.length >= 3 || r.some((x) => !x.value || !x.display || x.value.num >= 1e6 || x.value.num < (any ? 0.005 : 0.1))) return;
    // "1,066.8 × 698.5 × 1,803.4 mm": a unit written as a word is said once.
    const tail = / \p{L}+$/u.exec(r[0].display)?.[0], once = tail && r.every((x) => x.display.endsWith(tail));
    rows.push({ text: once ? r.map((x) => x.display.slice(0, -tail.length)).join(" × ") + tail : r.map((x) => x.display).join(" × ") });
  };
  const choice = LENGTHS[id] || id === "yd";
  for (const t of TARGETS[id] || []) if (!choice || lengths.includes(t.split(" ")[0])) add(t);
  if (choice && !rows.length) for (const u of Object.keys(LENGTHS)) if (u !== id && lengths.includes(u)) add(LENGTHS[u], true);
  if (product) {
    const r = engine.evaluateOne(s);
    if (r.value && r.display) rows.push({ text: r.display });
  } else {
    // Area or volume, metric and imperial; the smaller unit for small things.
    const all = list.map((p) => `(${p.text})`).join(" * ");
    for (const pair of list.length === 3 ? [["m³", "l"], ["ft³", "in³"]] : [["m²", "cm²"], ["ft²", "in²"]]) {
      const r = pair.map((u) => engine.evaluateOne(`(${all}) in ${u}`)).find((x) => x.value && x.display && x.value.num >= 0.1);
      if (r) rows.push({ text: r.display });
    }
  }
  return rows.length ? { source: s, rows, currency: false } : null;
}

const AMOUNT = "(?:\\d{1,3}(?:[ ,.'\u00a0\u202f]\\d{3})+(?!\\d)(?:[.,]\\d{1,2}(?!\\d))?|\\d{1,3}(?:,\\d{3})+\\d{2}(?!\\d)|\\d+(?:[.,]\\d{1,2}(?!\\d))?)";
const MONEY = "(?:[A-Z]{0,2}\\p{Sc}|(?<!\\p{L})(?:[A-Z]{3}|грн|zł|Kč|kr|lei|руб)(?!\\p{L}))";
const PRICE = new RegExp(`${MONEY}\\s*${AMOUNT}|${AMOUNT}\\s*${MONEY}`, "gu");
const SAVED = /(?:save|saving|savings|discount|coupon|экономия|экономите|скидка|выгода|економія|знижка|ahorras?|ahorro|descuento|économi\p{L}*|remise)[\s:]*$/iu;

/** The old and the new price selected together: "Was $1,200 Now $1,000" → the discount. The higher one is the old one. */
function discount(raw, engine) {
  const s = String(raw).replace(/[\u200b-\u200f\u2060\ufeff]/g, ""), prices = [];
  if (s.length > 200) return null;
  for (const m of s.matchAll(PRICE)) {
    const before = s.slice(0, m.index), end = m.index + m[0].length, after = s.slice(end);
    // Not a price of the thing: "save $200", "$5 off", "$1.25/oz", "$50 per month".
    if (SAVED.test(before) || /^\s*(?:off\b|\/\s*\p{L}|per\b)/iu.test(after)) continue;
    // Shops draw cents as small digits without a point, "$1,00000", next to a hidden "$1,000.00".
    const text = m[0].replace(/(,\d{3})(\d{2})(?!\d)/, "$1.$2"), digits = text.replace(/\D/g, "");
    if (prices.some((p) => p.digits === digits)) continue;
    const v = engine.evaluateOne(text).value;
    if (v?.unit?.dim !== "currency" || !(v.num > 0)) return null;
    prices.push({ text, digits, num: v.num, id: v.unit.id, start: m.index, end });
  }
  if (prices.length !== 2) return null;
  const [a, b] = prices, between = s.slice(a.end, b.start);
  // $10–$20 and "from $10 to $20" are ranges, $20 + $5 is a sum.
  if (a.id !== b.id || a.num === b.num || /^\s*[-–—~\/]\s*$|[+*×÷=]|^\s*(?:to|or|до|или|або|hasta|a|o|à|ou)\s*$/iu.test(between)) return null;
  const [old, now] = a.num > b.num ? [a, b] : [b, a], part = now.num / old.num;
  if (part < 0.05) return null;   // $1,200 and $50 are hardly the same thing
  const pct = engine.evaluateOne(`${part * 100} - 100`).display, saved = engine.evaluateOne(`(${now.text}) - (${old.text})`).display;
  return pct && saved ? { source: s.trim(), rows: [{ text: `${pct}%`, label: "off" }, { text: saved, label: "save" }], currency: false } : null;
}

/** { source, rows: [{ text }], currency } or null when there is nothing to offer. */
export function convert(raw, engine, currencies = DEFAULT_CURRENCIES, lengths = Object.keys(LENGTHS), weights = Object.keys(WEIGHTS)) {
  const off = discount(raw, engine);
  if (off) return off;
  const s = normalize(raw);
  if (!s) return null;
  const size = sides(s, engine);
  if (size) return convertSides(size, s, engine, lengths);
  const { value: v, display } = engine.evaluateOne(s);
  if (!v || !display || v.kind !== "plain" || !Number.isFinite(v.num)) return null;
  const math = isMath(s);
  if (!v.unit || v.isPercent) return math ? { source: s, rows: [{ text: display }], currency: false } : null;
  const id = v.unit.id, currency = v.unit.dim === "currency";
  let targets = currency ? currencies.filter((c) => c !== id) : TARGETS[id];
  if (!targets) return null;
  const rows = math ? [{ text: display }] : [], start = rows.length;
  const add = (t, any) => {
    if (rows.length >= MAX_ROWS) return;
    const r = engine.evaluateOne(`(${s}) in ${t}`);
    if (!r.value || !r.display) return;
    // Skip answers that say nothing: 0 km, 0.01 m, 5,000,000 mm.
    const n = Math.abs(r.value.num);
    if (any ? n < 0.005 : !currency && v.unit.dim !== "temperature" && v.num !== 0 && (n < 0.1 || n >= 1e6)) return;
    if (rows.some((x) => x.text === r.display)) return;
    rows.push({ text: r.display });
  };
  // Units that follow the choice in the popup; miles, km, mg and carats are always automatic.
  const [table, chosen] = LENGTHS[id] || id === "yd" ? [LENGTHS, lengths] : WEIGHTS[id] || id === "t" || id === "st" ? [WEIGHTS, weights] : [];
  if (table) targets = targets.filter((t) => chosen.includes(t.split(" ")[0]));
  for (const t of targets) add(t);
  // None of the chosen units is a usual one for this source (only "m" for 3/4″): show them anyway.
  if (table && rows.length === start) for (const u of Object.keys(table)) if (u !== id && chosen.includes(u)) add(table[u], true);
  return rows.length ? { source: s, rows, currency } : null;
}
