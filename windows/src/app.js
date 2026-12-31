import { Engine, RateStore, PinStore, L10n, tr, addStrings, resolveLang, leadingZeroFix, finishesNumber, lineExpression, replaceExampleBlock, LEGACY_EXAMPLE_LINES } from "./engine.js";
import * as P from "./platform.js";
import { initMobile } from "./mobile.js";

// Windows-specific texts (keys differ from macOS: Ctrl instead of ⌘).
addStrings({
  stDefault: ["F1 — справка · {0} — показать/скрыть · Ctrl+, — настройки · курсы: {1}",
              "F1 — help · {0} — show/hide · Ctrl+, — settings · rates: {1}",
              "F1 — довідка · {0} — показати/сховати · Ctrl+, — налаштування · курси: {1}",
              "F1 — ayuda · {0} — mostrar/ocultar · Ctrl+, — ajustes · tipos: {1}",
              "F1 — aide · {0} — afficher/masquer · Ctrl+, — réglages · taux : {1}"],
  stResult: ["Клик по результату — копировать · Ctrl+клик по выражению или Ctrl+Shift+C — «выражение = результат» · Ctrl+Shift+A — весь лист",
             "Click a result to copy · Ctrl+click an expression or Ctrl+Shift+C — “expression = result” · Ctrl+Shift+A — whole sheet",
             "Клік по результату — копіювати · Ctrl+клік по виразу або Ctrl+Shift+C — «вираз = результат» · Ctrl+Shift+A — весь аркуш",
             "Clic en un resultado — copiar · Ctrl+clic en una expresión o Ctrl+Shift+C — «expresión = resultado» · Ctrl+Shift+A — toda la hoja",
             "Clic sur un résultat — copier · Ctrl+clic sur une expression ou Ctrl+Shift+C — « expression = résultat » · Ctrl+Shift+A — toute la feuille"],
  cleared: ["Лист очищен (Ctrl+Z — вернуть, строки сохранены в истории)", "Sheet cleared (Ctrl+Z to undo, lines saved to history)",
            "Аркуш очищено (Ctrl+Z — повернути, рядки збережено в історії)",
            "Hoja borrada (Ctrl+Z para deshacer, líneas guardadas en el historial)",
            "Feuille effacée (Ctrl+Z pour annuler, lignes enregistrées dans l’historique)"],
  fontSize: ["Размер (Ctrl+= / Ctrl+-)", "Size (Ctrl+= / Ctrl+-)", "Розмір (Ctrl+= / Ctrl+-)", "Tamaño (Ctrl+= / Ctrl+-)", "Taille (Ctrl+= / Ctrl+-)"],
  decimalsW: ["Знаков после запятой", "Decimal places", "Знаків після коми", "Decimales", "Décimales"],
  launchAtLogin: ["Запускать вместе с Windows", "Start with Windows", "Запускати разом з Windows", "Iniciar con Windows", "Lancer avec Windows"],
  hideOnDeactivate: ["Прятать окно при переходе в другое окно", "Hide when switching to another window", "Ховати вікно при переході в інше вікно", "Ocultar al cambiar a otra ventana", "Masquer en passant à une autre fenêtre"],
  btnHelp: ["Справка (F1)", "Help (F1)", "Довідка (F1)", "Ayuda (F1)", "Aide (F1)"],
  btnHistory: ["История (Ctrl+H)", "History (Ctrl+H)", "Історія (Ctrl+H)", "Historial (Ctrl+H)", "Historique (Ctrl+H)"],
  btnSettings: ["Настройки (Ctrl+,)", "Settings (Ctrl+,)", "Налаштування (Ctrl+,)", "Ajustes (Ctrl+,)", "Réglages (Ctrl+,)"],
  tShiftClickKey: ["Ctrl+клик, Ctrl+Shift+C", "Ctrl+click, Ctrl+Shift+C", "Ctrl+клік, Ctrl+Shift+C", "Ctrl+clic, Ctrl+Shift+C", "Ctrl+clic, Ctrl+Shift+C"],
  tAltCKey: ["Ctrl+Shift+A", "Ctrl+Shift+A", "Ctrl+Shift+A", "Ctrl+Shift+A", "Ctrl+Shift+A"],
  tTab: ["дополнить слово (единицы, валюты, функции); ещё раз — следующий вариант", "complete a word (units, currencies, functions); press again for the next match", "доповнити слово (одиниці, валюти, функції); ще раз — наступний варіант", "completar una palabra (unidades, divisas, funciones); otra vez — siguiente opción", "compléter un mot (unités, devises, fonctions) ; encore — option suivante"],
  tExamples: ["вставить примеры в лист", "insert examples into the sheet", "вставити приклади в аркуш", "insertar ejemplos en la hoja", "insérer des exemples dans la feuille"],
  tHelpComma: ["настройки: язык, разделители, знаки, шрифт, горячая клавиша", "settings: language, separators, decimals, font, hotkey", "налаштування: мова, роздільники, знаки, шрифт, гаряча клавіша", "ajustes: idioma, separadores, decimales, fuente, atajo", "réglages : langue, séparateurs, décimales, police, raccourci"],
  clearAllQ: ["Очистить всю историю?", "Clear the whole history?", "Очистити всю історію?", "¿Borrar todo el historial?", "Effacer tout l’historique ?"],
  trayShow: ["Показать / скрыть", "Show / Hide", "Показати / сховати", "Mostrar / ocultar", "Afficher / masquer"],
  trayQuit: ["Выйти", "Quit", "Вийти", "Salir", "Quitter"],
  stSelect: ["Клик по Σ или Ctrl+Shift+C — скопировать выделенные строки одним выражением", "Click Σ or press Ctrl+Shift+C to copy the selected rows as one expression", "Клік по Σ або Ctrl+Shift+C — скопіювати виділені рядки одним виразом", "Clic en Σ o Ctrl+Shift+C — copiar las filas seleccionadas como una expresión", "Clic sur Σ ou Ctrl+Shift+C — copier les lignes sélectionnées comme une expression"],
  stSelectM: ["Нажмите Σ — скопировать как выражение", "Tap Σ to copy as an expression", "Натисніть Σ — скопіювати як вираз", "Toca Σ para copiar como expresión", "Touchez Σ pour copier comme expression"],
  stDefaultM: ["? — справка · ⚙ — настройки · курсы: {1}", "? — help · ⚙ — settings · rates: {1}", "? — довідка · ⚙ — налаштування · курси: {1}", "? — ayuda · ⚙ — ajustes · tipos: {1}", "? — aide · ⚙ — réglages · taux : {1}"],
  stResultM: ["Нажмите на результат — скопировать", "Tap a result to copy it", "Натисніть на результат — скопіювати", "Toca un resultado para copiarlo", "Touchez un résultat pour le copier"],
  copied: ["Скопировано: {0}", "Copied: {0}", "Скопійовано: {0}", "Copiado: {0}", "Copié : {0}"],
  demo7d: ["Кликните по зелёному результату — он скопируется. Shift+клик копирует «выражение = результат».",
           "Click a green result to copy it. Shift+click copies “expression = result”.",
           "Клікніть по зеленому результату — він скопіюється. Shift+клік копіює «вираз = результат».",
           "Haz clic en un resultado verde para copiarlo. Shift+clic copia «expresión = resultado».",
           "Cliquez sur un résultat vert pour le copier. Shift+clic copie « expression = résultat »."],
});

const $ = (id) => document.getElementById(id);
const ta = $("ta"), hl = $("hl"), resultsEl = $("results"), wrap = $("wrap"), statusEl = $("status"), layer = $("layer");

const rates = new RateStore();
const engine = new Engine(rates);
let pins = new PinStore();   // rates, time and random numbers each line got when first calculated
let results = [];
let lineStarts = [0];
let history = [];
let statusUntil = 0;

const settings = {
  language: "", decimalSeparator: ".", groupingSeparator: ",", decimals: 2, trimZeros: true,
  fontFamily: "", fontSize: 15, hotkey: "Ctrl+Alt+C", useNBU: true, showHints: true, lastLinesOnly: false, askBeforeClear: true,
  alwaysOnTop: false, hideOnBlur: false, dateFormat: "dmy",
};

// ───────────────────────── Persistence ─────────────────────────

async function loadJSON(name) {
  try { const s = await P.loadFile(name); return s ? JSON.parse(s) : null; } catch { return null; }
}
const saveJSON = (name, obj) => P.saveFile(name, JSON.stringify(obj)).catch(() => {});

let saveTimer = null;
function scheduleSave() {
  clearTimeout(saveTimer);
  saveTimer = setTimeout(saveSheet, 700);
}
function saveSheet() {
  clearTimeout(saveTimer);
  if (demoStep !== null) return;   // the demo types on a borrowed sheet
  if (pins.changed) { pins.changed = false; saveJSON("pins.json", pins); }
  saveJSON("sheet.json", { text: ta.value, selection: ta.selectionStart, scrollY: wrap.scrollTop });
}
const saveSettings = () => saveJSON("settings.json", settings);

// ───────────────────────── Evaluation & rendering ─────────────────────────

const esc = (s) => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");

function lineHTML(line, highlights) {
  if (!line.length) return "​";
  const kinds = new Array(line.length).fill(null);
  for (const h of highlights) {
    for (let i = Math.max(0, h.start); i < Math.min(line.length, h.end); i++) kinds[i] = h.kind;
  }
  let out = "", i = 0;
  while (i < line.length) {
    const k = kinds[i];
    let j = i + 1;
    while (j < line.length && kinds[j] === k) j++;
    const text = esc(line.slice(i, j));
    out += k ? `<span class="k-${k}">${text}</span>` : text;
    i = j;
  }
  return out;
}

const measureCtx = document.createElement("canvas").getContext("2d");
function textWidth(s) {
  const cs = getComputedStyle(ta);
  measureCtx.font = `500 ${cs.fontSize} ${cs.fontFamily}`;
  return measureCtx.measureText(s).width;
}

function recalc() {
  const text = ta.value;
  const lines = text.split("\n");
  lineStarts = [];
  let pos = 0;
  for (const l of lines) { lineStarts.push(pos); pos += l.length + 1; }
  results = engine.evaluate(lines, true, pins);
  if (pins.changed) scheduleSave();

  // result column width
  let maxW = 0;
  for (const r of results) if (r.display) maxW = Math.max(maxW, textWidth(r.display));
  const total = wrap.clientWidth || 700;
  let col = Math.ceil((maxW + 40) / 40) * 40;
  col = Math.min(Math.max(col, 120), Math.max(120, total * 0.55));
  document.documentElement.style.setProperty("--rescol", col + "px");

  hl.innerHTML = lines.map((l, i) => `<div class="ln">${lineHTML(l, results[i].highlights)}</div>`).join("");
  layout();
  updateStatus();
}

function layout() {
  const h = hl.offsetHeight;
  ta.style.height = Math.max(h, wrap.clientHeight) + "px";
  const divs = hl.children;
  let html = "";
  results.forEach((r, i) => {
    const d = divs[i];
    if (!d) return;
    const top = d.offsetTop;
    if (r.display) {
      html += `<div class="res" data-i="${i}" style="top:${top}px">${esc(r.display)}</div>`;
    } else if (r.error && settings.showHints && /\p{N}/u.test(ta.value.slice(lineStarts[i], (lineStarts[i + 1] ?? ta.value.length + 1) - 1))) {
      html += `<div class="res hint" style="top:${top}px">?</div>`;
    }
  });
  resultsEl.innerHTML = html;
}

function currentLine() {
  const p = ta.selectionStart;
  let idx = 0;
  for (let i = 0; i < lineStarts.length; i++) if (lineStarts[i] <= p) idx = i;
  return idx;
}

function lineText(i) {
  const lines = ta.value.split("\n");
  return lines[i] ?? "";
}

const expressionOf = (i) => lineExpression(lineText(i));

// Empty rows kept under the caret; with "last 20 lines" also room to scroll an old line to the top.
const AIR_ROWS = 4;
const rowHeight = () => settings.fontSize * 1.6;
function updateAir() {
  let b = rowHeight() * AIR_ROWS + 12;
  if (settings.lastLinesOnly) b = Math.max(b, wrap.clientHeight - rowHeight() * 2);
  layer.style.paddingBottom = Math.round(b) + "px";
}

/** Keeps 4 empty rows under the caret; keepLast with "last 20 lines" puts the 20th line from the end at the top. */
function ensureCaretVisible(keepLast = false) {
  const d = hl.children[currentLine()];
  if (!d) return;
  updateAir();
  const top = d.offsetTop, bottom = top + d.offsetHeight + rowHeight() * AIR_ROWS;
  let y = wrap.scrollTop;
  if (bottom > y + wrap.clientHeight) y = bottom - wrap.clientHeight;
  if (keepLast && settings.lastLinesOnly) {
    const n = hl.children.length, k = n - 20 - (ta.value.endsWith("\n") || !ta.value ? 1 : 0);
    if (k > 0) y = Math.max(y, hl.children[k].offsetTop - 4);
  }
  if (top < y) y = top - 8;
  wrap.scrollTop = Math.max(0, y);
}

// ── Leaving and coming back: within a minute everything stays as it was; later the caret goes
// to a new empty last line (digits keypad on phones) with room below.
function didLeave() { localStorage.setItem("exocalc:leftAt", String(Date.now())); }
function didReturn(coldStart = false) {
  const t = Number(localStorage.getItem("exocalc:leftAt") || 0);
  if (!t && !coldStart) return;
  if (demoStep !== null) return;
  localStorage.removeItem("exocalc:leftAt");
  if (t && Date.now() - t < 60000) return;
  startFresh();
}
function startFresh() {
  const v = ta.value;
  if (v.slice(v.lastIndexOf("\n") + 1).trim()) replaceRange(v.length, v.length, "\n");
  ta.focus();
  ta.setSelectionRange(ta.value.length, ta.value.length);
  if (mobile) mobile.setNumeric(true);
  updateStatus();
  setTimeout(() => ensureCaretVisible(true), 30);
}

// ───────────────────────── Status bar ─────────────────────────

function ratesTimeText() {
  if (!rates.updated) return tr("never");
  const d = new Date(rates.updated), now = new Date();
  const hm = d.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
  return d.toDateString() === now.toDateString() ? hm : d.toLocaleDateString([], { day: "2-digit", month: "2-digit" }) + " " + hm;
}

function flashStatus(text) {
  statusUntil = Date.now() + 2500;
  statusEl.className = "ok";
  statusEl.textContent = text;
  setTimeout(updateStatus, 2600);
}

// ───────────────────────── Updates ─────────────────────────

let update = null;          // { version, notes } when a newer version is on GitHub
let appVer = "";
let installing = false;

async function checkForUpdate(manual) {
  if (manual) flashStatus(tr("updChecking"));
  try {
    update = await P.checkUpdate();
    if (manual && !update) flashStatus(tr("updNone", appVer));
  } catch (e) {
    if (manual) flashStatus(tr("updFailed", String(e)));
  }
  updateStatus();
  if ($("sUpd")) $("sUpd").textContent = updateLabel();
}

function updateLabel() {
  return update ? tr("updAvailable", update.version) : tr("versionW", appVer);
}

async function installUpdate() {
  if (!update || installing) return;
  installing = true;
  statusUntil = Date.now() + 600000;
  statusEl.className = "ok";
  statusEl.textContent = tr("updInstalling", update.version);
  try {
    await P.installUpdate();   // the app restarts on success
  } catch (e) {
    installing = false;
    statusUntil = 0;
    flashStatus(tr("updFailed", String(e)));
  }
}

/** Rows of a selection that spans several lines: [from, to), else null. */
function selectedRows() {
  const a = ta.selectionStart, b = ta.selectionEnd;
  if (a === b) return null;
  const row = (p) => { let i = lineStarts.length - 1; while (i > 0 && lineStarts[i] > p) i--; return i; };
  const from = row(a);
  let to = row(b);
  if (to > from && lineStarts[to] === b) to--;   // ends at the very start of a line
  return to > from ? [from, to + 1] : null;
}

const columnTotal = (rows) => engine.total(ta.value.split("\n"), results, rows);

function updateTotal() {
  const t = columnTotal(selectedRows()), el = $("total");
  el.hidden = !t || t.count < 2;
  if (!el.hidden) { el.textContent = "Σ " + t.text; el.title = tr("totalTip"); el.classList.toggle("bad", t.number === null); }
  $("btnShare").hidden = !P.canShare || !lastAnswer();
  $("btnShare").title = tr("share");
}

// ── Share the last result (phones): asks what to send, then opens the system share sheet.
const lastAnswer = () => engine.lastAnswer(ta.value.split("\n"), results);
function closeShare() { $("shareMenu").hidden = true; }
function toggleShare() {
  const a = lastAnswer(), m = $("shareMenu");
  if (!a || !m.hidden) { closeShare(); return; }
  $("shareWhat").textContent = a.full;
  $("shareFull").textContent = tr("shareFull");
  $("shareResult").textContent = tr("shareResult");
  $("shareFull").onclick = () => { closeShare(); P.shareText(a.full); };
  $("shareResult").onclick = () => { closeShare(); P.shareText(a.result); };
  m.hidden = false;
}

/** Σ in the status line: the total, or with rows selected the rows as one expression. */
async function copyTotal() {
  const rows = selectedRows();
  const s = rows ? engine.expression(ta.value.split("\n"), results, rows) : columnTotal(null)?.number;
  if (!s) { const t = columnTotal(rows); if (t) { flashStatus("Σ " + t.text); statusEl.className = "err"; } return; }
  await P.copyText(s);
  flashStatus(tr("copied", s));
}

function updateStatus() {
  updateTotal();
  if (Date.now() < statusUntil) return;
  if (selectedRows() && !$("total").hidden) { statusEl.className = ""; statusEl.textContent = tr(P.isMobile ? "stSelectM" : "stSelect"); return; }
  const i = currentLine(), r = results[i];
  if (r && r.error && settings.showHints && lineText(i).trim()) {
    statusEl.className = "err"; statusEl.textContent = "⚠ " + r.error; return;
  }
  if (r && r.warning && settings.showHints) { statusEl.className = "err"; statusEl.textContent = "⚠ " + r.warning; return; }
  if (update) { statusEl.className = "upd"; statusEl.textContent = tr("updAvailable", update.version); return; }
  statusEl.className = "";
  const m = P.isMobile ? "M" : "";
  statusEl.textContent = r && r.display ? tr("stResult" + m) : tr("stDefault" + m, settings.hotkey, ratesTimeText());
}

// ───────────────────────── Copy, history, editing ─────────────────────────

async function copyLine(i, full) {
  const r = results[i];
  if (!r || !r.display) return;
  const s = full ? `${expressionOf(i)} = ${r.display}` : r.display;
  await P.copyText(s);
  flashStatus(tr("copied", s));
  const el = resultsEl.querySelector(`.res[data-i="${i}"]`);
  if (el) { el.classList.add("flash"); setTimeout(() => el.classList.remove("flash"), 350); }
}

async function copyAll() {
  const out = ta.value.split("\n").map((l, i) => (results[i] && results[i].display ? `${expressionOf(i)} = ${results[i].display}` : l.trim()));
  await P.copyText(out.join("\n"));
  flashStatus(tr("copiedAll"));
}

function addHistory(i) {
  const r = results[i];
  if (!r || !r.display) return;
  const expr = expressionOf(i);
  if (!expr) return;
  if (history[0] && history[0].expr === expr && history[0].result === r.display) return;
  history = history.filter((h) => !(h.expr === expr && h.result === r.display));
  history.unshift({ id: crypto.randomUUID(), date: Date.now(), expr, result: r.display });
  if (history.length > 2000) history.length = 2000;
  saveJSON("history.json", history);
}

/** Replace a range keeping native undo (Ctrl+Z). */
function replaceRange(start, end, text) {
  ta.focus();
  ta.setSelectionRange(start, end);
  if (!document.execCommand("insertText", false, text)) ta.setRangeText(text, start, end, "end");
  onInput();
}

// "0123" + space/operator/Enter → "0.123" (separator from settings).
function fixLeadingZero() {
  const p = ta.selectionStart;
  if (p !== ta.selectionEnd) return;
  const v = ta.value, ls = v.lastIndexOf("\n", p - 1) + 1;
  const off = leadingZeroFix(v.slice(ls, p));
  if (off == null) return;
  replaceRange(ls + off, ls + off, settings.decimalSeparator === "," ? "," : ".");
  ta.setSelectionRange(p + 1, p + 1);
}

function insertLine(s) {
  let text = s;
  if (ta.value.length && !ta.value.endsWith("\n")) text = "\n" + s;
  replaceRange(ta.value.length, ta.value.length, text);
  ensureCaretVisible();
}

/** Asks first (with "Don't ask again"), unless turned off in Settings. */
function askClear() {
  if (!settings.askBeforeClear || !ta.value) { clearSheet(); return; }
  const d = document.createElement("div");
  d.id = "ask";
  d.innerHTML = `<div class="box"><b>${esc(tr("clearSheet"))}</b><p class="muted">${esc(tr("clearConfirm"))}</p>
    <label><input type="checkbox" id="askNo"> ${esc(tr("dontAskAgain"))}</label>
    <div class="btns"><button class="btn" id="askCancel">${esc(tr("cancel"))}</button><button class="btn primary" id="askOk">${esc(tr("clearSheet"))}</button></div></div>`;
  document.body.appendChild(d);
  const close = () => { d.remove(); ta.focus(); };
  const ok = () => {
    if (d.querySelector("#askNo").checked) { settings.askBeforeClear = false; saveSettings(); }
    close();
    clearSheet();
  };
  d.querySelector("#askCancel").onclick = close;
  d.querySelector("#askOk").onclick = ok;
  d.addEventListener("click", (e) => { if (e.target === d) close(); });
  d.addEventListener("keydown", (e) => {
    e.stopPropagation();
    if (e.key === "Escape") { e.preventDefault(); close(); }
    if (e.key === "Enter" && e.target.id !== "askCancel") { e.preventDefault(); ok(); }
  });
  d.querySelector("#askOk").focus();
}

function clearSheet() {
  results.forEach((_, i) => addHistory(i));
  replaceRange(0, ta.value.length, "");
  flashStatus(tr("cleared"));
}

let completion = null;   // {start, list, idx}
function complete() {
  const p = ta.selectionStart;
  if (completion && completion.end === p) {
    completion.idx = (completion.idx + 1) % completion.list.length;
  } else {
    const before = ta.value.slice(0, p);
    const m = before.match(/[\p{L}_°µ][\p{L}\p{N}_²³]*$/u);
    if (!m) return false;
    const list = engine.completions(m[0]);
    if (!list.length) return false;
    completion = { start: p - m[0].length, list, idx: 0, end: p };
  }
  const word = completion.list[completion.idx];
  replaceRange(completion.start, completion.end, word);
  completion.end = completion.start + word.length;
  return true;
}

function onInput() {
  recalc();
  ensureCaretVisible();
  scheduleSave();
}

// ───────────────────────── Examples (first run) ─────────────────────────

function welcomeLines() {
  const hk = settings.hotkey;
  if (L10n.lang === "ru") return [
    "# Добро пожаловать в ExoCalc! Пишите выражение — ответ появится справа.",
    `# F1 — справка · Esc — спрятать · ${hk} — вызвать из любого окна`,
    "14*5", "500*4", "(2+2)*4", "2^10", "1/3", "",
    "# Проценты", "20% от 1500", "1500 - 20%", "",
    "# Валюты (курсы обновляются сами)", "600 usd в uah", "100 eur в uah", "0.01 btc в usd", "",
    "# Единицы измерения", "18 цельсия в фаренгейтах", "100 км в милях", "1 галлон в литрах", "70 кг в фунтах", "",
    "# Время и даты", "18:15 - 9:40", "23:30 + 2 h", "15:00 Киев в LA", "сегодня + 30 дней", "31.12.2026 - сегодня", "",
    "# Числа в любом формате", "300 000,00 * 2", "300,000.00 * 2", "685,00 - ,99", "",
    "# Переменные и итоги", "цена = 1250", "цена * 3", "",
    "Аренда: 2000", "Свет: 150", "итого",
  ];
  if (L10n.lang === "uk") return [
    "# Ласкаво просимо до ExoCalc! Пишіть вираз — відповідь з’явиться праворуч.",
    `# F1 — довідка · Esc — сховати · ${hk} — викликати з будь-якого вікна`,
    "14*5", "500*4", "(2+2)*4", "2^10", "1/3", "",
    "# Відсотки", "20% від 1500", "1500 - 20%", "",
    "# Валюти (курси оновлюються самі)", "600 usd у uah", "100 eur у uah", "0.01 btc у usd", "",
    "# Одиниці виміру", "18 цельсія у фаренгейтах", "100 км у милях", "1 галон у літрах", "70 кг у фунтах", "",
    "# Час і дати", "18:15 - 9:40", "23:30 + 2 h", "15:00 Київ у LA", "сьогодні + 30 днів", "31.12.2026 - сьогодні", "",
    "# Числа в будь-якому форматі", "300 000,00 * 2", "300,000.00 * 2", "685,00 - ,99", "",
    "# Змінні та підсумки", "ціна = 1250", "ціна * 3", "",
    "Оренда: 2000", "Світло: 150", "разом",
  ];
  if (L10n.lang === "es") return [
    "# ¡Bienvenido a ExoCalc! Escribe una expresión — la respuesta aparece a la derecha.",
    `# F1 — ayuda · Esc — ocultar · ${hk} — abrir desde cualquier ventana`,
    "14*5", "500*4", "(2+2)*4", "2^10", "1/3", "",
    "# Porcentajes", "20% de 1500", "1500 - 20%", "",
    "# Divisas (los tipos se actualizan solos)", "600 usd en eur", "100 eur en usd", "0.01 btc en usd", "",
    "# Unidades", "18 centígrados en fahrenheit", "100 km en millas", "1 galón en litros", "70 kg en libras", "",
    "# Hora y fechas", "18:15 - 9:40", "23:30 + 2 h", "15:00 Madrid en LA", "hoy + 30 días", "31.12.2026 - hoy", "",
    "# Números en cualquier formato", "300 000,00 * 2", "300,000.00 * 2", "685,00 - ,99", "",
    "# Variables y totales", "precio = 1250", "precio * 3", "",
    "Alquiler: 2000", "Luz: 150", "total",
  ];
  if (L10n.lang === "fr") return [
    "# Bienvenue dans ExoCalc ! Tapez une expression — la réponse apparaît à droite.",
    `# F1 — aide · Échap — masquer · ${hk} — ouvrir depuis n’importe quelle fenêtre`,
    "14*5", "500*4", "(2+2)*4", "2^10", "1/3", "",
    "# Pourcentages", "20% de 1500", "1500 - 20%", "",
    "# Devises (taux mis à jour automatiquement)", "600 usd en eur", "100 eur en usd", "0.01 btc en usd", "",
    "# Unités", "18 celsius en fahrenheit", "100 km en miles", "1 gallon en litres", "70 kg en livres", "",
    "# Heures et dates", "18:15 - 9:40", "23:30 + 2 h", "15:00 Paris en LA", "aujourd’hui + 30 jours", "31.12.2026 - aujourd’hui", "",
    "# Nombres dans tous les formats", "300 000,00 * 2", "300,000.00 * 2", "685,00 - ,99", "",
    "# Variables et totaux", "prix = 1250", "prix * 3", "",
    "Loyer: 2000", "Électricité: 150", "total",
  ];
  return [
    "# Welcome to ExoCalc! Type an expression — the answer appears on the right.",
    `# F1 — help · Esc — hide · ${hk} — open from any window`,
    "14*5", "500*4", "(2+2)*4", "2^10", "1/3", "",
    "# Percentages", "20% of 1500", "1500 - 20%", "",
    "# Currencies (rates update automatically)", "600 usd in uah", "100 eur in usd", "0.01 btc in usd", "",
    "# Units", "18 celsius in fahrenheit", "100 km in miles", "1 gallon in liters", "70 kg in lb", "",
    "# Time and dates", "18:15 - 9:40", "23:30 + 2 h", "15:00 Kyiv in LA", "today + 30 days", "12/31/2026 - today", "",
    "# Numbers in any format", "300 000,00 * 2", "300,000.00 * 2", "685,00 - ,99", "",
    "# Variables and totals", "price = 1250", "price * 3", "",
    "Rent: 2000", "Power: 150", "total",
  ];
}

// Lines that depend on today/now are not frozen with "= answer" (it would go stale).
const RELATIVE = /(today|now|сегодня|сейчас|сьогодні|зараз|завтра|tomorrow|вчера|вчора|yesterday|\bдо\b|until|kyiv|київ|киев|\bla\b|hoy|ahora|mañana|ayer|hasta|aujourd|maintenant|demain|hier)/iu;

function welcomeText() {
  const lines = welcomeLines();
  const res = engine.evaluate(lines);
  return lines.map((l, i) => {
    const t = l.trim();
    if (!t || t.startsWith("#") || t.includes("=") || /^\p{L}+$/u.test(t) || RELATIVE.test(t) || !res[i].display) return l;
    return `${l} = ${res[i].display}`;
  }).join("\n");
}

// ───────────────────────── Panels: help, history, settings ─────────────────────────

let panel = null;
function openPanel(kind) {
  if (panel === kind) { closePanel(); return; }
  panel = kind;
  $("modal").hidden = false;
  $("panelTitle").textContent = tr(kind === "help" ? "helpTitle" : kind === "history" ? "historyTitle" : "settingsTitle");
  renderPanel();
}
function closePanel() {
  panel = null;
  $("modal").hidden = true;
  stopRecording();
  ta.focus();
}
function renderPanel() {
  const body = $("panelBody");
  if (panel === "help") body.innerHTML = helpHTML();
  else if (panel === "history") renderHistory(body);
  else if (panel === "settings") renderSettings(body);
}

const PERCENT_EXAMPLES = ["1000/1200%", "1000/1200%-100", "1200/1000%-100", "1000/20%", "1200/120%", "1000/80%"];
/** Descriptions in the help: for an example, or for a section by its title. */
function helpNotes() {
  return { [tr("hPctHow")]: tr("pctRule"), ...Object.fromEntries(PERCENT_EXAMPLES.map((ex, n) => [ex, tr("pct" + (n + 1))])) };
}
function helpSections() {
  const ru = L10n.lang === "ru", uk = L10n.lang === "uk", es = L10n.lang === "es", fr = L10n.lang === "fr";
  const conv = ru ? "в" : uk ? "у" : es || fr ? "en" : "in";
  return [
    [tr("hArith"), ["2 + 3 * 4", "(2 + 3) * 4", "2^10", "10 mod 3", "5!", "800 * 12", "800x12", "1/3"]],
    [tr("hNumbers"), ["300,000.00 * 2", "300 000,00 * 2", "30000,00 * 8", "685,00 - ,99", "1.5 + 1,5"]],
    [tr("hPercent"), ["100 + 15%", "250 - 20%", ru ? "15% от 800" : uk ? "15% від 800" : es || fr ? "15% de 800" : "15% of 800", ru ? "20% от $1500" : uk ? "20% від $1500" : es || fr ? "20% de $1500" : "20% of $1500", ru ? "15% от 2 ч" : uk ? "15% від 2 год" : es || fr ? "15% de 2 h" : "15% of 2 h", "20% off 1500", "5% on 200"]],
    [tr("hPctHow"), PERCENT_EXAMPLES],
    [tr("hFunc"), ["sqrt(144)", "sqrt 2", "sin(30 deg)", "cos(pi)", "log(1000)", "round(3.14159; 1)", "max(3; 9; 4)", "avg(10; 20; 60)", "2 pi",
      "random", "random(6)", "random(1; 100)", "random(0.5; 1.5)", ru ? "random от 1 до 100" : uk ? "random від 1 до 100" : es ? "random de 1 a 100" : fr ? "random de 1 à 100" : "random 1 to 100"]],
    [tr("hCurrency"), ru ? ["600 долларов в гривнах", "$20 + €15", "100 евро в грн", "1000 грн в долларах", "0.05 btc в usd", "1 eth в гривнах"]
      : uk ? ["600 доларів у гривнях", "$20 + €15", "100 євро у грн", "1000 грн у доларах", "0.05 btc у usd", "1 eth у гривнях"]
      : es ? ["600 dólares en euros", "$20 + €15", "100 euros en dólares", "100 libras esterlinas en euros", "0.05 btc en usd", "1 eth en euros"]
      : fr ? ["600 dollars en euros", "$20 + €15", "100 euros en dollars", "100 livres sterling en euros", "0.05 btc en usd", "1 eth en euros"]
      : ["600 usd in uah", "$20 + €15", "100 eur in uah", "1000 uah in usd", "0.05 btc in usd", "1 eth in uah"]],
    [tr("hUnits"), ru ? ["18 цельсия в фаренгейтах", "100 км в милях", "5 футов в см", "70 кг в фунтах", "178 см в футах и дюймах", "5′ 10 1/2″ в см", "10 мм в дюймах дробью", "80 кг в фунтах и унциях", "1.5 часа в минутах", "1 GB в MB", "120 км / 1.5 ч", "10 соток в м2", "9 л/100км в mpg", "30 mpg в л/100км", "100 км/ч в м/сек", "1500 м3/ч в л/с", "1500 м3/ч в м/с при 500 мм", "2 м/с в м3/ч при 100 мм", "30 л/мин в м/с при 1 дюйм", "150 л.с. в кВт", "12000 BTU/h в кВт", "500 мА в А", "10 А * 220 В", "2000 Вт / 120 В"]
      : uk ? ["18 цельсія у фаренгейтах", "100 км у милях", "5 футів у см", "70 кг у фунтах", "178 см у футах і дюймах", "5′ 10 1/2″ у см", "10 мм у дюймах дробом", "80 кг у фунтах і унціях", "1.5 години у хвилинах", "1 GB у MB", "120 км / 1.5 години", "9 л/100км у mpg", "30 mpg у л/100км", "100 км/год у м/сек", "1500 м3/год у л/с", "1500 м3/год у м/с при 500 мм", "2 м/с у м3/год при 100 мм", "30 л/хв у м/с при 1 дюйм", "150 к.с. у кВт", "12000 BTU/h у кВт", "500 мА у А", "10 А * 220 В", "2000 Вт / 120 В"]
      : es ? ["18 centígrados en fahrenheit", "100 km en millas", "5 pies en cm", "70 kg en libras", "178 cm en pies y pulgadas", "5′ 10 1/2″ en cm", "10 mm en pulgadas 1/16", "80 kg in lb oz", "1.5 horas en minutos", "1 GB en MB", "120 km / 1.5 h", "9 l/100km en mpg", "30 mpg en l/100km", "100 km/h en m/sec", "1500 m3/h en l/s", "1500 m3/h en m/s at 500 mm", "2 m/s en m3/h at 100 mm", "30 l/min en m/s at 1 inch", "150 hp en kW", "12000 BTU/h en kW", "500 mA en A", "10 A * 220 V", "2000 W / 120 V"]
      : fr ? ["18 celsius en fahrenheit", "100 km en miles", "5 pieds en cm", "70 kg en livres", "178 cm en pieds et pouces", "5′ 10 1/2″ en cm", "10 mm en pouces 1/16", "80 kg in lb oz", "1.5 heures en minutes", "1 GB en MB", "120 km / 1.5 h", "9 l/100km en mpg", "30 mpg en l/100km", "100 km/h en m/sec", "1500 m3/h en l/s", "1500 m3/h en m/s at 500 mm", "2 m/s en m3/h at 100 mm", "30 l/min en m/s at 1 inch", "150 hp en kW", "12000 BTU/h en kW", "500 mA en A", "10 A * 220 V", "2000 W / 120 V"]
      : ["18 celsius in fahrenheit", "100 km in miles", "5 ft in cm", "70 kg in lb", "1780 mm in ft in", "5′ 10 1/2″ in cm", "10 mm in in 1/16", "80 kg in lb oz", "1.5 hours in minutes", "1 GB in MB", "120 km / 1.5 h", "9 l/100km in mpg", "30 mpg in l/100km", "100 km/h in m/sec", "1500 m3/h in l/s", "1500 m3/h in m/s at 500 mm", "2 m/s in m3/h at 100 mm", "30 l/min in m/s at 1 inch", "150 hp in kW", "12000 BTU/h in kW", "500 mA in A", "10 A * 220 V", "2000 W / 120 V"]],
    [tr("hCoords"), [`34°07'02.72"N`, `118°14'23.54"W`, `34°07'02.72"N 118°14'23.54"W`, `34.117422° ${conv} dms`,
      `34.117422, -118.239872 ${conv} dms`, `34°07'02.72"N ${conv} dm`, ...(ru ? [`50°27'01" с. ш.`] : uk ? [`50°27'01" пн. ш.`] : [])]],
    [tr("hTime"), ru ? ["12:30 + 1 h 15 min", "23:30 + 2 h", "18:15 - 9:40", "8 h 35 min в мин", "3pm + 30 min", "сейчас", "сейчас в Киеве", "15:00 Киев в LA"] : uk ? ["12:30 + 1 h 15 min", "23:30 + 2 h", "18:15 - 9:40", "8 h 35 min у хв", "3pm + 30 min", "зараз", "зараз у Києві", "15:00 Київ у LA"] : es ? ["12:30 + 1 h 15 min", "23:30 + 2 h", "18:15 - 9:40", "8 h 35 min en min", "3pm + 30 min", "ahora", "ahora en Madrid", "15:00 Madrid en LA"] : fr ? ["12:30 + 1 h 15 min", "23:30 + 2 h", "18:15 - 9:40", "8 h 35 min en min", "3pm + 30 min", "maintenant", "15:00 Paris en Tokyo", "15:00 Paris en LA"] : ["12:30 + 1 h 15 min", "23:30 + 2 h", "18:15 - 9:40", "8 h 35 min in min", "3pm + 30 min", "now", "now in Kyiv", "15:00 Kyiv in LA"]],
    [tr("hDates"), ru ? ["сегодня + 30 дней", "12.12.2026 + 2 недели", "31.01.2027 + 1 месяц", "31.12.2026 - сегодня", "до 31.12", "до 31.12 в неделях", "12 декабря 2026"] : uk ? ["сьогодні + 30 днів", "12.12.2026 + 2 тижні", "31.01.2027 + 1 місяць", "31.12.2026 - сьогодні", "до 31.12", "до 31.12 у тижнях", "12 грудня 2026"] : es ? ["hoy + 30 días", "12.12.2026 + 2 semanas", "31.01.2027 + 1 mes", "31.12.2026 - hoy", "hasta 31.12", "hasta 31.12 en semanas", "12 diciembre 2026"] : fr ? ["aujourd’hui + 30 jours", "12.12.2026 + 2 semaines", "31.01.2027 + 1 mois", "31.12.2026 - aujourd’hui", "31.12.2026 - aujourd’hui en semaines", "demain", "12 décembre 2026"] : ["today + 30 days", "12/12/2026 + 2 weeks", "01/31/2027 + 1 month", "12/31/2026 - today", "12/31/2026 - today in weeks", "December 12, 2026"]],
    [tr("hBases"), [`255 ${conv} hex`, "0xFF + 1", `10 ${conv} bin`, ru ? "5k + 2.5 млн" : uk ? "5k + 2.5 мільйон" : es ? "5 mil + 2.5 millones" : fr ? "5k + 2.5 millions" : "5k + 2.5 million", `1234567 ${conv} sci`]],
    [tr("hVars"), ru ? ["цена = 1250", "кол = 3", "цена * кол", "пред + 100"] : uk ? ["ціна = 1250", "кількість = 3", "ціна * кількість", "попер + 100"] : es ? ["precio = 1250", "cantidad = 3", "precio * cantidad", "anterior + 100"] : fr ? ["prix = 1250", "quantité = 3", "prix * quantité", "préc + 100"] : ["price = 1250", "qty = 3", "price * qty", "prev + 100"]],
    [tr("hTotals"), ru ? ["Аренда: 2000", "Свет: 150", "Интернет: 30", "итого"] : uk ? ["Оренда: 2000", "Світло: 150", "Інтернет: 30", "разом"] : es ? ["Alquiler: 2000", "Luz: 150", "Internet: 30", "total"] : fr ? ["Loyer: 2000", "Électricité: 150", "Internet: 30", "total"] : ["Rent: 2000", "Power: 150", "Internet: 30", "total"]],
  ];
}

// ───────────────────────── Demo lesson ─────────────────────────
// Port of Examples.demoSteps(touch: false) and DemoPlayer (Mac).

function demoSteps() {
  const ru = L10n.lang === "ru", uk = L10n.lang === "uk", es = L10n.lang === "es", fr = L10n.lang === "fr";
  const c = ru ? "в" : uk ? "у" : es || fr ? "en" : "in", mm = ru || uk ? "мм" : "mm", cm = ru || uk ? "см" : "cm";
  // Phone: the keypad step (holds and the two pages) and the hint bar step; the last tip speaks of taps.
  return [
    [tr("demo1"), ["45 + 18", "1250 * 3", "1500 - 20%"]],
    ...(P.isMobile ? [[tr("demoKeys"), []]] : []),
    [tr("demoPct"), PERCENT_EXAMPLES.slice(0, 3)],
    [tr("demo2"), ru ? ["2 барреля в литрах", "12 дюймов в мм", "100 usd в uah"] : uk ? ["2 барелі у літрах", "12 дюймів у мм", "100 usd у uah"]
      : es ? ["2 barriles en litros", "12 pulgadas en mm", "100 usd en eur"] : fr ? ["2 barils en litres", "12 pouces en mm", "100 usd en eur"]
      : ["2 barrels in liters", "12 inches in mm", "100 usd in eur"]],
    [tr("demo3"), [`5′ 10½″ ${c} ${cm}`, `48″ - 2 * 3¾″ ${c} ″ ⅛`, `1780 ${mm} ${c} ft in ⅛`]],
    ...(P.isMobile ? [[tr("demo4"), []], [tr("demo7"), []]] : [[tr("demo7d"), []]]),
  ];
}

let demoStep = null, demoSaved = "", demoShown = "", demoTarget = "", demoTimer = null;

function setDemoText(s) {
  ta.value = s;
  recalc();
  // The last line stays above the demo card (not scrollHeight: with "last 20 lines" a whole empty screen is under it).
  const d = hl.lastElementChild;
  wrap.scrollTop = d ? Math.max(0, d.offsetTop + d.offsetHeight + $("demo").offsetHeight + 2 * rowHeight() - wrap.clientHeight) : 0;
}

function startDemo() {
  if (demoStep !== null) return;
  closePanel();
  saveSheet();
  demoSaved = ta.value;
  demoShown = "";
  if (appVer && appVer !== "dev") { settings.demoVersion = appVer; saveSettings(); }
  ta.readOnly = true;
  setDemoText("");
  $("demo").hidden = false;
  demoStep = 0;
  showDemoStep();
}

function showDemoStep() {
  const steps = demoSteps();
  const [caption, lines] = steps[demoStep];
  const last = demoStep + 1 >= steps.length;
  $("demoText").textContent = caption;
  $("demoCount").textContent = `${demoStep + 1}/${steps.length}`;
  $("demoNext").textContent = tr(last ? "demoStart" : "demoNext");
  $("demoSkip").textContent = tr("demoSkip");
  $("demoSkip").hidden = last;
  $("demoNext").focus();
  mobile?.showcase(caption === tr("demoKeys"));
  mobile?.sampleHints(caption === tr("demo4"));
  if (!lines.length) return;
  demoTarget = demoShown + (demoShown ? "\n\n" : "") + lines.join("\n");
  clearInterval(demoTimer);
  demoTimer = setInterval(() => {
    if (demoShown.length >= demoTarget.length) { clearInterval(demoTimer); return; }
    demoShown = demoTarget.slice(0, demoShown.length + 1);
    setDemoText(demoShown);
  }, 35);
}

function nextDemoStep() {
  if (demoStep === null) return;
  if (demoStep + 1 >= demoSteps().length) { endDemo(); return; }
  clearInterval(demoTimer);
  if (demoShown.length < demoTarget.length) { demoShown = demoTarget; setDemoText(demoShown); }
  demoStep++;
  showDemoStep();
}

function endDemo() {
  if (demoStep === null) return;
  clearInterval(demoTimer);
  demoStep = null;
  mobile?.showcase(false);
  $("demo").hidden = true;
  ta.readOnly = false;
  setDemoText(demoSaved);
  ta.setSelectionRange(ta.value.length, ta.value.length);
  ta.focus();
  flashStatus(tr("demoDoneD"));
}

$("demoNext").onclick = nextDemoStep;
$("demoSkip").onclick = endDemo;

function helpHTML() {
  let h = `<p class="muted">${esc(tr("helpIntro"))}</p><button class="btn primary demoBtn" type="button" id="demoStart">▶ ${esc(tr("demoTitle"))}</button>`;
  const notes = helpNotes(), note = (k) => (notes[k] ? `<div class="exnote">${esc(notes[k])}</div>` : "");
  for (const [title, lines] of helpSections()) {
    const res = engine.evaluate(lines);
    h += `<div class="sec">${esc(title)}</div>${note(title)}`;
    lines.forEach((l, i) => {
      const r = res[i];
      const out = r.display ? `<span class="r">${esc(r.display)}</span>` : r.error ? `<span class="r e">⚠ ${esc(r.error)}</span>` : "";
      h += `${note(l)}<div class="ex" data-ex="${esc(l)}"><span>${esc(l)}</span>${out}</div>`;
    });
  }
  const tips = [
    [settings.hotkey, tr("tHotkey")], ["Esc", tr("tEsc")], [tr("tClickKey"), tr("tClick")],
    [tr("tShiftClickKey"), tr("tShiftClick")], ["Σ", tr("tSelExpr")], [tr("tAltCKey"), tr("tAltC")], ["Ctrl+K", tr("tK")], ["Ctrl+H", tr("tY")],
    ["Tab", tr("tTab")], ["Ctrl+Shift+E", tr("tExamples")], ["Ctrl+= / Ctrl+- / Ctrl+0", tr("tFont")], ["Ctrl+R", tr("tR")],
    ["Ctrl+,", tr("tHelpComma")], [tr("tConvKey"), tr("tConv")], [tr("tCommentKey"), tr("tComment")],
    [tr("tTotalsKey"), tr("tTotals")], [";", tr("tArgs")],
  ];
  h += `<div class="sec">${esc(tr("hKeys"))}</div><div class="tips">`;
  for (const [k, v] of tips) h += `<span class="k">${esc(k)}</span><span>${esc(v)}</span>`;
  return h + "</div>";
}

function renderHistory(body) {
  const q = body.querySelector("#hq")?.value ?? "";
  const list = q ? history.filter((h) => `${h.expr} = ${h.result}`.toLowerCase().includes(q.toLowerCase())) : history;
  const fmt = (t) => new Date(t).toLocaleString([], { day: "2-digit", month: "2-digit", hour: "2-digit", minute: "2-digit" });
  let rows = list.slice(0, 500).map((h) => `<div class="hrow" data-id="${h.id}" title="${esc(tr("insertToSheet"))}">
      <span class="e">${esc(h.expr)}</span><span class="r">= ${esc(h.result)}</span><span class="d">${fmt(h.date)}</span>
      <button class="icon" data-copy="${h.id}" title="${esc(tr("copy"))}">⧉</button>
      <button class="icon" data-del="${h.id}" title="${esc(tr("delete"))}">✕</button></div>`).join("");
  if (!body.querySelector("#hq")) {
    body.innerHTML = `<div class="hist-top"><input id="hq" type="search" placeholder="${esc(tr("searchHistory"))}">
      <button class="btn" id="hclear">${esc(tr("clearAll"))}</button></div><div class="hist" id="hlist"></div>
      <p class="muted" id="hcount"></p>`;
    body.querySelector("#hq").addEventListener("input", () => renderHistory(body));
    body.querySelector("#hclear").addEventListener("click", () => {
      if (history.length && confirm(tr("clearAllQ"))) { history = []; saveJSON("history.json", history); renderHistory(body); }
    });
    body.querySelector("#hlist").addEventListener("click", async (e) => {
      const c = e.target.closest("[data-copy]"), d = e.target.closest("[data-del]"), row = e.target.closest(".hrow");
      if (c) { const h = history.find((x) => x.id === c.dataset.copy); if (h) { await P.copyText(`${h.expr} = ${h.result}`); flashStatus(tr("copied", `${h.expr} = ${h.result}`)); } return; }
      if (d) { history = history.filter((x) => x.id !== d.dataset.del); saveJSON("history.json", history); renderHistory(body); return; }
      if (row) { const h = history.find((x) => x.id === row.dataset.id); if (h) { closePanel(); insertLine(h.expr); } }
    });
    return renderHistory(body);
  }
  body.querySelector("#hlist").innerHTML = rows;
  body.querySelector("#hcount").textContent = tr("historyCount", list.length).replace(/ · .*/, "");
}

let recording = false;
function stopRecording() { recording = false; }

function accelFromEvent(e) {
  const mods = [];
  if (e.ctrlKey) mods.push("Ctrl");
  if (e.altKey) mods.push("Alt");
  if (e.shiftKey) mods.push("Shift");
  if (e.metaKey) mods.push("Super");
  const c = e.code;
  let key = null;
  if (/^Key[A-Z]$/.test(c)) key = c.slice(3);
  else if (/^Digit\d$/.test(c)) key = c.slice(5);
  else if (/^F\d{1,2}$/.test(c)) key = c;
  else key = { Space: "Space", Equal: "=", Minus: "-", Backquote: "`", Comma: ",", Period: ".", Slash: "/", Semicolon: ";", Quote: "'", BracketLeft: "[", BracketRight: "]", Backslash: "\\" }[c] || null;
  if (!key) return null;
  if (!mods.length && !/^F\d/.test(key)) return null;
  return [...mods, key].join("+");
}

function renderSettings(body) {
  const s = settings;
  const fonts = ["Cascadia Mono", "Cascadia Code", "Consolas", "JetBrains Mono", "Fira Code", "Courier New", "Lucida Console"];
  const opt = (v, label, cur) => `<option value="${esc(v)}" ${v === cur ? "selected" : ""}>${esc(label)}</option>`;
  const chk = (id, label, on) => `<div class="row"><label for="${id}">${esc(label)}</label><input type="checkbox" id="${id}" ${on ? "checked" : ""}></div>`;
  body.innerHTML = `
    <div class="group">${esc(tr("behavior"))}</div>
    <div class="row"><label>${esc(tr("language"))}</label><select id="sLang">
      ${opt("", tr("langSystem"), s.language)}${opt("ru", "Русский", s.language)}${opt("uk", "Українська", s.language)}${opt("en", "English", s.language)}${opt("es", "Español", s.language)}${opt("fr", "Français", s.language)}</select></div>
    <div class="row desk"><label>${esc(tr("hotkey"))}</label><button class="btn" id="sHotkey">${esc(s.hotkey)}</button></div>
    <div class="desk">${chk("sAuto", tr("launchAtLogin"), false)}
    ${chk("sTop", tr("alwaysOnTop"), s.alwaysOnTop)}
    ${chk("sBlur", tr("hideOnDeactivate"), s.hideOnBlur)}</div>
    ${chk("sHints", tr("showHints"), s.showHints)}
    ${chk("sAsk", tr("askBeforeClear"), s.askBeforeClear)}
    ${chk("sLast", tr("lastLines"), s.lastLinesOnly)}
    <p class="muted">${esc(tr("lastLinesHint"))}</p>
    <div class="group">${esc(tr("numbers"))}</div>
    <div class="row"><label>${esc(tr("decimalSep"))}</label><select id="sDec">${opt(".", tr("dot"), s.decimalSeparator)}${opt(",", tr("comma"), s.decimalSeparator)}</select></div>
    <div class="row"><label>${esc(tr("groupSep"))}</label><select id="sGroup">
      ${opt("", tr("gNone"), s.groupingSeparator)}${opt(" ", tr("gSpace"), s.groupingSeparator)}${opt(",", tr("gComma"), s.groupingSeparator)}${opt(".", tr("gDot"), s.groupingSeparator)}${opt("'", tr("gApos"), s.groupingSeparator)}</select></div>
    <div class="row"><label>${esc(tr("decimalsW"))}</label><input type="number" id="sDecimals" min="0" max="10" value="${s.decimals}"></div>
    ${chk("sTrim", tr("trimZeros"), s.trimZeros)}
    <div class="row"><label>${esc(tr("dateFormat"))}</label><select id="sDate">${opt("dmy", "31.12.2026", s.dateFormat || "dmy")}${opt("mdy", "12/31/2026", s.dateFormat || "dmy")}${opt("ymd", "2026-12-31", s.dateFormat || "dmy")}</select></div>
    <p class="muted">${esc(tr("inputNote"))}</p>
    <div class="row"><label>${esc(tr("example"))}</label><span id="sPreview" style="color:var(--res);font-family:var(--font)"></span></div>
    <div class="group">${esc(tr("font"))}</div>
    <div class="row"><label>${esc(tr("font"))}</label><input type="text" id="sFont" list="fontList" placeholder="Cascadia Mono" value="${esc(s.fontFamily)}">
      <datalist id="fontList">${fonts.map((f) => `<option value="${esc(f)}">`).join("")}</datalist></div>
    <div class="row"><label>${esc(tr("fontSize"))}</label><input type="number" id="sSize" min="10" max="40" value="${s.fontSize}"></div>
    <div class="group">${esc(tr("rates"))}</div>
    ${chk("sNBU", tr("useNBU"), s.useNBU)}
    <div class="row"><label id="sRates">${esc(ratesStatusText())}</label><button class="btn" id="sRefresh">${esc(tr("refreshNow"))}</button></div>
    <p class="muted">${esc(tr("ratesSources"))}</p>
    <div class="group desk">${esc(tr("updates"))}</div>
    <div class="row desk"><label id="sUpd">${esc(updateLabel())}</label><button class="btn" id="sUpdBtn">${esc(update ? tr("updInstall") : tr("updCheck"))}</button></div>
    <div class="group"></div>
    ${P.store ? `<p class="muted">${esc(tr("moreApps"))}</p>` : `
    <div class="row"><button class="btn" id="sDonate">${esc(tr("donate"))}</button></div>
    <p class="muted">${esc(tr("donateNote"))}</p>
    <div class="row"><button class="btn" id="sSite">${esc(tr("moreApps"))}</button></div>`}`;
  const preview = () => { $("sPreview").textContent = engine.number(1234567.5, s.decimals) + "   ·   " + engine.number(0.125, s.decimals); };
  preview();
  P.getAutostart().then((on) => { const el = $("sAuto"); if (el) el.checked = on; });

  const changed = () => { applySettings(); saveSettings(); preview(); };
  $("sLang").onchange = (e) => { s.language = e.target.value; changed(); renderPanel(); };
  $("sDec").onchange = (e) => { s.decimalSeparator = e.target.value; if (s.groupingSeparator === s.decimalSeparator) { s.groupingSeparator = s.decimalSeparator === "," ? " " : ","; $("sGroup").value = s.groupingSeparator; } changed(); };
  $("sGroup").onchange = (e) => { s.groupingSeparator = e.target.value; if (s.groupingSeparator === s.decimalSeparator) { s.groupingSeparator = s.decimalSeparator === "," ? " " : ","; e.target.value = s.groupingSeparator; } changed(); };
  $("sDecimals").oninput = (e) => { s.decimals = Math.max(0, Math.min(10, parseInt(e.target.value) || 0)); changed(); };
  $("sTrim").onchange = (e) => { s.trimZeros = e.target.checked; changed(); };
  $("sDate").onchange = (e) => { s.dateFormat = e.target.value; changed(); };
  $("sFont").oninput = (e) => { s.fontFamily = e.target.value.trim(); changed(); };
  $("sSize").oninput = (e) => { s.fontSize = Math.max(10, Math.min(40, parseInt(e.target.value) || 15)); changed(); };
  $("sTop").onchange = (e) => { s.alwaysOnTop = e.target.checked; P.setAlwaysOnTop(s.alwaysOnTop); saveSettings(); };
  $("sBlur").onchange = (e) => { s.hideOnBlur = e.target.checked; saveSettings(); };
  $("sHints").onchange = (e) => { s.showHints = e.target.checked; changed(); };
  $("sAsk").onchange = (e) => { s.askBeforeClear = e.target.checked; changed(); };
  $("sLast").onchange = (e) => { s.lastLinesOnly = e.target.checked; changed(); updateAir(); };
  $("sAuto").onchange = (e) => { P.setAutostart(e.target.checked).catch(() => { e.target.checked = !e.target.checked; }); };
  $("sNBU").onchange = (e) => { s.useNBU = e.target.checked; rates.setUseNBU(s.useNBU); pins.clearRates(); changed(); $("sRates").textContent = ratesStatusText(); };
  $("sRefresh").onclick = () => refreshRates(true);
  $("sUpdBtn").onclick = () => (update ? installUpdate() : checkForUpdate(true));
  if ($("sDonate")) $("sDonate").onclick = () => P.openDonate().catch(() => {});
  if ($("sSite")) $("sSite").onclick = () => P.openSite().catch(() => {});
  $("sHotkey").onclick = (e) => {
    recording = !recording;
    e.target.classList.toggle("rec", recording);
    e.target.textContent = recording ? tr("pressKeys") : s.hotkey;
  };
}

document.addEventListener("keydown", async (e) => {
  if (!recording) return;
  e.preventDefault();
  e.stopPropagation();
  const btn = $("sHotkey");
  if (e.key === "Escape") { recording = false; if (btn) { btn.classList.remove("rec"); btn.textContent = settings.hotkey; } return; }
  const accel = accelFromEvent(e);
  if (!accel) return;
  recording = false;
  const old = settings.hotkey;
  try {
    await P.setHotkey(accel);
    settings.hotkey = accel;
    saveSettings();
  } catch {
    await P.setHotkey(old).catch(() => {});
    flashStatus(tr("hotkeyBusy", accel));
  }
  if (btn) { btn.classList.remove("rec"); btn.textContent = settings.hotkey; }
  updateStatus();
}, true);

// ───────────────────────── Settings application ─────────────────────────

let appliedLang = null;

// The examples block, if nobody edited it, follows the new language (Ctrl+Z brings it back).
function retranslateExamples() {
  const cur = L10n.lang, sheets = [];
  for (const l of ["ru", "en", "uk", "es", "fr"]) { L10n.lang = l; sheets.push(welcomeLines()); }
  L10n.lang = cur;
  const t = replaceExampleBlock(ta.value, sheets, LEGACY_EXAMPLE_LINES, welcomeText());
  if (t != null) replaceRange(0, ta.value.length, t);
}

function applySettings() {
  L10n.lang = resolveLang(settings.language, navigator.languages || []);
  if (appliedLang && appliedLang !== L10n.lang) retranslateExamples();
  appliedLang = L10n.lang;
  document.documentElement.lang = L10n.lang;
  engine.settings = {
    decimalSeparator: settings.decimalSeparator, groupingSeparator: settings.groupingSeparator,
    decimals: settings.decimals, trimZeros: settings.trimZeros, dateFormat: settings.dateFormat || "dmy",
  };
  const root = document.documentElement.style;
  root.setProperty("--size", settings.fontSize + "px");
  if (settings.fontFamily) root.setProperty("--font", `"${settings.fontFamily}", "Cascadia Mono", Consolas, monospace`);
  else root.removeProperty("--font");
  $("btnHelp").title = tr("btnHelp");
  $("btnHistory").title = tr("btnHistory");
  $("btnSettings").title = tr("btnSettings");
  P.setTrayLabels([tr("trayShow"), tr("settings…"), tr("trayQuit")]).catch(() => {});
  if (mobile) mobile.rebuild();
  recalc();
}

function ratesStatusText() {
  let s = rates.updated ? tr("ratesUpdated", ratesTimeText()) : tr("ratesNotLoaded");
  if (settings.useNBU && rates.nbuDate) s += " · " + tr("nbuOn", rates.nbuDate);
  return s;
}

let refreshing = false;
async function refreshRates(manual = false) {
  if (refreshing) return;
  refreshing = true;
  if (manual && $("sRates")) $("sRates").textContent = tr("updating");
  const ok = await rates.refresh(P.fetchJSON).catch(() => false);
  refreshing = false;
  if (ok) saveJSON("rates.json", rates.toJSON());
  else if (manual) flashStatus(tr("ratesFailed"));
  if ($("sRates")) $("sRates").textContent = ratesStatusText();
  recalc();
}

// ───────────────────────── Events ─────────────────────────

ta.addEventListener("input", () => { completion = null; onInput(); });
ta.addEventListener("keyup", updateStatus);
document.addEventListener("selectionchange", () => { if (document.activeElement === ta) updateStatus(); });
// The press must not take the focus (and the selection) away from the sheet.
$("total").addEventListener("pointerdown", (e) => e.preventDefault());
$("total").addEventListener("mousedown", (e) => e.preventDefault());
$("total").addEventListener("click", copyTotal);
for (const id of ["btnShare", "shareMenu"]) for (const ev of ["pointerdown", "mousedown"]) $(id).addEventListener(ev, (e) => e.preventDefault());
$("btnShare").addEventListener("click", toggleShare);
document.addEventListener("pointerdown", (e) => { if (!e.target.closest("#shareMenu, #btnShare")) closeShare(); });
ta.addEventListener("click", (e) => {
  // Ctrl+click on an expression copies "expression = result"
  if (e.ctrlKey && !e.shiftKey) { const i = currentLine(); if (results[i] && results[i].display) copyLine(i, true); }
  updateStatus();
});
ta.addEventListener("scroll", () => { ta.scrollTop = 0; });
new ResizeObserver(() => { recalc(); }).observe(wrap);

resultsEl.addEventListener("mousedown", (e) => {
  const el = e.target.closest(".res[data-i]");
  if (!el) return;
  e.preventDefault();
  copyLine(Number(el.dataset.i), e.shiftKey || e.ctrlKey);
});

$("btnHelp").onclick = () => openPanel("help");
$("btnHistory").onclick = () => openPanel("history");
$("btnSettings").onclick = () => openPanel("settings");
$("panelClose").onclick = closePanel;
$("modal").addEventListener("mousedown", (e) => { if (e.target.id === "modal") closePanel(); });
$("panelBody").addEventListener("click", (e) => {
  if (e.target.closest("#demoStart")) { startDemo(); return; }
  const ex = e.target.closest(".ex");
  if (ex) { closePanel(); insertLine(ex.dataset.ex); }
});

document.addEventListener("keydown", (e) => {
  if (recording) return;
  if (demoStep !== null) {
    // During the demo: Enter = next, Esc = skip, nothing else touches the sheet.
    if (e.key === "Enter") { e.preventDefault(); nextDemoStep(); }
    else if (e.key === "Escape") { e.preventDefault(); endDemo(); }
    return;
  }
  const ctrl = e.ctrlKey && !e.altKey;
  const k = e.key;
  // Block browser shortcuts (reload, print, find, zoom…)
  if (k === "F5" || (ctrl && ["r", "R", "p", "P", "f", "F", "g", "G", "j", "J", "u", "U"].includes(k) && !e.shiftKey) || (ctrl && e.shiftKey && (k === "I" || k === "R"))) {
    e.preventDefault();
    if (ctrl && (k === "r" || k === "R")) refreshRates(true);
    return;
  }
  if (k === "F1" || (ctrl && k === "/")) { e.preventDefault(); openPanel("help"); return; }
  if (k === "Escape") { e.preventDefault(); if (panel) closePanel(); else { addHistory(currentLine()); saveSheet(); P.hideWindow(); } return; }
  if (ctrl && k === ",") { e.preventDefault(); openPanel("settings"); return; }
  if (ctrl && (k === "h" || k === "H") && !e.shiftKey) { e.preventDefault(); openPanel("history"); return; }
  if (ctrl && e.shiftKey && e.code === "KeyC") { e.preventDefault(); if (selectedRows()) copyTotal(); else copyLine(currentLine(), true); return; }
  if (ctrl && e.shiftKey && e.code === "KeyA") { e.preventDefault(); copyAll(); return; }
  if (ctrl && e.shiftKey && e.code === "KeyE") { e.preventDefault(); closePanel(); insertLine("\n" + welcomeText()); return; }
  if (ctrl && (k === "k" || k === "K") && !e.shiftKey) { e.preventDefault(); askClear(); return; }
  if (ctrl && (k === "=" || k === "+")) { e.preventDefault(); settings.fontSize = Math.min(40, settings.fontSize + 1); applySettings(); saveSettings(); return; }
  if (ctrl && k === "-") { e.preventDefault(); settings.fontSize = Math.max(10, settings.fontSize - 1); applySettings(); saveSettings(); return; }
  if (ctrl && k === "0") { e.preventDefault(); settings.fontSize = 15; applySettings(); saveSettings(); return; }
  if (document.activeElement !== ta || panel) return;
  // Auto brackets (same rules as the Mac): "(" wraps a selection or becomes "()" unless a number follows;
  // ")" steps over a ")" already there; Backspace in "(|)" removes both.
  if ((k === "(" || k === ")" || k === "Backspace") && !e.ctrlKey && !e.altKey && !e.isComposing) {
    const a = ta.selectionStart, b = ta.selectionEnd, v = ta.value, next = v[b];
    if (k === ")" && a === b && next === ")") { e.preventDefault(); ta.setSelectionRange(a + 1, a + 1); updateStatus(); return; }
    if (k === "Backspace" && a === b && a > 0 && v.slice(a - 1, a + 1) === "()") { e.preventDefault(); replaceRange(a - 1, a + 1, ""); return; }
    if (k === "(") {
      if (a !== b) { e.preventDefault(); replaceRange(a, b, "(" + v.slice(a, b) + ")"); return; }
      if (!(next && /[\p{L}\p{N}($€₴]/u.test(next))) { e.preventDefault(); replaceRange(a, a, "()"); ta.setSelectionRange(a + 1, a + 1); return; }
    }
  }
  if (k === "Tab" && !e.shiftKey) { if (complete()) e.preventDefault(); else { e.preventDefault(); replaceRange(ta.selectionStart, ta.selectionEnd, "    "); } return; }
  if (!e.isComposing && !e.ctrlKey && !e.metaKey && (k === "Enter" || (k.length === 1 && finishesNumber(k)))) fixLeadingZero();
  if (k === "Enter") {
    if (e.shiftKey || e.altKey || e.isComposing) { addHistory(currentLine()); return; } // Shift/Alt+Enter: plain line break
    e.preventDefault();
    sheetEnter();
  }
});

// Enter never splits a line: go to the empty last line of the sheet (adding one if needed).
function sheetEnter() {
  fixLeadingZero();
  addHistory(currentLine());
  if (mobile) { const i = currentLine(); mobile.learn(ta.value.split("\n")[i] ?? "", results[i]); }
  const v = ta.value;
  const last = v.slice(v.lastIndexOf("\n") + 1);
  if (last.trim()) replaceRange(v.length, v.length, "\n");
  else { ta.setSelectionRange(v.length, v.length); updateStatus(); }
  ensureCaretVisible(true);
}

let mobile = null;
if (P.isMobile) {
  mobile = initMobile({
    ta,
    replace: (a, b, text) => {
      if (a === b && a === ta.selectionStart && a === ta.selectionEnd) { fixLeadingZero(); a = b = ta.selectionStart; }
      replaceRange(a, b, text);
    },
    completions: (w) => engine.completions(w),
    hintWords: (w, head, weight) => engine.hintWords(w, head, weight),
    enter: sheetEnter,
    decimal: () => settings.decimalSeparator,
    changed: () => { updateStatus(); ensureCaretVisible(); if (mobile) mobile.suggest(); },
    lookup: (w) => engine.registry.lookup(w),
    unitOf: (left) => {
      const lines = ta.value.slice(0, ta.selectionStart).split("\n");
      lines[lines.length - 1] = left;
      return engine.evaluate(lines).at(-1)?.value?.unit ?? null;
    },
  });
}

window.addEventListener("blur", () => {
  didLeave();
  saveSheet();
  if (settings.hideOnBlur && P.isTauri) setTimeout(() => { if (!document.hasFocus()) P.hideWindow(); }, 150);
});
document.addEventListener("contextmenu", (e) => { if (e.target !== ta) e.preventDefault(); });

P.onEvent("shown", () => { ta.focus(); recalc(); didReturn(); });
window.addEventListener("focus", () => didReturn());
document.addEventListener("visibilitychange", () => { if (document.hidden) { didLeave(); saveSheet(); } else didReturn(); });
window.addEventListener("resize", () => updateAir());
P.onEvent("open-settings", () => openPanel("settings"));
P.onEvent("open-help", () => openPanel("help"));

// ───────────────────────── Startup ─────────────────────────

(async function start() {
  const st = await loadJSON("settings.json");
  if (st) Object.assign(settings, st);
  rates.useNBU = settings.useNBU;
  rates.load(await loadJSON("rates.json"));
  history = (await loadJSON("history.json")) || [];
  pins = new PinStore(await loadJSON("pins.json"));
  applySettings();

  const sheet = await loadJSON("sheet.json");
  if (sheet && typeof sheet.text === "string") {
    ta.value = sheet.text;
    recalc();
    const p = Math.min(sheet.selection || 0, ta.value.length);
    ta.setSelectionRange(p, p);
    requestAnimationFrame(() => { wrap.scrollTop = sheet.scrollY || 0; });
    setTimeout(() => didReturn(true), 60);
  } else {
    // First launch: a clean sheet and the demo lesson instead of a wall of examples.
    if (rates.isStale) await Promise.race([refreshRates(), new Promise((r) => setTimeout(r, 4000))]);
    ta.value = "";
    recalc();
    setTimeout(startDemo, 500);
  }
  ta.focus();

  P.setHotkey(settings.hotkey).catch(() => flashStatus(tr("hotkeyBusy", settings.hotkey)));
  if (settings.alwaysOnTop) P.setAlwaysOnTop(true);
  if (rates.isStale) refreshRates();
  setInterval(() => { if (rates.isStale) refreshRates(); }, 5 * 60 * 1000);

  // Updates: check shortly after start and every 6 hours; click the status line to install.
  appVer = await P.appVersion().catch(() => "");
  // After an update to a new version the demo shows once more.
  if (appVer && appVer !== "dev" && settings.demoVersion !== appVer && sheet && typeof sheet.text === "string") setTimeout(startDemo, 800);
  statusEl.addEventListener("click", () => { if (update && statusEl.className === "upd") installUpdate(); });
  setTimeout(() => checkForUpdate(false), 8000);
  setInterval(() => checkForUpdate(false), 6 * 60 * 60 * 1000);
})();
