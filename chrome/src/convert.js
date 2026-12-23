// What a piece of selected text converts to. Pure: no Chrome APIs, tested by chrome/test.mjs.
export const DEFAULT_CURRENCIES = ["USD", "EUR", "UAH"];
/** Length units the user can turn off in the popup → how they are asked for. */
export const LENGTHS = { mm: "mm", cm: "cm", m: "m", in: "in 1/16", ft: "ft in 1/16" };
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
  W: ["hp"], kW: ["hp"], hp: ["kW"], MW: ["hp"],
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

/** { source, rows: [{ text }], currency } or null when there is nothing to offer. */
export function convert(raw, engine, currencies = DEFAULT_CURRENCIES, lengths = Object.keys(LENGTHS)) {
  const s = normalize(raw);
  if (!s) return null;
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
  const choice = LENGTHS[id] || id === "yd";   // miles and km are not in the popup: always automatic
  if (choice) targets = targets.filter((t) => lengths.includes(t.split(" ")[0]));
  for (const t of targets) add(t);
  // None of the chosen units is a usual one for this source (only "m" for 3/4″): show them anyway.
  if (choice && rows.length === start) for (const u of Object.keys(LENGTHS)) if (u !== id && lengths.includes(u)) add(LENGTHS[u], true);
  return rows.length ? { source: s, rows, currency } : null;
}
