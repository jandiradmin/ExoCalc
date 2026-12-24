// Thin bridge to the Tauri backend. Falls back to browser APIs so the UI can be
// developed and tested in a normal browser.

const T = window.__TAURI__;
export const isTauri = !!(T && T.core);
/** Phone or tablet (Android build): no tray, hotkey, autostart, always-on-top or GitHub updater. */
export const isMobile = /Android|iPhone|iPad/i.test(navigator.userAgent);
const desk = isTauri && !isMobile;
/** "play" in the Google Play build: no external donation link there. */
export let store = "";
if (isTauri) T.core.invoke("store_build").then((s) => { store = s || ""; }).catch(() => {});

export async function loadFile(name) {
  if (isTauri) return (await T.core.invoke("load_file", { name })) ?? null;
  try { return localStorage.getItem("exocalc:" + name); } catch { return null; }
}

export async function saveFile(name, content) {
  if (isTauri) return T.core.invoke("save_file", { name, content });
  try { localStorage.setItem("exocalc:" + name, content); } catch { /* ignore */ }
}

export async function fetchJSON(url) {
  if (isTauri) return JSON.parse(await T.core.invoke("fetch_json", { url }));
  const r = await fetch(url);
  return r.ok ? r.json() : null;
}

export async function appVersion() { return isTauri ? T.core.invoke("app_version") : "dev"; }
export async function openDonate() {
  if (isTauri) return T.core.invoke("open_donate");
  window.open("https://buymeacoffee.com/exokey", "_blank", "noopener");
}
export async function openSite() {
  if (isTauri) return T.core.invoke("open_site");
  window.open("https://exokey.top/", "_blank", "noopener");
}
export async function checkUpdate() { return desk ? T.core.invoke("check_update") : null; }
export async function installUpdate() { if (desk) await T.core.invoke("install_update"); }
export async function hideWindow() { if (desk) await T.core.invoke("hide_window"); }
export async function setHotkey(accel) { if (desk) await T.core.invoke("set_hotkey", { accel }); }
export async function setAlwaysOnTop(on) { if (desk) await T.core.invoke("set_always_on_top", { on }); }
export async function setAutostart(on) { if (desk) await T.core.invoke("set_autostart", { on }); }
export async function getAutostart() { return desk ? !!(await T.core.invoke("get_autostart")) : false; }
export async function setTrayLabels(labels) { if (desk) await T.core.invoke("set_tray_labels", { labels }); }

export function onEvent(name, cb) {
  if (isTauri) T.event.listen(name, (e) => cb(e.payload));
}

/** Android: the system share sheet (MainActivity.kt). Windows has no such bridge, the button stays hidden there. */
export const canShare = !!window.ExoShare;
export function shareText(s) { window.ExoShare.text(s); }

export async function copyText(s) {
  try {
    await navigator.clipboard.writeText(s);
  } catch {
    const ta = document.createElement("textarea");
    ta.value = s;
    document.body.appendChild(ta);
    ta.select();
    document.execCommand("copy");
    ta.remove();
  }
}
