// Phone layout (Android), the same as the iPhone app:
// "123" mode — our own keypad instead of the system keyboard, two pages of 4 rows
//   (digits; units and signs), a top bar with abc / undo / hints / hide;
// "abc" mode — the system keyboard with the top bar scrolling extra keys over it.
// Long press opens a column of alternatives above the key; slide up to pick, release to insert.
import { tr, L10n } from "./engine.js";

const GROUPS = [
  ["kgMoney", "USD", ["EUR", "UAH", "GBP", "PLN", "CHF", "CAD", "AUD", "CZK", "RON", "MDL", "SEK", "DKK", "NOK", "MXN", "JPY", "CNY"]],
  ["kgCrypto", "BTC", ["ETH", "USDT", "SOL", "TON", "DOGE"]],
  ["kgLength", "mm", ["cm", "m", "km", "inch", "ft", "yd", "mi"]],
  ["kgMass", "kg", ["g", "t", "lb", "oz"]],
  ["kgVolume", "l", ["ml", "m³", "gal", "qt", "pt", "cup"]],
  ["kgTime", "h", ["min", "s", "day", "week", "month", "year"]],
  ["kgSpeed", "km/h", ["m/s", "mph", "kn"]],
  ["kgTemp", "°C", ["°F", "K"]],
  ["kgArea", "m²", ["km²", "ha", "acre", "ft²"]],
  // Inch fractions: "2¾″", "10 mm in in ¹⁄₁₆" (answer like a tape measure).
  ["kgFrac", "¹⁄₁₆", ["⅛", "¼", "⅜", "½", "⅝", "¾", "⅞", "¹⁄₃₂", "″", "′"]],
  ["kgOther", "l/100km", ["mpg", "km/l", "kWh", "kcal", "hp", "kW", "bar", "psi", "GB", "MB", "KB", "TB", "Mb", "bit"]],
];
const FRAC = GROUPS.find((g) => g[0] === "kgFrac").slice(1).flat();
const SYMBOLS = new Set(["$", "€", "₴", "£", "¥", "″", "′"]);
const UNITS = new Set(GROUPS.flatMap(([, m, r]) => [m, ...r]));
const group = (k) => GROUPS.find((g) => g[1] === k);

const conv = () => ({ ru: "в", uk: "у", en: "in" })[L10n.lang] || "en";
const ofWord = () => ({ ru: "от", uk: "від", en: "of" })[L10n.lang] || "de";
const atWord = () => (L10n.lang === "ru" || L10n.lang === "uk" ? "при" : "at");
const WORDS = () => new Set([conv(), ofWord(), atWord()]);

/** Alternatives behind a long press. `bar`: the strip over the text keyboard, where every sign has its own key. */
function alts(k, bar) {
  const g = group(k);
  if (g) return [g[1], ...g[2]];   // the key itself first, selected
  switch (k) {
    case "0": return ["00", "000"];
    case "÷": return bar ? [] : [":"];
    case "×": return bar ? [] : ["^", "√"];
    case "+": return bar ? [] : ["="];
    case "^": return ["√"];
    default: return k === conv() ? [atWord(), ofWord()] : [];
  }
}
const caption = (k, opts) => (group(k) ? tr(group(k)[0]) : opts.join(" "));

function keyText(k) {
  switch (k) {
    case "÷": return " / ";
    case "×": return " * ";
    case "−": return " - ";
    case "+": return " + ";
    case "=": return " = ";
    case "#": return "# ";
    case "␣": return " ";
    default:
      if (WORDS().has(k)) return ` ${k} `;
      if (UNITS.has(k) && !SYMBOLS.has(k)) return " " + k;
      return k;
  }
}

const vib = (ms) => { if (navigator.vibrate) navigator.vibrate(ms); };

// What the user writes most, kept between launches (port of HintMemory in iOS Suggest.swift):
// units after a number ("u:mm"), and what a unit and its kind are converted to ("t:bbl>l", "d:volume>l").
// Older use fades a little with each new line.
const memory = (() => {
  const KEY = "exocalc:hintUse";
  let use = {};
  try { use = JSON.parse(localStorage.getItem(KEY) || "{}") || {}; } catch { use = {}; }
  return {
    learn(keys) {
      if (!keys.length) return;
      for (const k in use) use[k] *= 0.97;
      for (const k of new Set(keys)) use[k] = (use[k] || 0) + 1;
      let list = Object.entries(use).filter(([, v]) => v > 0.05);
      if (list.length > 300) list = list.sort((a, b) => b[1] - a[1]).slice(0, 300);
      use = Object.fromEntries(list);
      localStorage.setItem(KEY, JSON.stringify(use));
    },
    /** What is stored under `prefix`, the most used first. */
    top(prefix) {
      return Object.entries(use).filter(([k]) => k.startsWith(prefix))
        .sort((a, b) => b[1] - a[1] || (a[0] < b[0] ? -1 : 1)).map(([k]) => k.slice(prefix.length));
    },
    /** Completions with the ones the user writes first; the rest keep their order. */
    /** How much a word is written (as a unit after a number or as a conversion target). */
    weight(x) {
      return Object.entries(use).reduce((s, [k, v]) => s + (k.endsWith(":" + x) || k.endsWith(">" + x) ? v : 0), 0);
    },
  };
})();
const CONV_WORDS = new Set(["in", "to", "as", "into", "в", "во", "у", "en"]);


/**
 * @param {object} o
 * @param {HTMLTextAreaElement} o.ta
 * @param {(a:number,b:number,s:string)=>void} o.replace  replaces a range and recalculates
 * @param {(word:string)=>string[]} o.completions
 * @param {(word:string, head:string, weight:(w:string)=>number)=>string[]} o.hintWords  completions as hints, one per unit
 * @param {()=>void} o.enter  Enter key behaviour of the sheet
 * @param {()=>string} o.decimal  decimal separator from the settings
 * @param {()=>void} o.changed  after the caret moved or text changed without input events
 * @param {(s:string)=>({id:string,dim:string}|null)} o.lookup  a unit by name
 * @param {(left:string)=>({id:string,dim:string}|null)} o.unitOf  unit of the left part of a conversion on the caret's line
 */
export function initMobile(o) {
  const { ta } = o;
  document.body.classList.add("mobile");
  ta.setAttribute("enterkeyhint", "enter");

  let numeric = localStorage.getItem("exocalc:numeric") !== "0";
  let page = 0;

  const bar = document.createElement("div");
  bar.id = "keys";
  bar.innerHTML = `<div id="topRow"><span id="topLeft"></span><div id="strip"></div><div id="hintRow"></div><span id="topRight"></span></div><div id="pad"></div><div id="dots"><i></i><i></i></div>`;
  document.body.appendChild(bar);
  const $ = (s) => bar.querySelector(s);
  const strip = $("#strip"), hintRow = $("#hintRow"), pad = $("#pad"), dots = $("#dots"), topLeft = $("#topLeft"), topRight = $("#topRight");

  // The sheet and the status line end where the keys start.
  new ResizeObserver(() => document.body.style.setProperty("--keysh", (bar.hidden ? 0 : bar.offsetHeight) + "px")).observe(bar);

  // Keys never take the focus away from the sheet.
  bar.addEventListener("pointerdown", (e) => e.preventDefault());
  bar.addEventListener("mousedown", (e) => e.preventDefault());

  // ── Editing helpers
  function insert(k) {
    let s = keyText(k);
    const a = ta.selectionStart, b = ta.selectionEnd, before = ta.value.slice(0, a);
    // Inch fraction key: after a number or at the start it is an amount ("2¾″"),
    // after a word it is the precision of the answer ("10 mm in in ¹⁄₁₆").
    if (FRAC.includes(k) && !SYMBOLS.has(k)) {
      const left = before.slice(before.lastIndexOf("\n") + 1).trimEnd();
      if (!/[\p{L}″′)]$/u.test(left)) s += "″";
      if (/\p{N}$/u.test(before)) s = s.trim();   // "2" + "¾" → "2¾"
    }
    if (s.startsWith(" ") && (/[\s(]$/.test(before) || before === "")) s = s.slice(1);
    if (s.endsWith(" ") && ta.value[b] === " ") s = s.slice(0, -1);
    o.replace(a, b, s);
  }

  function backspace() {
    const a = ta.selectionStart, b = ta.selectionEnd;
    if (a !== b) { o.replace(a, b, ""); return; }
    if (a === 0) return;
    const v = ta.value;
    if (v.slice(a - 1, a + 1) === "()") { o.replace(a - 1, a + 1, ""); return; }
    // Whole surrogate pair (emoji, ₿…) at once.
    const n = /[\uDC00-\uDFFF]/.test(v[a - 1]) && a > 1 ? 2 : 1;
    o.replace(a - n, a, "");
  }

  /** One "( )" key that guesses which bracket is meant (same rules as the iPhone). */
  function smartParen() {
    const a = ta.selectionStart, b = ta.selectionEnd, v = ta.value;
    if (a !== b) { o.replace(a, b, "(" + v.slice(a, b) + ")"); return; }
    const start = v.lastIndexOf("\n", a - 1) + 1;
    const line = v.slice(start, a);
    const open = (line.match(/\(/g) || []).length - (line.match(/\)/g) || []).length;
    const prev = line[line.length - 1], next = v[a];
    const closable = !!prev && (/[\p{L}\p{N})%.!]/u.test(prev));
    if (closable && open > 0 && next === ")") { ta.setSelectionRange(a + 1, a + 1); o.changed(); return; }
    if (next && /[\p{L}\p{N}($€₴]/u.test(next)) { o.replace(a, a, "("); return; }
    if (closable && open > 0) { o.replace(a, a, ")"); return; }
    if (closable) {
      // Nothing open: close here and open at the start of the expression ("88 + 6" → "(88 + 6)").
      const eq = line.lastIndexOf("=");
      let at = eq < 0 ? 0 : eq + 1;
      while (line[at] === " ") at++;
      o.replace(start, a, line.slice(0, at) + "(" + line.slice(at) + ")");
      return;
    }
    o.replace(a, a, "()");
    ta.setSelectionRange(a + 1, a + 1);
    o.changed();
  }

  function press(k) {
    switch (k) {
      case "#+=": case "123p": flip(1); return;
      case "⌫": backspace(); return;
      case "⏎": o.enter(); return;
      case "( )": smartParen(); return;
      default: insert(k);
    }
  }

  // ── Long-press column
  let pop = null;
  function openPop(btn, options) {
    closePop();
    const r = btn.getBoundingClientRect();
    pop = document.createElement("div");
    pop.className = "pop";
    const list = [btn.dataset.k, ...options.filter((x) => x !== btn.dataset.k)];
    const rows = Math.min(6, list.length), cols = Math.ceil(list.length / rows);
    const w = Math.max(r.width, list.some((t) => t.length > 4) ? 76 : 56);
    pop.style.gridTemplateColumns = `repeat(${cols}, ${w}px)`;
    pop.style.gridTemplateRows = `repeat(${rows}, 44px)`;
    pop._cells = [];
    list.forEach((t, i) => {
      const c = document.createElement("div");
      c.textContent = t;
      c.dataset.k = t;
      // Filled bottom-up: the key itself right above the finger, sliding up picks the next.
      c.style.gridColumn = String(Math.floor(i / rows) + 1);
      c.style.gridRow = String(rows - (i % rows));
      pop.appendChild(c);
      pop._cells.push(c);
    });
    document.body.appendChild(pop);
    const pw = cols * w;
    pop.style.left = Math.min(window.innerWidth - pw - 4, Math.max(4, r.left + r.width / 2 - w / 2)) + "px";
    pop.style.bottom = (window.innerHeight - r.top + 6) + "px";
    select(0);
  }
  function select(i) {
    if (!pop) return;
    pop._cells.forEach((c, j) => c.classList.toggle("sel", j === i));
    if (pop._sel !== undefined && pop._sel !== i) vib(5);
    pop._sel = i;
  }
  function trackPop(x, y) {
    if (!pop) return;
    let best = pop._sel, bd = Infinity;
    pop._cells.forEach((c, i) => {
      const r = c.getBoundingClientRect();
      const d = Math.hypot(Math.max(r.left - x, 0, x - r.right), Math.max(r.top - y, 0, y - r.bottom));
      if (d < bd) { bd = d; best = i; }
    });
    select(best);
  }
  function closePop() { if (pop) { pop.remove(); pop = null; } }

  // ── Caret drag on the space bar or "0" (like the iPhone)
  function moveCaret(dx, dy, st) {
    const v = ta.value;
    let p = st.pos;
    const lines = Math.trunc(dy / 28), chars = Math.trunc(dx / 11);
    if (lines) {
      const ls = v.lastIndexOf("\n", p - 1) + 1, col = p - ls;
      let s = ls;
      if (lines > 0) for (let i = 0; i < lines; i++) { const n = v.indexOf("\n", s); if (n < 0) break; s = n + 1; }
      else for (let i = 0; i < -lines; i++) { if (s === 0) break; s = v.lastIndexOf("\n", s - 2) + 1; }
      const e = v.indexOf("\n", s);
      p = Math.min(s + col, e < 0 ? v.length : e);
    }
    p = Math.max(0, Math.min(v.length, p + chars));
    if (p !== ta.selectionStart || p !== ta.selectionEnd) {
      ta.setSelectionRange(p, p);
      vib(4);
      o.changed();
    }
  }

  // ── Keys
  function makeKey(k, { cls = "", bar = false, label = k } = {}) {
    const b = document.createElement("button");
    b.type = "button";
    b.className = "key " + cls + (label.length > 5 ? " xlong" : label.length > 3 ? " long" : "");
    b.dataset.k = k;
    const opts = alts(k, bar);
    const cap = opts.length ? caption(k, opts) : "";
    // One or two signs go to the top corners (left and right) so they do not sit on each other;
    // a group name stays in the middle.
    const corners = !group(k) && opts.length && opts.length <= 2;
    const hint = !cap ? "" : corners
      ? (opts.length === 2 ? `<small class="cl">${opts[0]}</small><small class="cr">${opts[1]}</small>` : `<small class="cr">${opts[0]}</small>`)
      : `<small>${cap}</small>`;
    if (corners) b.classList.add("corners");
    b.innerHTML = hint + `<span>${label}</span>`;

    let timer = null, rep = null, long = false, sx = 0, sy = 0, drag = null, moved = false;
    const caretKey = k === "␣" || k === "0";
    b.addEventListener("touchstart", (e) => {
      const t = e.touches[0];
      long = false; moved = false; drag = null; sx = t.clientX; sy = t.clientY;
      b.classList.add("down");
      vib(6);
      if (k === "⌫") {
        press(k);
        timer = setTimeout(() => { rep = setInterval(() => press(k), 80); }, 450);
        return;
      }
      if (opts.length) timer = setTimeout(() => { long = true; openPop(b, opts); vib(12); }, 350);
    }, { passive: true });
    b.addEventListener("touchmove", (e) => {
      const t = e.touches[0];
      const dx = t.clientX - sx, dy = t.clientY - sy;
      if (long) { e.preventDefault(); trackPop(t.clientX, t.clientY); return; }
      // A sideways swipe over the keypad turns the page (two pages, so it goes round either way).
      if (!caretKey && !drag && b.closest("#pad") && (swipe.on || (Math.abs(dx) > 24 && Math.abs(dx) > Math.abs(dy) * 1.5))) {
        e.preventDefault();
        clearTimeout(timer); clearInterval(rep);
        if (!swipe.on) { swipe.on = true; swipe.t = e.timeStamp; b.classList.remove("down"); }
        swipe.dx = dx; swipe.dt = e.timeStamp - swipe.t;
        pad.style.transition = "none";
        pad.style.transform = `translateX(${dx * 0.5}px)`;
        return;
      }
      if (Math.hypot(dx, dy) > 10) {
        moved = true;
        clearTimeout(timer);
        if (caretKey) {
          e.preventDefault();
          if (!drag) drag = { pos: ta.selectionEnd };
          moveCaret(dx, dy, drag);
        }
      }
    }, { passive: false });
    const end = (e, cancel) => {
      if (e.cancelable) e.preventDefault();
      clearTimeout(timer); clearInterval(rep);
      b.classList.remove("down");
      if (swipe.on) {
        swipe.on = false;
        const fast = Math.abs(swipe.dx) / Math.max(1, swipe.dt) > 0.6;
        if (!cancel && (Math.abs(swipe.dx) > pad.offsetWidth * 0.18 || fast)) flip(swipe.dx < 0 ? 1 : -1, true);
        else { pad.style.transition = "transform .2s"; pad.style.transform = ""; }
        return;
      }
      if (k === "⌫") return;
      if (long) {
        const c = !cancel && pop && pop._cells[pop._sel || 0];
        if (c) insert(c.dataset.k);
        closePop();
        return;
      }
      if (cancel || drag || (moved && b.closest("#strip"))) return;
      press(k);
    };
    b.addEventListener("touchend", (e) => end(e, false));
    b.addEventListener("touchcancel", (e) => end(e, true));
    // Mouse (Chromebook, emulator)
    b.addEventListener("click", (e) => { if (!("ontouchstart" in window)) press(k); });
    return b;
  }

  function plainKey(label, action, cls = "") {
    const b = document.createElement("button");
    b.type = "button";
    b.className = "key " + cls;
    b.innerHTML = `<span>${label}</span>`;
    b.addEventListener("click", action);
    return b;
  }

  // ── Page swipe
  const swipe = { on: false, dx: 0, dt: 0, t: 0 };

  /** Turns the page with a slide: `dir` 1 = the new page comes from the right. */
  function flip(dir, fromSwipe) {
    vib(8);
    const w = pad.offsetWidth || 360;
    pad.style.transition = "transform .13s ease-in";
    pad.style.transform = `translateX(${-dir * w}px)`;
    setTimeout(() => {
      page = page ? 0 : 1;
      buildPad();
      pad.style.transition = "none";
      pad.style.transform = `translateX(${dir * w}px)`;
      void pad.offsetWidth;
      pad.style.transition = "transform .17s ease-out";
      pad.style.transform = "";
    }, fromSwipe ? 90 : 130);
  }
  dots.addEventListener("click", () => flip(1));
  dots.addEventListener("touchend", (e) => { e.preventDefault(); flip(1); });

  // ── Demo lesson: the keypad shows a hold on "0", a swipe, a hold on "kg" and a swipe back, round and round.
  let showRun = 0, finger = null;
  function showcase(on) {
    const run = ++showRun;
    closePop();
    finger?.remove(); finger = null;
    bar.classList.toggle("demo", on);
    if (!on) { show(document.activeElement === ta); suggest(); return; }
    pad.hidden = false; strip.hidden = true; hintRow.hidden = true;
    if (page) { page = 0; buildPad(); }
    show(true);
    let t = 0;
    const at = (dt, f) => { t += dt; setTimeout(() => { if (showRun === run) f(); }, t * 1000); };
    const keyEl = (k) => pad.querySelector(`[data-k="${CSS.escape(k)}"]`);
    const touch = (x, y) => {
      if (!finger) { finger = document.createElement("div"); finger.className = "finger"; document.body.appendChild(finger); }
      finger.style.transition = "none";
      finger.style.left = x + "px"; finger.style.top = y + "px"; finger.style.opacity = "1";
    };
    const hold = (k, picks) => {
      at(0.5, () => { const r = keyEl(k)?.getBoundingClientRect(); if (r) touch(r.left + r.width / 2, r.top + r.height / 2 + 4); });
      at(0.45, () => { const b = keyEl(k); if (b) { openPop(b, alts(k).filter((x) => x !== k)); vib(12); } });
      for (const i of picks) at(0.6, () => select(i));
      at(0.8, () => { closePop(); if (finger) finger.style.opacity = "0"; });
    };
    const swipeShow = (dir) => {
      at(0.6, () => {
        const r = pad.getBoundingClientRect(), y = r.top + r.height / 2;
        touch(r.left + r.width / 2 + dir * r.width * 0.3, y);
        void finger.offsetWidth;
        finger.style.transition = "left .45s ease-in, opacity .2s .4s";
        finger.style.left = (r.left + r.width / 2 - dir * r.width * 0.3) + "px";
        finger.style.opacity = "0";
      });
      at(0.3, () => flip(dir));
    };
    hold("0", [2]);
    swipeShow(1);
    hold("kg", [3, 4]);
    swipeShow(-1);
    at(1.2, () => showcase(true));
  }

  // ── Keypad pages (the iPhone's 4 rows)
  function buildPad() {
    const sep = o.decimal() === "," ? "," : ".";
    const c = conv();
    const rows = page === 0 ? [
      ["7", "8", "9", "÷", "%"],
      ["4", "5", "6", "×", "( )"],
      ["1", "2", "3", "−", "⌫"],
      ["#+=", "0", sep, "+", "⏎"],
    ] : [
      ["USD", "BTC", "mm", "kg", "^", "%"],
      ["l", "h", "km/h", "°C", "=", ":"],
      ["m²", "¹⁄₁₆", "l/100km", "#", "( )", "⌫"],
      ["123p", c, "␣", "⏎"],
    ];
    pad.innerHTML = "";
    dots.querySelectorAll("i").forEach((d, i) => d.classList.toggle("on", i === page));
    for (const row of rows) {
      const r = document.createElement("div");
      r.className = "prow";
      for (const k of row) {
        const digit = /^[0-9.,]$/.test(k);
        const cls = digit ? "digit" : k === "⏎" ? "enter" : k === "⌫" || k === "#+=" || k === "123p" ? "fn"
          : UNITS.has(k) ? "unit" : WORDS().has(k) ? "word" : "op";
        const b = makeKey(k, { cls: cls + (k === "␣" ? " space" : ""), label: k === "123p" ? "123" : k === "␣" ? "" : k });
        r.appendChild(b);
      }
      pad.appendChild(r);
    }
  }

  // ── Top bar: abc/123, undo, extras strip (text keyboard only) or hints, hide
  function buildTop() {
    topLeft.innerHTML = "";
    topLeft.appendChild(plainKey(numeric ? "abc" : "123", () => setNumeric(!numeric), "fn mode"));
    topLeft.appendChild(plainKey("↶", () => { document.execCommand("undo"); o.changed(); }, "fn"));
    topRight.innerHTML = "";
    topRight.appendChild(plainKey("⌄", () => ta.blur(), "fn"));
    strip.innerHTML = "";
    const c = conv();
    for (const k of [c, ...GROUPS.map((g) => g[1]), "+", "−", "×", "÷", "^", "(", ")", "%", "=", ":", "#"]) {
      const cls = UNITS.has(k) ? "unit" : WORDS().has(k) ? "word" : "op";
      strip.appendChild(makeKey(k, { cls, bar: true }));
    }
  }

  function layout() {
    const hinting = hintRow.childElementCount > 0;
    if (bar.classList.contains("demo")) return;
    pad.hidden = !numeric;
    dots.hidden = !numeric;
    strip.hidden = numeric || hinting;
    hintRow.hidden = !hinting;
  }

  function setNumeric(n) {
    numeric = n;
    localStorage.setItem("exocalc:numeric", n ? "1" : "0");
    ta.setAttribute("inputmode", n ? "none" : "text");
    // The system keyboard picks up the new mode only after a refocus.
    const s = ta.selectionStart, e = ta.selectionEnd;
    ta.blur();
    setTimeout(() => { ta.focus(); ta.setSelectionRange(s, e); show(true); }, 40);
    buildTop();
    layout();
  }

  function show(on) {
    bar.hidden = !on;
    document.body.style.setProperty("--keysh", (on ? bar.offsetHeight : 0) + "px");
  }

  // ── Hints while typing; what the user writes most comes first
  /** Adds units without repeats (two names of one unit count as one). */
  function uniq(list, skipId) {
    const out = [], ids = new Set(skipId ? [skipId] : []);
    for (const w of list) {
      const id = o.lookup(w)?.id ?? w;
      if (!ids.has(id)) { ids.add(id); out.push(w); }
    }
    return out;
  }

  function suggest() {
    const before = ta.value.slice(0, ta.selectionStart);
    const line = before.slice(before.lastIndexOf("\n") + 1);
    let items = [], replaceLen = 0, asUnit = false;
    const m = line.match(/[\p{L}_°µ][\p{L}\p{N}_²³/]*$/u);
    const words = WORDS();
    const cm = line.match(new RegExp(`^(.*\\S)\\s+(${[...CONV_WORDS].join("|")})\\s*$`, "iu"));
    if (m && !words.has(m[0])) {
      const head = line.slice(0, line.length - m[0].length);
      items = o.hintWords(m[0], head, memory.weight);
      // After "in" / "в": units of the same kind as the left part first ("12 дюймов в ми" → миллиметрах).
      const hc = head.match(new RegExp(`^(.*\\S)\\s+(${[...CONV_WORDS].join("|")})\\s+$`, "iu"));
      const u = hc && o.unitOf(hc[1]);
      if (u) {
        const same = items.filter((w) => o.lookup(w)?.dim === u.dim);
        if (same.length) items = same;
      }
      items = items.slice(0, 12);
      replaceLen = m[0].length;
    } else if (cm) {
      const u = o.unitOf(cm[1]);
      if (u) {
        const same = (w) => o.lookup(w)?.dim === u.dim;
        const keys = GROUPS.flatMap(([, mm, r]) => [mm, ...r]);
        items = uniq([...memory.top(`t:${u.id}>`), ...memory.top(`d:${u.dim}>`), ...keys].filter(same), u.id).slice(0, 16);
      }
    } else if (/\d\s?$/u.test(line) && !/^\s*#/.test(line)) {
      // Right after a number: the units written most (nothing until something is learned).
      items = uniq(memory.top("u:")).slice(0, 10);
      asUnit = true;
    }
    hintRow.innerHTML = "";
    for (const w of items) {
      const c = document.createElement("button");
      c.type = "button";
      c.className = "chip";
      c.textContent = w;
      c.addEventListener("click", () => {
        const p = ta.selectionStart;
        const tight = asUnit && (SYMBOLS.has(w) || w === "%") && !/\s$/.test(ta.value.slice(0, p));
        const s = replaceLen || tight ? w : (/\s$/.test(ta.value.slice(0, p)) ? w : " " + w);
        o.replace(p - replaceLen, p, s + " ");
        suggest();
      });
      hintRow.appendChild(c);
    }
    layout();
  }

  ta.addEventListener("input", suggest);
  document.addEventListener("selectionchange", () => { if (document.activeElement === ta) suggest(); });
  ta.addEventListener("focus", () => show(true));
  ta.addEventListener("blur", () => setTimeout(() => { if (document.activeElement !== ta && !bar.classList.contains("demo")) show(false); }, 60));

  ta.setAttribute("inputmode", numeric ? "none" : "text");
  function build() { buildTop(); buildPad(); suggest(); }
  build();
  show(document.activeElement === ta);
  /** Enter on a line: its units go to the memory — those before "in" as units after a number,
   *  those after it as what this unit (and its kind) is converted to. */
  function learn(line, r) {
    if (!r || !r.display) return;
    const hs = r.highlights.filter((h) => h.start < h.end && h.end <= line.length);
    const text = (h) => line.slice(h.start, h.end);
    const cv = hs.find((h) => h.kind === "keyword" && CONV_WORDS.has(text(h).split(" ")[0].toLowerCase()));
    const keys = [];
    let from = null;
    for (const h of hs) {
      if (h.kind !== "unit") continue;
      let w = text(h);
      const u = /\d/.test(w) ? null : o.lookup(w);
      if (!u) continue;
      if (u.dim === "currency") w = u.id;
      if (cv && h.start > cv.start) {
        if (from && from.id !== u.id) keys.push(`t:${from.id}>${w}`, `d:${from.dim}>${w}`);
      } else {
        keys.push(`u:${w}`);
        from ??= u;
      }
    }
    memory.learn(keys);
  }

  /** Demo lesson: the hint bar with a sample of what follows "12 inches in". */
  function sampleHints(on) {
    if (!on) return;
    bar.classList.add("demo");
    pad.hidden = false; strip.hidden = true;
    hintRow.innerHTML = "";
    for (const w of ["mm", "cm", "m", "ft", "km"]) {
      const c = document.createElement("button");
      c.type = "button"; c.className = "chip"; c.textContent = w;
      hintRow.appendChild(c);
    }
    hintRow.hidden = false;
    show(true);
  }

  return { rebuild: build, suggest, showcase, learn, sampleHints, setNumeric: (n) => { if (numeric !== n) setNumeric(n); } };
}
