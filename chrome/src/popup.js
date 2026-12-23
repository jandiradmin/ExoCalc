import { DEFAULT_CURRENCIES } from "./convert.js";
import { CURRENCY_ORDER } from "./data.js";

const T = {
  ru: ["Показывать при выделении текста", "Переводить цены в (до 5):"], en: ["Show when I select text", "Convert prices to (up to 5):"],
  uk: ["Показувати при виділенні тексту", "Переводити ціни в (до 5):"], es: ["Mostrar al seleccionar texto", "Convertir precios a (hasta 5):"],
  fr: ["Afficher quand je sélectionne du texte", "Convertir les prix en (5 max.) :"],
};
const $ = (id) => document.getElementById(id);
[$("tOn").textContent, $("tCur").textContent] = T[chrome.i18n.getUILanguage().slice(0, 2)] || T.en;

const { on = true, currencies = DEFAULT_CURRENCIES } = await chrome.storage.sync.get(["on", "currencies"]);
let chosen = [...currencies];
$("on").checked = on;
$("on").onchange = () => chrome.storage.sync.set({ on: $("on").checked });
for (const code of [...CURRENCY_ORDER, "BTC", "ETH"]) {
  const label = document.createElement("label"), box = document.createElement("input");
  box.type = "checkbox"; box.checked = chosen.includes(code);
  box.onchange = async () => {
    if (box.checked && chosen.length >= 5) { box.checked = false; return; }
    chosen = box.checked ? [...chosen, code] : chosen.filter((c) => c !== code);
    await chrome.storage.sync.set({ currencies: chosen });
    run();
  };
  label.append(box, code);
  $("cur").append(label);
}
let turn = 0;
async function run() {
  const mine = ++turn, r = await chrome.runtime.sendMessage({ text: $("q").value });
  if (mine !== turn) return;
  $("out").replaceChildren(...(r?.result?.rows || []).map(({ text }) => Object.assign(document.createElement("div"), { textContent: text })));
}
$("q").oninput = run;
