// Runs sheets/dist/ExoCalc.gs in Node with stand-ins for the Apps Script services.
import { readFileSync } from "node:fs";
import vm from "node:vm";

const code = readFileSync(new URL("dist/ExoCalc.gs", import.meta.url), "utf8");
let fetches = 0;
const answers = {
  "open.er-api.com": { rates: { USD: 1, EUR: 0.5, UAH: 40, CNY: 7, CAD: 1.25, JPY: 150, GBP: 0.8 } },
  "bank.gov.ua": [],
  "api.coingecko.com": { bitcoin: { usd: 100000 } },
  "api.coinbase.com": null,
};
function make(locale) {
  const cache = new Map();
  const ctx = {
    console,
    UrlFetchApp: {
      fetchAll(reqs) {
        fetches++;
        return reqs.map(({ url }) => {
          const body = answers[new URL(url).hostname];
          return { getResponseCode: () => (body ? 200 : 500), getContentText: () => JSON.stringify(body) };
        });
      },
    },
    CacheService: { getScriptCache: () => ({ get: (k) => cache.get(k) ?? null, put: (k, v) => cache.set(k, v), remove: (k) => cache.delete(k) }) },
    SpreadsheetApp: { getActive: () => ({ getSpreadsheetLocale: () => locale, getSpreadsheetTimeZone: () => "Europe/Kyiv" }) },
    Session: { getScriptTimeZone: () => "Europe/Kyiv" },
    Utilities: { formatDate: (d) => d.toISOString().slice(0, 10) },
  };
  vm.createContext(ctx);
  vm.runInContext(code, ctx);
  return ctx;
}

let ok = true, n = 0;
function check(what, got, want) {
  n++;
  const isDate = (x) => Object.prototype.toString.call(x) === "[object Date]";
  const g = isDate(got) ? got.toISOString().slice(0, 10) : JSON.stringify(got);
  const w = isDate(want) ? want.toISOString().slice(0, 10) : JSON.stringify(want);
  if (g !== w) { ok = false; console.log(`✗ ${what}\n    want: ${w}\n    got:  ${g}`); }
}
function throws(what, f) {
  n++;
  try { f(); ok = false; console.log(`✗ ${what}: no error`); } catch (e) { if (!e.message) { ok = false; console.log(`✗ ${what}: empty message`); } }
}

const en = make("en_US");
check("RMB", en.EXOCALC("133888 RMB in $"), 19126.8571429);
check("元", en.EXOCALC("7000元 in usd"), 1000);
check("万元", en.EXOCALC("0.7万元 in usd"), 1000);
check("text", en.EXOCALC_TEXT("100 eur in uah"), "8,000 UAH");
check("unit", en.EXOCALC_UNIT("7000 RMB in $"), "USD");
check("convert", en.EXOCALC_CONVERT(7000, "CNY", "USD"), 1000);
check("convert range", en.EXOCALC_CONVERT([[7000], [14000]], "RMB", "USD"), [[1000], [2000]]);
check("range", en.EXOCALC([["20% of 1500", "100 km in mi"], ["", "1500 - 20%"]]), [[300, 62.1371192237], ["", 1200]]);
check("percent", en.EXOCALC("50%"), 0.5);
check("number cell", en.EXOCALC(42), 42);
check("duration", en.EXOCALC("18:15 - 9:40"), "8:35");
check("date", en.EXOCALC("31.12.2026 + 30 days"), new Date(Date.UTC(2027, 0, 30, 12)));
check("btc", en.EXOCALC("0.01 btc in usd"), 1000);
check("lines", en.EXOCALC_LINES([["price = 1250"], ["price * 3"], [""], ["Rent: 2000"], ["Light: 150"], ["sum"]]), [[1250], [3750], [""], [2000], [150], [2150]]);
check("lines error", en.EXOCALC_LINES([["2+2"], ["2 +* 2"]])[1][0].startsWith("⚠"), true);
throws("bad text", () => en.EXOCALC("2 +* 2"));
check("one fetch for all calls", fetches, 1);

const ru = make("ru_RU");
check("ru text", ru.EXOCALC_TEXT("133888 RMB в USD"), "19 126,86 USD");
check("ru words", ru.EXOCALC("100 канадских долларов в usd"), 80);
check("ru comma", ru.EXOCALC("300 000,00 * 2"), 600000);
let msg = "";
try { ru.EXOCALC("abc def"); } catch (e) { msg = e.message; }
check("ru error message", /[а-я]/.test(msg), true);
check("cache shared", fetches, 2);

const uk = make("uk_UA");
check("words uk", uk.EXOCALC_WORDS(1234), "Одна тисяча двісті тридцять чотири");
check("words uk 2", uk.EXOCALC_WORDS(2002002), "Два мільйони дві тисячі два");
check("words uk frac", uk.EXOCALC_WORDS(2.5), "Дві цілих п'ять десятих");
check("words uk 21.05", uk.EXOCALC_WORDS(21.05), "Двадцять одна ціла п'ять сотих");
check("money uk", uk.EXOCALC_MONEYWORDS(1234.56), "Одна тисяча двісті тридцять чотири гривні 56 копійок");
check("money uk 1", uk.EXOCALC_MONEYWORDS(1.01), "Одна гривня 01 копійка");
check("money uk 11", uk.EXOCALC_MONEYWORDS(11), "Одинадцять гривень 00 копійок");
check("money uk usd", uk.EXOCALC_MONEYWORDS(22, "USD"), "Двадцять два долари 00 центів");
check("money uk expr", uk.EXOCALC_MONEYWORDS("100 eur in uah"), "Вісім тисяч гривень 00 копійок");
check("money range", uk.EXOCALC_MONEYWORDS([[5], [""]], "", "ru"), [["Пять гривен 00 копеек"], [""]]);
check("words ru", ru.EXOCALC_WORDS(1000000), "Один миллион");
check("words ru 3002", ru.EXOCALC_WORDS(3002, "ru"), "Три тысячи два");
check("words ru frac", ru.EXOCALC_WORDS(1.25), "Одна целая двадцать пять сотых");
check("money ru", ru.EXOCALC_MONEYWORDS(1234.56), "Одна тысяча двести тридцать четыре гривны 56 копеек");
check("money ru usd", ru.EXOCALC_MONEYWORDS(21, "USD"), "Двадцать один доллар 00 центов");
check("money ru pln", ru.EXOCALC_MONEYWORDS(2, "PLN"), "Два злотых 00 грошей");
check("words en", en.EXOCALC_WORDS(1234.5), "One thousand two hundred thirty-four point five");
check("words en zero", en.EXOCALC_WORDS(0), "Zero");
check("words en neg", en.EXOCALC_WORDS(-15), "Minus fifteen");
check("money en", en.EXOCALC_MONEYWORDS(1234.56), "One thousand two hundred thirty-four dollars and 56 cents");
check("money en 1", en.EXOCALC_MONEYWORDS(1, "GBP"), "One pound and 00 pence");
check("money en lang", en.EXOCALC_MONEYWORDS(2, "UAH", "uk"), "Дві гривні 00 копійок");
throws("bad currency", () => en.EXOCALC_MONEYWORDS(1, "XYZ"));
throws("bad lang", () => en.EXOCALC_WORDS(1, "de"));

console.log(ok ? `✓ Sheets: all ${n} tests passed` : "FAILED");
process.exit(ok ? 0 : 1);
