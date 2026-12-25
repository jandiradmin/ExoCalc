import { DEFAULT_CURRENCIES, LENGTHS, WEIGHTS } from "./convert.js";
import { CURRENCY_ORDER } from "./data.js";

const T = {
  ru: ["Показывать при выделении текста", "Переводить цены в (до 5):", "Переводить размеры в:", { in: "дюймы", ft: "футы", mm: "мм", cm: "см", m: "м" }], en: ["Show when I select text", "Convert prices to (up to 5):", "Convert lengths to:", { in: "inches", ft: "feet" }],
  uk: ["Показувати при виділенні тексту", "Переводити ціни в (до 5):", "Переводити розміри в:", { in: "дюйми", ft: "фути", mm: "мм", cm: "см", m: "м" }], es: ["Mostrar al seleccionar texto", "Convertir precios a (hasta 5):", "Convertir medidas a:", { in: "pulgadas", ft: "pies" }],
  fr: ["Afficher quand je sélectionne du texte", "Convertir les prix en (5 max.) :", "Convertir les longueurs en :", { in: "pouces", ft: "pieds" }],
};
// How it works, the field, weights, what needs no settings, names of weight units.
const MORE = {
  ru: ["Выделите на любой странице цену, размер, вес или температуру: рядом появится пересчёт. Нажмите на строку, чтобы скопировать её.", "Или посчитайте прямо здесь:", "Переводить вес в:", "Температура, площадь, объём, скорость и примеры вроде 12*3 считаются сами. Выделите старую и новую цену вместе: увидите скидку.", { kg: "кг", g: "г", lb: "фунты", oz: "унции" }],
  en: ["Select a price, a size, a weight or a temperature on any page, and the conversion appears next to it. Click a line to copy it.", "Or calculate right here:", "Convert weights to:", "Temperature, area, volume, speed and sums like 12*3 work without settings. Select the old and the new price together to see the discount.", { lb: "pounds", oz: "ounces" }],
  uk: ["Виділіть на будь-якій сторінці ціну, розмір, вагу чи температуру: поруч з’явиться перерахунок. Натисніть на рядок, щоб скопіювати його.", "Або порахуйте просто тут:", "Переводити вагу в:", "Температура, площа, об’єм, швидкість і приклади на кшталт 12*3 рахуються самі. Виділіть стару й нову ціну разом: побачите знижку.", { kg: "кг", g: "г", lb: "фунти", oz: "унції" }],
  es: ["Selecciona un precio, una medida, un peso o una temperatura en cualquier página y la conversión aparecerá al lado. Haz clic en una línea para copiarla.", "O calcula aquí mismo:", "Convertir pesos a:", "Temperatura, área, volumen, velocidad y cuentas como 12*3 funcionan sin ajustes. Selecciona juntos el precio anterior y el nuevo para ver el descuento.", { lb: "libras", oz: "onzas" }],
  fr: ["Sélectionnez un prix, une taille, un poids ou une température sur une page : la conversion s’affiche à côté. Cliquez sur une ligne pour la copier.", "Ou calculez ici :", "Convertir les poids en :", "Température, surface, volume, vitesse et calculs comme 12*3 fonctionnent sans réglage. Sélectionnez ensemble l’ancien et le nouveau prix pour voir la remise.", { lb: "livres", oz: "onces" }],
};
const $ = (id) => document.getElementById(id);
const FOOT = {
  ru: ["☕ Поддержать", "Все программы: exokey.top"], en: ["☕ Buy me a coffee", "More apps: exokey.top"], uk: ["☕ Підтримати", "Усі програми: exokey.top"],
  es: ["☕ Apoyar", "Más apps: exokey.top"], fr: ["☕ Soutenir", "Autres apps : exokey.top"],
};
[$("tDonate").textContent, $("tMore").textContent] = FOOT[chrome.i18n.getUILanguage().slice(0, 2)] || FOOT.en;
let names, weightNames;
[$("tHow").textContent, $("tCalc").textContent, $("tWt").textContent, $("tAuto").textContent, weightNames] = MORE[chrome.i18n.getUILanguage().slice(0, 2)] || MORE.en;
[$("tOn").textContent, $("tCur").textContent, $("tLen").textContent, names] = T[chrome.i18n.getUILanguage().slice(0, 2)] || T.en;

const { on = true, currencies = DEFAULT_CURRENCIES, lengths = Object.keys(LENGTHS), weights = Object.keys(WEIGHTS) } = await chrome.storage.sync.get(["on", "currencies", "lengths", "weights"]);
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
boxes($("wt"), "weights", Object.keys(WEIGHTS), weights, 4, (u) => weightNames[u] || u);
boxes($("cur"), "currencies", [...CURRENCY_ORDER, "BTC", "ETH"], currencies, 5);
