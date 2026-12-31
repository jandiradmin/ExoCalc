// ───────────────────────── Google Sheets ─────────────────────────
// Formulas =EXOCALC(…) and the ExoCalc menu. Everything above this line is the ExoCalc engine
// (windows/src/datetime.js, data.js, engine.js), copied in by sheets/build.mjs.

const EXO_RATES_KEY = "exocalc:rates:v1";
const EXO_RATES_TTL = 4 * 3600;   // seconds, like the apps
let exoEngine_ = null;

const EXO_UI = {
  menuHelp: ["Справка", "Help", "Довідка", "Ayuda", "Aide"],
  menuRefresh: ["Обновить курсы и пересчитать", "Refresh rates and recalculate", "Оновити курси й перерахувати", "Actualizar tipos y recalcular", "Actualiser les taux et recalculer"],
  menuInsertExamples: ["Вставить примеры на новый лист", "Insert examples on a new sheet", "Вставити приклади на новий аркуш", "Insertar ejemplos en una hoja nueva", "Insérer des exemples dans une nouvelle feuille"],
  refreshed: ["Курсы обновлены: {0}", "Rates updated: {0}", "Курси оновлено: {0}", "Tipos actualizados: {0}", "Taux actualisés : {0}"],
  refreshFailed: ["Не удалось обновить курсы", "Couldn't refresh rates", "Не вдалося оновити курси", "No se pudieron actualizar los tipos", "Impossible d’actualiser les taux"],
  examplesSheet: ["ExoCalc — примеры", "ExoCalc — examples", "ExoCalc — приклади", "ExoCalc — ejemplos", "ExoCalc — exemples"],
  colText: ["Текст", "Text", "Текст", "Texto", "Texte"],
  colFormula: ["Формула", "Formula", "Формула", "Fórmula", "Formule"],
  colResult: ["Результат", "Result", "Результат", "Resultado", "Résultat"],
};
function exoUi_(key, arg) {
  const row = EXO_UI[key];
  const s = row[{ ru: 0, en: 1, uk: 2, es: 3, fr: 4 }[L10n.lang] ?? 1];
  return arg === undefined ? s : s.split("{0}").join(String(arg));
}

function exoSpreadsheet_() {
  try { return SpreadsheetApp.getActive(); } catch (e) { return null; }
}

/** Language and number format from the spreadsheet's locale (File → Settings). */
function exoSetup_(engine) {
  const ss = exoSpreadsheet_();
  let locale = "";
  try { locale = (ss && ss.getSpreadsheetLocale()) || ""; } catch (e) { /* no access */ }
  const tag = locale.replace("_", "-") || "en-US";
  L10n.lang = resolveLang(tag.slice(0, 2), [tag]);
  let comma = false;
  try { comma = new Intl.NumberFormat(tag).format(1.5).indexOf(",") >= 0; } catch (e) { /* unknown locale */ }
  engine.settings = { decimalSeparator: comma ? "," : ".", groupingSeparator: comma ? " " : ",", decimals: 2, trimZeros: true,
    dateFormat: /^en-US/.test(tag) ? "mdy" : "dmy" };
  try { engine.timeZone = (ss && ss.getSpreadsheetTimeZone()) || Session.getScriptTimeZone(); } catch (e) { engine.timeZone = "UTC"; }
}

/** Rates from the cache (shared by all users of the script for 4 hours), otherwise from the internet. */
function exoRates_(force) {
  const store = new RateStore();
  const cache = CacheService.getScriptCache();
  const hit = force ? null : cache.get(EXO_RATES_KEY);
  if (hit) {
    try { store.load(JSON.parse(hit)); return store; } catch (e) { /* broken cache: fetch again */ }
  }
  const answers = UrlFetchApp.fetchAll(RateStore.sources().map((url) => ({
    url, muteHttpExceptions: true, headers: { "User-Agent": "ExoCalc-Sheets" },
  }))).map((r) => {
    try { return r.getResponseCode() === 200 ? JSON.parse(r.getContentText()) : null; } catch (e) { return null; }
  });
  if (store.ingest(answers[0], answers[1], answers[2], answers[3])) {
    try { cache.put(EXO_RATES_KEY, JSON.stringify(store.toJSON()), EXO_RATES_TTL); } catch (e) { /* too big or no cache */ }
  }
  return store;
}

function exoEngine_get_() {
  if (!exoEngine_) {
    exoEngine_ = new Engine(exoRates_(false));
    exoSetup_(exoEngine_);
  }
  return exoEngine_;
}

/** A cell's value as the text of an expression. */
function exoText_(x) {
  if (x === null || x === undefined) return "";
  if (x instanceof Date) return Utilities.formatDate(x, exoEngine_get_().timeZone || "UTC", "dd.MM.yyyy");
  return String(x).trim();
}

/** What goes back into the cell: a number when there is one, a date as a date, the rest as text. */
function exoCell_(r) {
  if (r.error) throw new Error(r.error);
  const v = r.value;
  if (!v) return "";
  if (v.kind === "date") {
    const ymd = civilFromDays(v.num);
    return new Date(Date.UTC(ymd[0], ymd[1] - 1, ymd[2], 12));
  }
  if (v.kind === "clock" || v.kind === "geo" || v.format !== "dec" || !isFinite(v.num)) return r.display;
  // 12 significant digits: no float noise like 999.9999999999999
  const x = Number((v.isPercent ? v.num / 100 : v.num).toPrecision(12));
  return Object.is(x, -0) ? 0 : x;
}

/** Applies f to one value or to every cell of a range. */
function exoMap_(x, f) {
  if (Array.isArray(x)) return x.map((row) => (Array.isArray(row) ? row : [row]).map((c) => (exoText_(c) === "" ? "" : f(exoText_(c)))));
  return f(exoText_(x));
}

/**
 * Calculates text the way ExoCalc does: currencies, units, percentages, dates and time.
 * Returns a number (in the unit of the result), a date, or text for times.
 *
 * @param {"133888 RMB in $"} text Expression, a cell or a range, e.g. "20% of 1500", "100 km in miles", A2 & " in uah".
 * @return The result.
 * @customfunction
 */
function EXOCALC(text) {
  const e = exoEngine_get_();
  return exoMap_(text, (t) => exoCell_(e.evaluateOne(t)));
}

/**
 * Like EXOCALC, but the result as text with its unit: "20,064.13 USD".
 *
 * @param {"100 eur in uah"} text Expression, a cell or a range.
 * @return The result as text.
 * @customfunction
 */
function EXOCALC_TEXT(text) {
  const e = exoEngine_get_();
  return exoMap_(text, (t) => {
    const r = e.evaluateOne(t);
    if (r.error) throw new Error(r.error);
    return r.display || "";
  });
}

/**
 * The unit or currency code of the result: "USD", "km", "°C" (empty for a plain number).
 *
 * @param {"133888元 in $"} text Expression, a cell or a range.
 * @return The unit of the result.
 * @customfunction
 */
function EXOCALC_UNIT(text) {
  const e = exoEngine_get_();
  return exoMap_(text, (t) => {
    const r = e.evaluateOne(t);
    if (r.error) throw new Error(r.error);
    return r.value && r.value.unit ? r.value.unit.id : "";
  });
}

/**
 * Converts an amount from one unit or currency to another: =EXOCALC_CONVERT(A2; "RMB"; "USD").
 *
 * @param {100} amount Number, a cell or a range.
 * @param {"RMB"} from Currency code or unit: "CNY", "EUR", "km", "°F".
 * @param {"USD"} to Currency code or unit.
 * @return The converted amount.
 * @customfunction
 */
function EXOCALC_CONVERT(amount, from, to) {
  const e = exoEngine_get_();
  const a = String(from).trim(), b = String(to).trim();
  return exoMap_(amount, (t) => exoCell_(e.evaluateOne(t + " " + a + " in " + b)));
}

/**
 * Calculates a column of lines like an ExoCalc sheet: variables (price = 1250), "prev", "sum" / "итого".
 *
 * @param {A2:A20} lines Range with one expression per cell.
 * @return One result per line.
 * @customfunction
 */
function EXOCALC_LINES(lines) {
  const e = exoEngine_get_();
  const rows = Array.isArray(lines) ? lines : [[lines]];
  const texts = rows.map((row) => exoText_(Array.isArray(row) ? row[0] : row));
  return e.evaluate(texts).map((r, i) => {
    if (!texts[i]) return [""];
    try { return [exoCell_(r)]; } catch (err) { return ["⚠ " + err.message]; }
  });
}

// ── Menu

// As a Marketplace add-on onOpen may run in AuthMode.NONE, where the spreadsheet locale cannot
// be read: then the menu stays in English. createAddonMenu puts it under Extensions → ExoCalc.
function onOpen(e) {
  try { exoSetup_(new Engine(new RateStore())); } catch (err) { /* AuthMode.NONE */ }
  SpreadsheetApp.getUi().createAddonMenu()
    .addItem(exoUi_("menuHelp"), "exocalcHelp")
    .addItem(exoUi_("menuInsertExamples"), "exocalcExamples")
    .addItem(exoUi_("menuRefresh"), "exocalcRefresh")
    .addToUi();
}

function onInstall(e) { onOpen(e); }

function exocalcHelp() {
  exoSetup_(new Engine(new RateStore()));
  const lang = L10n.lang === "uk" || L10n.lang === "ru" ? L10n.lang : "en";
  const html = HtmlService.createHtmlOutput(EXO_HELP_HTML.split("__LANG__").join(lang)).setTitle("ExoCalc");
  SpreadsheetApp.getUi().showSidebar(html);
}

/** Fetches rates again and makes every EXOCALC formula in the file recalculate. */
function exocalcRefresh() {
  const e = new Engine(new RateStore());
  exoSetup_(e);
  const ss = SpreadsheetApp.getActive();
  const store = exoRates_(true);
  if (!store.updated) { ss.toast(exoUi_("refreshFailed"), "ExoCalc"); return; }
  for (const sh of ss.getSheets()) {
    const range = sh.getDataRange();
    const formulas = range.getFormulas();
    const cells = [];
    formulas.forEach((row, i) => row.forEach((f, j) => { if (/EXOCALC/i.test(f)) cells.push([i + 1, j + 1, f]); }));
    for (const [r, c, f] of cells) sh.getRange(r, c).setFormula("");
    SpreadsheetApp.flush();
    for (const [r, c, f] of cells) sh.getRange(r, c).setFormula(f);
  }
  const usd = store.rate("USD", "UAH");
  ss.toast(exoUi_("refreshed", usd ? "1 USD = " + e.number(usd, 2) + " UAH" : ""), "ExoCalc");
}

/** A new sheet with examples: text, formula and result side by side. */
function exocalcExamples() {
  const e = new Engine(new RateStore());
  exoSetup_(e);
  const ss = SpreadsheetApp.getActive();
  const name = exoUi_("examplesSheet");
  const sh = ss.getSheetByName(name) || ss.insertSheet(name);
  sh.clear();
  const sep = e.settings.decimalSeparator === "," ? ";" : ",";
  const conv = { ru: "в", uk: "у", en: "in" }[L10n.lang] || "in";
  const rows = [
    ["133888 RMB " + conv + " USD", "=EXOCALC(A2)"],
    ["133888元 " + conv + " $", "=EXOCALC(A3)"],
    ["13.3888万元 " + conv + " EUR", "=EXOCALC(A4)"],
    ["100 EUR " + conv + " UAH", "=EXOCALC_TEXT(A5)"],
    ["0.01 BTC " + conv + " USD", "=EXOCALC(A6)"],
    ["20% " + ({ ru: "от", uk: "від", en: "of" }[L10n.lang] || "of") + " 1500", "=EXOCALC(A7)"],
    ["1500 - 20%", "=EXOCALC(A8)"],
    ["100 km " + conv + " mi", "=EXOCALC(A9)"],
    ["18 °C " + conv + " °F", "=EXOCALC(A10)"],
    ["5 ft 10 in " + conv + " cm", "=EXOCALC(A11)"],
    ["18:15 - 9:40", "=EXOCALC(A12)"],
    ["31.12.2026 + 30 days", "=EXOCALC(A13)"],
    ["500", "=EXOCALC_CONVERT(A14" + sep + "\"CNY\"" + sep + "\"USD\")"],
  ];
  sh.getRange(1, 1, 1, 3).setValues([[exoUi_("colText"), exoUi_("colFormula"), exoUi_("colResult")]]).setFontWeight("bold");
  sh.getRange(2, 1, rows.length, 1).setValues(rows.map((r) => [r[0]]));
  sh.getRange(2, 2, rows.length, 1).setValues(rows.map((r) => ["'" + r[1]]));
  sh.getRange(2, 3, rows.length, 1).setFormulas(rows.map((r) => [r[1]]));
  sh.getRange(13, 3).setNumberFormat("dd.mm.yyyy");
  sh.autoResizeColumns(1, 3);
  ss.setActiveSheet(sh);
}
