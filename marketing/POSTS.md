# ExoCalc — launch posts

One post per place, by hand, from your own account. Reply to every comment in the first hours.
Best time: when the App Store and the Google Workspace Marketplace listings are live (put their links in).
Attach `docs/screenshot.png` (Mac) and `docs/media/sheets.png` (Sheets) where images are allowed.

---

## Hacker News — Show HN

Link: https://news.ycombinator.com/submit (URL field: https://github.com/jandiradmin/ExoCalc)

**Title:**
Show HN: ExoCalc – a free notepad calculator with currencies, units and feet/inches

**First comment (post it yourself right after submitting):**
Hi HN, I'm Yan from Kyiv. ExoCalc is a notepad calculator in the spirit of Numi and Soulver: you type math as plain text, line by line, and the answer appears on the right.

Things I needed myself and built in:
- currencies and crypto with live rates (and the official NBU rate for the hryvnia), cached for offline use
- units, including feet and inches like a tape measure: `1780 mm in ft in` → 5′ 10.08″, `10 mm in inch 1/16` → 3/8″
- time math: `18:45 - 9:30` → 9:15, `15:00 Kyiv in New York`
- variables, `prev`, `total`, comments
- words in English, Ukrainian and Russian

It runs on macOS (Swift/AppKit, notarized, Homebrew cask), Windows and Android (Tauri, JS port of the engine), iPhone/iPad, and as Google Sheets formulas (`=EXOCALC("100 USD in EUR")`). Free, MIT, no accounts, no tracking.

The engine is a hand-written lexer and a parser that evaluates while it parses; Swift and JS versions are kept in sync by a shared test list (~300 cases).

I'd love feedback on what you'd expect a notepad calculator to understand that it doesn't yet.

---

## Reddit — r/macapps

**Title:**
[Free] ExoCalc — notepad calculator with live currency rates, units and feet/inches (open source)

**Text:**
I made a free, open-source notepad calculator for Mac (also Windows, iPhone, Android and Google Sheets).

Type math as text, the answer shows on the right:
- `600 usd in eur`, `0.05 btc in usd` — live rates, work offline from cache
- `1780 mm in ft in` → 5′ 10.08″, `10 mm in inch 1/16` → 3/8″
- `18:45 - 9:30` → 9:15, `15:00 Kyiv in LA`
- `20% off 1500`, variables, totals, comments

Global hotkey, menu bar, searchable history, ⌘-click to copy "expression = result". Native Swift, universal binary, notarized, ~1 MB download. `brew install --cask jandiradmin/tap/exocalc`

GitHub: https://github.com/jandiradmin/ExoCalc · Site: https://exokey.top/exocalc/

No accounts, no ads, no telemetry. Feedback welcome!

(Read the subreddit rules first: some require the [Free]/[Open Source] tag or a weekly self-promo thread.)

---

## Reddit — r/googlesheets

**Title:**
I made a free add-on: =EXOCALC("100 USD in EUR") — currencies, units and feet/inches in plain words

**Text:**
Formulas:
- `=EXOCALC("133888 RMB in USD")` → a number
- `=EXOCALC_TEXT("1780 mm in ft in")` → 5′ 10.08″
- `=EXOCALC_CONVERT(B2, "CNY", "USD")` → convert a column
- `=EXOCALC_LINES(A2:A20)` → a column with variables and totals
- `=EXOCALC_MONEYWORDS(1234.56, "USD", "en")` → "One thousand two hundred thirty-four dollars and 56 cents" (also Ukrainian and Russian)

Rates from public sources, cached 4 hours. No data leaves the sheet. Free and open source.

Install: Google Workspace Marketplace → search "ExoCalc" (link: …). Guide: https://exokey.top/exocalc/sheets/

---

## Product Hunt

**Name:** ExoCalc
**Tagline (≤60):** Notepad calculator that speaks currencies, units and inches
**Topics:** Productivity, Mac, Calculators (or Developer Tools), Open Source
**Description:**
Type math as plain text, the answer appears on the right. Live currency and crypto rates, 15+ unit groups, feet and inches like a tape measure, time zones and dates, variables and totals. English, Ukrainian, Russian. Mac, Windows, iPhone, iPad, Android and Google Sheets. Free, open source, no accounts.

**Maker comment:**
I wanted Numi-style calculations that also know the hryvnia rate, metric↔imperial for building work and time sheets — on every device I use. So I built ExoCalc and kept one engine for all platforms. Tell me what it should understand next!

Gallery: docs/screenshot.png, docs/media/sheets.png, sheets/marketplace/screenshot-1-formulas.png, App Store screenshots.

---

## AlternativeTo

Add ExoCalc as an alternative to: Numi, Soulver, Calca, PCalc, Qalculate!
- Platforms: Mac, Windows, iPhone, iPad, Android, Google Sheets, Online
- License: Free, Open Source (MIT)
- Description: the Product Hunt description above.

---

## DOU (Україна) — стрічка / форум «Проєкти»

**Заголовок:**
ExoCalc — безкоштовний калькулятор-блокнот із курсом НБУ, одиницями й дюймами (open source)

**Текст:**
Привіт! Зробив калькулятор-блокнот: пишете обчислення текстом, відповідь з’являється праворуч.

- `600 доларів у гривнях` — за курсом НБУ або ринковим, працює й офлайн
- `0.05 btc у usd`, близько 160 валют
- одиниці, а також фути й дюйми як на рулетці: `10 мм у дюймах дробом` → 3/8″
- час: `18:45 - 9:30` → 9:15, `15:00 Kyiv in New York`
- змінні, `разом`, коментарі; українською, англійською й російською

Є для Mac, Windows, iPhone/iPad, Android і як формули для Google Таблиць: `=EXOCALC("100 USD в UAH")`, а ще сума прописом: `=EXOCALC_MONEYWORDS(1234,56; "UAH"; "uk")` → «Одна тисяча двісті тридцять чотири гривні 56 копійок».

Безкоштовно, відкритий код (MIT), без акаунтів і реклами.
Сайт: https://exokey.top/exocalc/ · GitHub: https://github.com/jandiradmin/ExoCalc

Буду радий відгукам: що ще має розуміти калькулятор?
