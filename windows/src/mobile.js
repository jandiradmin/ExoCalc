// Phone layout (Android): a key bar over the system keyboard, like the iPhone app.
// One key per unit group with the rest behind a long press (a column that opens upward),
// operators, the conversion word and a 123/abc switch for the system keyboard.
import { tr, L10n } from "./engine.js";

const GROUPS = [
  ["kgMoney", "$", ["€", "₴", "£", "¥", "chf", "pln"]],
  ["kgCrypto", "BTC", ["ETH", "USDT", "SOL", "TON", "DOGE"]],
  ["kgLength", "km", ["m", "cm", "mm", "mi", "yd", "ft", "inch"]],
  ["kgMass", "kg", ["g", "t", "lb", "oz"]],
  ["kgVolume", "l", ["ml", "m³", "gal", "qt", "pt", "cup"]],
  ["kgTime", "h", ["min", "s", "day", "week", "month", "year"]],
  ["kgSpeed", "km/h", ["m/s", "mph", "kn"]],
  ["kgTemp", "°C", ["°F", "K"]],
  ["kgArea", "m²", ["km²", "ha", "acre", "ft²"]],
  ["kgData", "GB", ["MB", "KB", "TB", "Mb", "bit"]],
  ["kgOther", "l/100km", ["mpg", "km/l", "kWh", "kcal", "hp", "kW", "bar", "psi"]],
];
const SYMBOLS = new Set(["$", "€", "₴", "£", "¥"]);
const UNITS = new Set(GROUPS.flatMap(([, m, r]) => [m, ...r]));

const conv = () => ({ ru: "в", uk: "у", en: "in" })[L10n.lang] || "en";
const ofWord = () => ({ ru: "от", uk: "від", en: "of" })[L10n.lang] || "de";
const atWord = () => (L10n.lang === "ru" || L10n.lang === "uk" ? "при" : "at");
const WORDS = () => new Set([conv(), ofWord(), atWord()]);

function alts(k) {
  const g = GROUPS.find((x) => x[1] === k);
  if (g) return g[2];
  if (k === "^") return ["√"];
  if (k === conv()) return [atWord(), ofWord()];
  return [];
}

function keyText(k) {
  switch (k) {
    case "÷": return " / ";
    case "×": return " * ";
    case "−": return " - ";
    case "+": return " + ";
    case "=": return " = ";
    case "√": return "√";
    default:
      if (WORDS().has(k)) return ` ${k} `;
      if (UNITS.has(k) && !SYMBOLS.has(k)) return " " + k;
      return k;
  }
}

/**
 * @param {object} o
 * @param {HTMLTextAreaElement} o.ta
 * @param {(a:number,b:number,s:string)=>void} o.replace  replaces a range and recalculates
 * @param {(word:string)=>string[]} o.completions
 * @param {()=>void} o.enter  Enter key behaviour of the sheet
 */
export function initMobile(o) {
  const { ta } = o;
  document.body.classList.add("mobile");
  ta.setAttribute("inputmode", "decimal");
  ta.setAttribute("enterkeyhint", "enter");

  const bar = document.createElement("div");
  bar.id = "keys";
  bar.innerHTML = `<div id="hintRow"></div><div id="unitRow"></div><div id="opRow"></div>`;
  document.body.appendChild(bar);
  // The sheet and the status line end where the key bar starts.
  new ResizeObserver(() => document.body.style.setProperty("--keysh", bar.offsetHeight + "px")).observe(bar);
  const hintRow = bar.querySelector("#hintRow"), unitRow = bar.querySelector("#unitRow"), opRow = bar.querySelector("#opRow");

  // Keys never take the focus away from the sheet (the keyboard stays up).
  bar.addEventListener("pointerdown", (e) => e.preventDefault());
  bar.addEventListener("mousedown", (e) => e.preventDefault());

  function insert(k) {
    let s = keyText(k);
    const a = ta.selectionStart, b = ta.selectionEnd, before = ta.value.slice(0, a);
    if (s.startsWith(" ") && (/[\s(]$/.test(before) || before === "")) s = s.slice(1);
    if (s.endsWith(" ") && ta.value[b] === " ") s = s.slice(0, -1);
    o.replace(a, b, s);
    if (navigator.vibrate) navigator.vibrate(8);
  }

  // ── Long press: a column of alternatives above the key; slide up to pick, release to insert.
  let pop = null;
  function openPop(btn, options) {
    closePop();
    const r = btn.getBoundingClientRect();
    pop = document.createElement("div");
    pop.className = "pop";
    const list = [btn.dataset.k, ...options];
    list.forEach((t, i) => {
      const c = document.createElement("div");
      c.textContent = t;
      c.dataset.k = t;
      if (i === 0) c.classList.add("sel");
      pop.prepend(c);   // first option right above the finger, the rest higher up
    });
    document.body.appendChild(pop);
    const w = Math.max(r.width, 64);
    pop.style.width = w + "px";
    pop.style.left = Math.min(window.innerWidth - w - 4, Math.max(4, r.left + r.width / 2 - w / 2)) + "px";
    pop.style.bottom = (window.innerHeight - r.top + 6) + "px";
    pop._cells = [...pop.children].reverse();
  }
  function trackPop(y) {
    if (!pop) return;
    let sel = 0;
    pop._cells.forEach((c, i) => { const r = c.getBoundingClientRect(); if (y < r.bottom) sel = i; });
    pop._cells.forEach((c, i) => c.classList.toggle("sel", i === sel));
    if (pop._sel !== sel && navigator.vibrate) navigator.vibrate(5);
    pop._sel = sel;
  }
  function closePop() { if (pop) { pop.remove(); pop = null; } }

  function makeKey(k, { caption = "", cls = "", action = null } = {}) {
    const b = document.createElement("button");
    b.type = "button";
    b.className = "key " + cls;
    b.dataset.k = k;
    b.innerHTML = (caption ? `<small>${caption}</small>` : "") + `<span>${k}</span>`;
    let timer = null, long = false, startY = 0;
    b.addEventListener("touchstart", (e) => {
      long = false; startY = e.touches[0].clientY;
      const opts = action ? [] : alts(k);
      if (opts.length) timer = setTimeout(() => { long = true; openPop(b, opts); if (navigator.vibrate) navigator.vibrate(12); }, 320);
      b.classList.add("down");
    }, { passive: true });
    b.addEventListener("touchmove", (e) => {
      if (long) { e.preventDefault(); trackPop(e.touches[0].clientY); }
      else if (Math.abs(e.touches[0].clientY - startY) > 12) { clearTimeout(timer); }
    }, { passive: false });
    b.addEventListener("touchend", (e) => {
      e.preventDefault();
      clearTimeout(timer);
      b.classList.remove("down");
      if (long) {
        const c = pop && pop._cells[pop._sel || 0];
        if (c) insert(c.dataset.k);
        closePop();
        return;
      }
      if (unitRow._scrolled) return;
      action ? action() : insert(k);
    });
    b.addEventListener("touchcancel", () => { clearTimeout(timer); closePop(); b.classList.remove("down"); });
    // Mouse (emulator / Chromebook)
    b.addEventListener("click", (e) => { if (e.pointerType !== "touch" && e.detail) { action ? action() : insert(k); } });
    return b;
  }

  // Horizontal scrolling of the unit row must not type a key.
  unitRow.addEventListener("scroll", () => { unitRow._scrolled = true; clearTimeout(unitRow._t); unitRow._t = setTimeout(() => { unitRow._scrolled = false; }, 120); }, { passive: true });

  let alpha = false;
  function setKeyboard(a) {
    alpha = a;
    ta.setAttribute("inputmode", a ? "text" : "decimal");
    // The keyboard picks up the new mode only after a refocus.
    const s = ta.selectionStart, e = ta.selectionEnd;
    ta.blur();
    setTimeout(() => { ta.focus(); ta.setSelectionRange(s, e); }, 30);
    build();
  }

  function build() {
    unitRow.innerHTML = "";
    for (const [cap, main] of GROUPS) unitRow.appendChild(makeKey(main, { caption: tr(cap), cls: "unit" }));
    opRow.innerHTML = "";
    const c = conv();
    opRow.appendChild(makeKey(alpha ? "123" : "abc", { cls: "mode", action: () => setKeyboard(!alpha) }));
    for (const k of ["+", "−", "×", "÷", "^", "(", ")", "%"]) opRow.appendChild(makeKey(k, { cls: "op" }));
    opRow.appendChild(makeKey(c, { caption: `${atWord()} ${ofWord()}`, cls: "word" }));
    opRow.appendChild(makeKey("⏎", { cls: "enter", action: o.enter }));
    suggest();
  }

  // ── Hints while typing: completions of the word under the caret, units after the conversion word.
  function suggest() {
    const before = ta.value.slice(0, ta.selectionStart);
    const line = before.slice(before.lastIndexOf("\n") + 1);
    let items = [], replaceLen = 0;
    const m = line.match(/[\p{L}_°µ][\p{L}\p{N}_²³/]*$/u);
    if (m && !WORDS().has(m[0])) {
      items = o.completions(m[0]).filter((w) => w !== m[0]).slice(0, 12);
      replaceLen = m[0].length;
    } else if (new RegExp(`\\s(${[...WORDS()].join("|")})\\s*$`, "u").test(line)) {
      const used = GROUPS.find(([, mm, r]) => [mm, ...r].some((u) => new RegExp(`(^|[\\s\\d])${u.replace(/[.*+?^${}()|[\]\\/]/g, "\\$&")}(\\s|$)`, "u").test(line)));
      items = used ? [used[1], ...used[2]] : [];
    }
    hintRow.innerHTML = "";
    hintRow.hidden = !items.length;
    for (const w of items) {
      const c = document.createElement("button");
      c.type = "button";
      c.className = "chip";
      c.textContent = w;
      c.addEventListener("click", () => {
        const p = ta.selectionStart;
        const s = replaceLen ? w : (/\s$/.test(ta.value.slice(0, p)) ? w : " " + w);
        o.replace(p - replaceLen, p, s + " ");
        suggest();
      });
      hintRow.appendChild(c);
    }
  }

  ta.addEventListener("input", suggest);
  document.addEventListener("selectionchange", () => { if (document.activeElement === ta) suggest(); });

  build();
  return { rebuild: build, suggest };
}
