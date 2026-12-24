import { DEFAULT_CURRENCIES, LENGTHS } from "./convert.js";
import { CURRENCY_ORDER } from "./data.js";

const T = {
  ru: ["Показывать при выделении текста", "Переводить цены в (до 5):", "Переводить размеры в:", { in: "дюймы", ft: "футы", mm: "мм", cm: "см", m: "м" }], en: ["Show when I select text", "Convert prices to (up to 5):", "Convert lengths to:", { in: "inches", ft: "feet" }],
  uk: ["Показувати при виділенні тексту", "Переводити ціни в (до 5):", "Переводити розміри в:", { in: "дюйми", ft: "фути", mm: "мм", cm: "см", m: "м" }], es: ["Mostrar al seleccionar texto", "Convertir precios a (hasta 5):", "Convertir medidas a:", { in: "pulgadas", ft: "pies" }],
  fr: ["Afficher quand je sélectionne du texte", "Convertir les prix en (5 max.) :", "Convertir les longueurs en :", { in: "pouces", ft: "pieds" }],
};
const $ = (id) => document.getElementById(id);
const FOOT = {
  ru: ["☕ Поддержать", "Все программы: exokey.top"], en: ["☕ Buy me a coffee", "More apps: exokey.top"], uk: ["☕ Підтримати", "Усі програми: exokey.top"],
  es: ["☕ Apoyar", "Más apps: exokey.top"], fr: ["☕ Soutenir", "Autres apps : exokey.top"],
};
[$("tDonate").textContent, $("tMore").textContent] = FOOT[chrome.i18n.getUILanguage().slice(0, 2)] || FOOT.en;
let names;
[$("tOn").textContent, $("tCur").textContent, $("tLen").textContent, names] = T[chrome.i18n.getUILanguage().slice(0, 2)] || T.en;

const { on = true, currencies = DEFAULT_CURRENCIES, lengths = Object.keys(LENGTHS) } = await chrome.storage.sync.get(["on", "currencies", "lengths"]);
$("on").checked = on;
$("on").onchange = () => chrome.storage.sync.set({ on: $("on").checked });
function boxes(el, key, codes, start, max, name = (c) => c) {
  let chosen = [...start];
  for (const code of codes) {
    const label = document.createElement("label"), box = document.createElement("input");
    box.type = "checkbox"; box.checked = chosen.includes(code);
    box.onchange = async () => {
      if (box.checked && chosen.length >= max) { box.checked = false; return; }
      chosen = box.checked ? [...chosen, code] : chosen.filter((c) => c !== code);
      await chrome.storage.sync.set({ [key]: chosen });
      run();
    };
    label.append(box, name(code));
    el.append(label);
  }
}
let turn = 0;
async function run() {
  const mine = ++turn, r = await chrome.runtime.sendMessage({ text: $("q").value });
  if (mine !== turn) return;
  $("out").replaceChildren(...(r?.result?.rows || []).map(({ text }) => Object.assign(document.createElement("div"), { textContent: text })));
}
$("q").oninput = run;
boxes($("len"), "lengths", Object.keys(LENGTHS), lengths, 5, (u) => names[u] || u);
boxes($("cur"), "currencies", [...CURRENCY_ORDER, "BTC", "ETH"], currencies, 5);
