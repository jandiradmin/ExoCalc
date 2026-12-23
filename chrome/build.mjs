// Builds chrome/dist (load it as an unpacked extension): chrome/src + the ExoCalc engine from windows/src.
import { cpSync, mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
const at = (p) => fileURLToPath(new URL(p, import.meta.url));
rmSync(at("dist"), { recursive: true, force: true });
mkdirSync(at("dist"));
cpSync(at("src"), at("dist"), { recursive: true });
for (const d of ["icons", "_locales"]) cpSync(at(d), at(`dist/${d}`), { recursive: true });
for (const f of ["engine.js", "data.js", "datetime.js"]) cpSync(at(`../windows/src/${f}`), at(`dist/${f}`));
const manifest = JSON.parse(readFileSync(at("manifest.json"), "utf8"));
manifest.version = JSON.parse(readFileSync(at("../windows/package.json"), "utf8")).version;
writeFileSync(at("dist/manifest.json"), JSON.stringify(manifest, null, 2) + "\n");
console.log(`chrome/dist: version ${manifest.version}`);
