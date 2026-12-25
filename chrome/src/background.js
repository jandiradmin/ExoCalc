// Service worker: holds the engine and the exchange rates, answers the page script and the popup.
import { Engine, RateStore, L10n, resolveLang } from "./engine.js";
import { convert, DEFAULT_CURRENCIES, LENGTHS, WEIGHTS } from "./convert.js";

const store = new RateStore(), engine = new Engine(store);
const ui = chrome.i18n.getUILanguage();
L10n.lang = resolveLang(ui.slice(0, 2), [ui]);

const loaded = chrome.storage.local.get("rates").then(({ rates }) => {
  try { store.load(rates); } catch { /* broken cache: fetched again */ }
});

async function fetchJSON(url) {
  const r = await fetch(url, { credentials: "omit", signal: AbortSignal.timeout(8000) });
  return r.ok ? r.json() : null;
}
let refreshing = null;
function refresh() {
  return refreshing ??= store.refresh(fetchJSON)
    .then((ok) => (ok ? chrome.storage.local.set({ rates: store.toJSON() }) : null))
    .catch(() => null).finally(() => { refreshing = null; });
}

async function answer(text) {
  const [{ on = true, currencies = DEFAULT_CURRENCIES, lengths = Object.keys(LENGTHS), weights = Object.keys(WEIGHTS) }] = await Promise.all([chrome.storage.sync.get(["on", "currencies", "lengths", "weights"]), loaded]);
  let r = convert(text, engine, currencies, lengths, weights);
  if (refreshing || store.isStale) {
    const wait = refresh();   // joins the one in progress, e.g. right after the install
    // The very first price waits for the rates; later an old rate is shown and updated in the background.
    if (!store.updated) { await wait; r = convert(text, engine, currencies, lengths, weights); }
  }
  return { on, result: r, updated: store.updated };
}

chrome.runtime.onMessage.addListener((msg, sender, reply) => {
  if (sender.id !== chrome.runtime.id || typeof msg?.text !== "string") return;
  answer(msg.text.slice(0, 200)).then(reply, () => reply(null));
  return true;
});
chrome.runtime.onInstalled.addListener(() => loaded.then(refresh));
