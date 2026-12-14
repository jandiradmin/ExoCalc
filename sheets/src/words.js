// ───────────────────────── Numbers in words (Sheets only) ─────────────────────────
// =EXOCALC_WORDS(1234,5) and =EXOCALC_MONEYWORDS(1234,56; "UAH") in English, Ukrainian and Russian.
// Not part of the calculator apps: lives only in the Google Sheets script.

const EXO_WORDS = {
  en: {
    ones: ["", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"],
    teens: ["ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"],
    tens: ["", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"],
    scales: ["thousand", "million", "billion", "trillion"],
    zero: "zero", minus: "minus", point: "point",
  },
  uk: {
    ones: ["", "один", "два", "три", "чотири", "п'ять", "шість", "сім", "вісім", "дев'ять"],
    fem: ["", "одна", "дві"],
    teens: ["десять", "одинадцять", "дванадцять", "тринадцять", "чотирнадцять", "п'ятнадцять", "шістнадцять", "сімнадцять", "вісімнадцять", "дев'ятнадцять"],
    tens: ["", "", "двадцять", "тридцять", "сорок", "п'ятдесят", "шістдесят", "сімдесят", "вісімдесят", "дев'яносто"],
    hundreds: ["", "сто", "двісті", "триста", "чотириста", "п'ятсот", "шістсот", "сімсот", "вісімсот", "дев'ятсот"],
    // [forms for 1, 2–4, 5+], gender of the scale word
    scales: [[["тисяча", "тисячі", "тисяч"], "f"], [["мільйон", "мільйони", "мільйонів"], "m"],
      [["мільярд", "мільярди", "мільярдів"], "m"], [["трильйон", "трильйони", "трильйонів"], "m"]],
    zero: "нуль", minus: "мінус",
    whole: ["ціла", "цілих", "цілих"],
    parts: [["десята", "десятих", "десятих"], ["сота", "сотих", "сотих"], ["тисячна", "тисячних", "тисячних"]],
  },
  ru: {
    ones: ["", "один", "два", "три", "четыре", "пять", "шесть", "семь", "восемь", "девять"],
    fem: ["", "одна", "две"],
    teens: ["десять", "одиннадцать", "двенадцать", "тринадцать", "четырнадцать", "пятнадцать", "шестнадцать", "семнадцать", "восемнадцать", "девятнадцать"],
    tens: ["", "", "двадцать", "тридцать", "сорок", "пятьдесят", "шестьдесят", "семьдесят", "восемьдесят", "девяносто"],
    hundreds: ["", "сто", "двести", "триста", "четыреста", "пятьсот", "шестьсот", "семьсот", "восемьсот", "девятьсот"],
    scales: [[["тысяча", "тысячи", "тысяч"], "f"], [["миллион", "миллиона", "миллионов"], "m"],
      [["миллиард", "миллиарда", "миллиардов"], "m"], [["триллион", "триллиона", "триллионов"], "m"]],
    zero: "ноль", minus: "минус",
    whole: ["целая", "целых", "целых"],
    parts: [["десятая", "десятых", "десятых"], ["сотая", "сотых", "сотых"], ["тысячная", "тысячных", "тысячных"]],
  },
};

// Currency: per language [major forms, gender, minor forms]; en forms are [one, many, many].
const EXO_CURRENCIES = {
  UAH: { en: [["hryvnia", "hryvnias", "hryvnias"], "m", ["kopeck", "kopecks", "kopecks"]],
         uk: [["гривня", "гривні", "гривень"], "f", ["копійка", "копійки", "копійок"]],
         ru: [["гривна", "гривны", "гривен"], "f", ["копейка", "копейки", "копеек"]] },
  USD: { en: [["dollar", "dollars", "dollars"], "m", ["cent", "cents", "cents"]],
         uk: [["долар", "долари", "доларів"], "m", ["цент", "центи", "центів"]],
         ru: [["доллар", "доллара", "долларов"], "m", ["цент", "цента", "центов"]] },
  EUR: { en: [["euro", "euros", "euros"], "m", ["cent", "cents", "cents"]],
         uk: [["євро", "євро", "євро"], "m", ["цент", "центи", "центів"]],
         ru: [["евро", "евро", "евро"], "m", ["цент", "цента", "центов"]] },
  GBP: { en: [["pound", "pounds", "pounds"], "m", ["penny", "pence", "pence"]],
         uk: [["фунт", "фунти", "фунтів"], "m", ["пенс", "пенси", "пенсів"]],
         ru: [["фунт", "фунта", "фунтов"], "m", ["пенс", "пенса", "пенсов"]] },
  PLN: { en: [["zloty", "zlotys", "zlotys"], "m", ["grosz", "groszy", "groszy"]],
         uk: [["злотий", "злотих", "злотих"], "m", ["грош", "гроші", "грошів"]],
         ru: [["злотый", "злотых", "злотых"], "m", ["грош", "гроша", "грошей"]] },
};

/** Form for a count: [1, 2–4, 5+] in Ukrainian and Russian; [1, many, many] in English. */
function exoPlural_(n, forms, lang) {
  if (lang === "en") return n === 1 ? forms[0] : forms[1];
  const t = n % 100, u = n % 10;
  if (t >= 11 && t <= 19) return forms[2];
  if (u === 1) return forms[0];
  if (u >= 2 && u <= 4) return forms[1];
  return forms[2];
}

/** 0…999 in words; gender "f" for "одна/дві" in Ukrainian and Russian. */
function exoTriad_(n, lang, gender) {
  const L = EXO_WORDS[lang], out = [];
  const h = Math.floor(n / 100), r = n % 100, t = Math.floor(r / 10), u = r % 10;
  if (lang === "en") {
    if (h) out.push(L.ones[h] + " hundred");
    if (r >= 10 && r < 20) out.push(L.teens[r - 10]);
    else if (t && u) out.push(L.tens[t] + "-" + L.ones[u]);
    else if (t) out.push(L.tens[t]);
    else if (u) out.push(L.ones[u]);
    return out.join(" ");
  }
  if (h) out.push(L.hundreds[h]);
  if (r >= 10 && r < 20) out.push(L.teens[r - 10]);
  else {
    if (t) out.push(L.tens[t]);
    if (u) out.push(gender === "f" && u <= 2 ? L.fem[u] : L.ones[u]);
  }
  return out.join(" ");
}

/** A whole number ≥ 0 (up to 999 trillion) in words. */
function exoIntWords_(n, lang, gender) {
  if (n === 0) return EXO_WORDS[lang].zero;
  const triads = [];
  for (let x = n; x > 0; x = Math.floor(x / 1000)) triads.push(x % 1000);
  if (triads.length > 5) throw new Error("Too big: " + n);
  const out = [];
  for (let i = triads.length - 1; i >= 0; i--) {
    const t = triads[i];
    if (!t) continue;
    if (i === 0) { out.push(exoTriad_(t, lang, gender)); continue; }
    if (lang === "en") { out.push(exoTriad_(t, lang) + " " + EXO_WORDS.en.scales[i - 1]); continue; }
    const [forms, g] = EXO_WORDS[lang].scales[i - 1];
    out.push(exoTriad_(t, lang, g) + " " + exoPlural_(t, forms, lang));
  }
  return out.join(" ");
}

const exoCap_ = (s) => s.charAt(0).toUpperCase() + s.slice(1);

/** 1234.5 → "one thousand two hundred thirty-four point five" / "одна тисяча … цілих п'ять десятих". */
function exoNumberWords_(x, lang) {
  const neg = x < 0;
  let ax = Math.abs(x);
  // up to 3 decimals, no float noise
  let digits = 0;
  while (digits < 3 && Math.abs(Math.round(ax * 10 ** digits) - ax * 10 ** digits) > 1e-9 * Math.max(1, ax * 10 ** digits)) digits++;
  const scaled = Math.round(ax * 10 ** digits);
  const whole = Math.floor(scaled / 10 ** digits), frac = scaled % 10 ** digits;
  let s;
  if (!frac) s = exoIntWords_(whole, lang, "m");
  else if (lang === "en") {
    const fd = String(frac).padStart(digits, "0").replace(/0+$/, "");
    s = exoIntWords_(whole, lang) + " point " + fd.split("").map((d) => (d === "0" ? "zero" : EXO_WORDS.en.ones[+d])).join(" ");
  } else {
    let f = frac, d = digits;
    while (f % 10 === 0) { f /= 10; d--; }
    const L = EXO_WORDS[lang];
    s = exoIntWords_(whole, lang, "f") + " " + exoPlural_(whole, L.whole, lang) + " "
      + exoIntWords_(f, lang, "f") + " " + exoPlural_(f, L.parts[d - 1], lang);
  }
  return exoCap_((neg && scaled ? EXO_WORDS[lang].minus + " " : "") + s);
}

/** 1234.56 UAH → "Одна тисяча двісті тридцять чотири гривні 56 копійок". */
function exoMoneyWords_(x, code, lang) {
  const c = EXO_CURRENCIES[code];
  if (!c) throw new Error("Currency " + code + ": use " + Object.keys(EXO_CURRENCIES).join(", "));
  const [major, gender, minor] = c[lang];
  const cents = Math.round(Math.abs(x) * 100);
  const whole = Math.floor(cents / 100), rest = cents % 100;
  const s = exoIntWords_(whole, lang, gender) + " " + exoPlural_(whole, major, lang)
    + (lang === "en" ? " and " : " ") + String(rest).padStart(2, "0") + " " + exoPlural_(rest, minor, lang);
  return exoCap_((x < 0 && cents ? EXO_WORDS[lang].minus + " " : "") + s);
}

/** "uk", "ua", "ru", "en" or empty (= the spreadsheet's language; English if it is another one). */
function exoWordsLang_(lang) {
  const l = String(lang || "").trim().toLowerCase().slice(0, 2);
  if (l === "ua") return "uk";
  if (EXO_WORDS[l]) return l;
  if (l) throw new Error("Language " + lang + ": use en, uk or ru");
  exoEngine_get_();
  return EXO_WORDS[L10n.lang] ? L10n.lang : "en";
}

/** A number cell as it is; text is calculated by ExoCalc ("100 USD in UAH"): its number and currency. */
function exoAmount_(c) {
  if (typeof c === "number") return { num: c, cur: null };
  const r = exoEngine_get_().evaluateOne(exoText_(c));
  if (r.error) throw new Error(r.error);
  const v = r.value;
  if (!v || v.kind !== "plain" || !isFinite(v.num)) throw new Error("Not a number: " + exoText_(c));
  return { num: v.isPercent ? v.num / 100 : v.num, cur: v.unit && v.unit.dim === "currency" ? v.unit.id : null };
}

/** Applies f to one cell or every cell of a range, keeping numbers as numbers. */
function exoMapRaw_(x, f) {
  const one = (c) => (c === "" || c === null || c === undefined ? "" : f(c));
  if (Array.isArray(x)) return x.map((row) => (Array.isArray(row) ? row : [row]).map(one));
  return one(x);
}

/**
 * A number in words: 1234 → "One thousand two hundred thirty-four"; 2.5 → "Дві цілих п'ять десятих".
 *
 * @param {1234.5} number Number, a cell, a range, or an expression like "15% of 2000".
 * @param {"uk"} language Optional: "en", "uk" or "ru". Empty = the spreadsheet's language.
 * @return The number in words.
 * @customfunction
 */
function EXOCALC_WORDS(number, language) {
  const lang = exoWordsLang_(language);
  return exoMapRaw_(number, (c) => exoNumberWords_(exoAmount_(c).num, lang));
}

/**
 * An amount of money in words, as in invoices: 1234.56 → "Одна тисяча двісті тридцять чотири гривні 56 копійок".
 *
 * @param {1234.56} amount Number, a cell, a range, or an expression like "100 USD in UAH".
 * @param {"UAH"} currency Optional: UAH, USD, EUR, GBP or PLN. Empty = the currency of the expression, else UAH (USD in English).
 * @param {"uk"} language Optional: "en", "uk" or "ru". Empty = the spreadsheet's language.
 * @return The amount in words.
 * @customfunction
 */
function EXOCALC_MONEYWORDS(amount, currency, language) {
  const lang = exoWordsLang_(language);
  const fixed = String(currency || "").trim().toUpperCase();
  return exoMapRaw_(amount, (c) => {
    const a = exoAmount_(c);
    return exoMoneyWords_(a.num, fixed || a.cur || (lang === "en" ? "USD" : "UAH"), lang);
  });
}
