// node chrome/test.mjs
import { Engine, RateStore, L10n } from "../windows/src/engine.js";
import { convert } from "./src/convert.js";
L10n.lang = "ru";
const rates = new RateStore();
rates.setTestRates({ USD: 1, EUR: 0.5, UAH: 40, GBP: 0.8 });
const engine = new Engine(rates);
const cases = [
  [`10'1/2"`, "3.06 m | 306.07 cm | 3,060.7 mm | 120½″"], ["10′ 1/2″", "3.06 m | 306.07 cm | 3,060.7 mm | 120½″"], ["10’½”", "3.06 m | 306.07 cm | 3,060.7 mm | 120½″"],
  [`5'-10 1/2"`, "1.79 m | 179.07 cm | 1,790.7 mm | 70½″"], [`5'10"`, "1.78 m | 177.8 cm | 1,778 mm | 70″"], [`3/4"`, "19.05 mm | 1.9 cm"], ["3/4''", "19.05 mm | 1.9 cm"],
  ["$2.50", "1.25 EUR | 100 UAH"], ["$2.50.", "1.25 EUR | 100 UAH"], ["($2.50)", "1.25 EUR | 100 UAH"], ["$1,299.99", "650 EUR | 51,999.6 UAH"],
  ["1\u00a0299,99\u00a0€", "2,599.98 USD | 103,999.2 UAH"], ["100 грн", "2.5 USD | 1.25 EUR"], ["Price: $20", "10 EUR | 800 UAH"], ["$2.5M", "1,250,000 EUR | 100,000,000 UAH"],
  ["72°F", "22.22 °C"], ["0 °C", "32 °F"], ["15 lbs", "6.8 kg | 6,803.89 g"], ["60 mph", "96.56 km/h | 26.82 m/s"], ["1000 sq ft", "92.9 m²"],
  ["12*3+4", "40"], ["100 - 20", "80"], ["100 mm", "3¹⁵⁄₁₆″ | 10 cm | 0.1 m"], ["178 cm", "70¹⁄₁₆″ | 5′ 10¹⁄₁₆″ | 1.78 m"], ["15% of 80", "12"], ["$20 + $5", "25 USD | 12.5 EUR | 1,000 UAH"],
  ...["hello", "in", "2026", "1/2", "24/7", "12/23/2026", "2026-12-23", "555-1234", "+1 (604) 555-1234", "10-12", "$10–$20", "$10-$20", "3D", "4K", "5G", "1990s", "1920x1080", "20%", "3 pm", "3 apples", "x = 5", "5 min", "iPhone 15", "", "   "].map((t) => [t, null]),
];
// Chosen length units (third item).
cases.push([`10'1/2"`, "3,060.7 mm", ["mm"]], [`3/4"`, "19.05 mm", ["mm"]], [`3/4"`, "0.02 m", ["m"]], ["100 mm", null, ["mm"]], ["100 mm", "3¹⁵⁄₁₆″", ["mm", "in"]],
  ["178 cm", "5′ 10¹⁄₁₆″", ["ft"]], ["3 yd", "2.74 m", ["m"]], ["3 yd", "2,743.2 mm", ["mm"]], [`5'10"`, null, []], ["5 miles", "8.05 km | 8,046.72 m", ["mm"]],
  ["10' + 2'", "12 ft | 3,657.6 mm", ["mm"]], ["5 kg + 3 kg", "8 kg | 17.64 lb | 17 lb 10.19 oz"], ["15 lbs", "6.8 kg | 6,803.89 g", []], ["$2.50", "1.25 EUR | 100 UAH", []]);
// Sizes: each side is converted, plus the area or the volume.
const TABLE = "1,066.8 × 698.5 × 1,803.4 mm | 106.68 × 69.85 × 180.34 cm | 1.07 × 0.7 × 1.8 m | 1.34 m³ | 47.46 ft³";
for (const t of ["42*27.5*71 Inch", "42 x 27.5 x 71 inches", `42"D x 27.5"W x 71"H`, `42" × 27.5" × 71"`, "42 x 27.5 x 71 inches (L x W x H)"]) cases.push([t, TABLE]);
cases.push(["42*27.5*71", "82,005"], ["2*3", "6"], ["100 x 50 x 20", null], ["42*27.5*71 Inch", "1,066.8 × 698.5 × 1,803.4 mm | 1.34 m³ | 47.46 ft³", ["mm"]],
  ["5 * 3 in", "127 × 76.2 mm | 12.7 × 7.62 cm | 15 in"], ["8.5 x 11 in", "215.9 × 279.4 mm | 603.22 cm² | 0.65 ft²", ["mm"]], ["120 х 60 х 75 см", "1.2 × 0.6 × 0.75 m | 0.54 m³ | 19.07 ft³", ["m"]],
  ["42 in W x 20 in D", "1,066.8 × 508 mm | 0.54 m² | 5.83 ft²", ["mm"]], ["3 x 5 kg", "33.07 lb | 33 lb 1.11 oz"]);
// Chosen weight units (fourth item).
cases.push(["15 lbs", "6.8 kg", , ["kg"]], ["5 kg", "11.02 lb | 11 lb 0.37 oz", , ["lb"]], ["5 kg", "176.37 oz", , ["oz"]], ["500 lbs", "226.8 kg", ["mm"], ["kg", "lb"]], ["5 kg", null, , ["kg"]], ["15 lbs", null, , []], ["2 ct", "0.4 g", , []]);
// The old and the new price together.
for (const t of ["$1,200 $1,000", "$1,000 $1,200", "$1,200.00\n$1,000.00", "Was $1,200 Now $1,000", "$1,200 $1,000 Save $200 (17%)", "-17% $1,000.00$1,00000\nList Price: $1,200.00$1,200.00", "USD 1,200 USD 1,000"]) cases.push([t, "-16.67% | -200 USD"]);
cases.push(["$49.99$39.99", "-20% | -10 USD"], ["1 200 грн 900 грн", "-25% | -300 UAH"], ["1 299,00 € 999,00 €", "-23.09% | -300 EUR"], ["2\u00a0499 ₴ 1\u00a0999 ₴", "-20.01% | -500 UAH"]);
for (const t of ["$10–$20", "from $10 to $20", "$5 $5", "$10 €20", "$1,200 $1,000 $900", "$19.99 ($1.25/oz)", "$1,000 or $50/mo", "$1,200 $20"]) cases.push([t, null]);
let bad = 0;
for (const [text, want, lengths, weights] of cases) {
  const r = convert(text, engine, undefined, lengths, weights), got = r && r.rows.map((x) => x.text).join(" | ");
  if (got !== want) { bad++; console.log(`✗ ${JSON.stringify(text)}: ${got} (expected ${want})`); }
}
console.log(`${cases.length - bad} of ${cases.length} passed`);
process.exit(bad ? 1 : 0);
