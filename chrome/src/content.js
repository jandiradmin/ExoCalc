// Shows a small card with conversions next to the selected text. The text goes only to the extension itself.
(() => {
  const T = {
    ru: ["Нажмите, чтобы скопировать", "Скопировано", "Курс от", "скидка", "экономия"], en: ["Click to copy", "Copied", "Rate of", "discount", "you save"],
    uk: ["Натисніть, щоб скопіювати", "Скопійовано", "Курс від", "знижка", "економія"], es: ["Haz clic para copiar", "Copiado", "Tipo del", "descuento", "ahorro"],
    fr: ["Cliquez pour copier", "Copié", "Taux du", "remise", "économie"],
  };
  const lang = chrome.i18n.getUILanguage().slice(0, 2);
  const [tCopy, tCopied, tRate, tOff, tSave] = T[lang] || T.en;
  const CSS = `
    :host { all: initial; position: fixed; z-index: 2147483647; }
    .card { font: 14px/1.35 system-ui, sans-serif; background: #202124; color: #e0e0e0; border: 1px solid #3a3b40; border-radius: 10px;
      box-shadow: 0 6px 24px rgba(0,0,0,.35); padding: 5px; min-width: 120px; max-width: 400px; }
    button { all: unset; display: block; box-sizing: border-box; width: 100%; padding: 4px 9px; border-radius: 6px; cursor: pointer;
      color: #99d63d; font-variant-numeric: tabular-nums; white-space: nowrap; }
    button:hover, button:focus-visible { background: #34363b; }
    .foot { display: flex; justify-content: space-between; gap: 14px; padding: 3px 9px 2px; font-size: 11px; color: #9a9a9a; white-space: nowrap; }
    .what { color: #9a9a9a; font-size: 12px; margin-left: 10px; }
    .brand { color: #f28c28; }`;
  let host = null, asked = 0;

  function hide() { asked++; host?.remove(); host = null; }

  function selected() {
    const el = document.activeElement;
    if (el && (el.isContentEditable || /^(input|textarea|select)$/i.test(el.tagName))) return null;
    const sel = getSelection();
    if (!sel || sel.isCollapsed || !sel.rangeCount) return null;
    let text = sel.toString();
    if (text.length > 200 || !/[\d½¼¾⅓⅔⅛⅜⅝⅞]/.test(text)) return null;
    const range = sel.getRangeAt(0), SIGN = /[$€£₴¥]/;
    // A double click on $2.50 takes only the number: add the sign that touches it.
    if (!SIGN.test(text)) {
      const a = range.startContainer, b = range.endContainer;
      const before = a.nodeType === 3 ? a.data[range.startOffset - 1] : "", after = b.nodeType === 3 ? b.data[range.endOffset] : "";
      if (before && SIGN.test(before)) text = before + text.trim();
      else if (after && SIGN.test(after)) text = text.trim() + after;
    }
    // 42*27.5*71 selected without the "Inch" that follows: these are sizes, not a product.
    if (/^\s*[\d.,]+(\s*[x×х*]\s*[\d.,]+){1,2}\s*$/i.test(text) && range.endContainer.nodeType === 3) {
      const next = /^\s*(inch(es)?\b|in(?=\s*($|[.,;()]))|cm\b|mm\b|ft\b|feet\b|["″”]|(см|мм|дюйм\p{L}*)(?!\p{L}))/iu.exec(range.endContainer.data.slice(range.endOffset));
      if (next) text = `${text.trim()} ${next[1]}`;
    }
    // Shops keep a hidden copy of the price far to the left: only what is on the screen counts.
    const seen = [...range.getClientRects()].filter((r) => r.width > 1 && r.right > 0 && r.left < innerWidth);
    const rect = seen.length ? { left: Math.min(...seen.map((r) => r.left)), top: Math.min(...seen.map((r) => r.top)), bottom: Math.max(...seen.map((r) => r.bottom)) } : range.getBoundingClientRect();
    return { text, rect };
  }

  function show({ result, updated }, rect) {
    host = document.createElement("exocalc-card");
    const root = host.attachShadow({ mode: "closed" });
    const style = document.createElement("style"), card = document.createElement("div"), foot = document.createElement("div");
    const note = document.createElement("span"), brand = document.createElement("span");
    style.textContent = CSS; card.className = "card"; foot.className = "foot"; brand.className = "brand"; brand.textContent = "ExoCalc";
    const date = result.currency && updated ? `${tRate} ${new Date(updated).toLocaleDateString()}` : "";
    note.textContent = date || tCopy;
    for (const { text, label } of result.rows) {
      const b = document.createElement("button");
      b.textContent = text; b.title = tCopy;
      if (label) b.append(Object.assign(document.createElement("span"), { className: "what", textContent: label === "off" ? tOff : tSave }));
      b.addEventListener("click", async () => {
        try { await navigator.clipboard.writeText(text); } catch { return; }   // needs https
        note.textContent = `${tCopied}: ${text}`;
      });
      card.append(b);
    }
    foot.append(note, brand); card.append(foot); root.append(style, card);
    document.documentElement.append(host);
    const w = host.offsetWidth || card.offsetWidth, h = card.offsetHeight, gap = 8;
    const below = rect.bottom + gap + h <= innerHeight;
    host.style.left = `${Math.max(4, Math.min(rect.left, innerWidth - w - 4))}px`;
    host.style.top = `${below ? rect.bottom + gap : Math.max(4, rect.top - gap - h)}px`;
  }

  async function check() {
    const s = selected();
    hide();
    if (!s) return;
    const mine = asked;
    let r;
    try { r = await chrome.runtime.sendMessage({ text: s.text }); } catch { return; }   // the extension was updated: reload the page
    if (mine === asked && r?.on && r.result) show(r, s.rect);
  }

  const inside = (e) => host && e.composedPath().includes(host);
  document.addEventListener("mousedown", (e) => { if (!inside(e)) hide(); }, true);
  document.addEventListener("mouseup", (e) => { if (e.button === 0 && !inside(e)) setTimeout(check, 0); }, true);
  // Other keys keep the card, so that any screenshot shortcut can capture it. Arrows change the selection.
  document.addEventListener("keydown", (e) => { if (host && !inside(e) && /^(Escape|Arrow)/.test(e.key)) hide(); }, true);
  addEventListener("scroll", hide, { capture: true, passive: true });
  addEventListener("resize", hide);
})();
