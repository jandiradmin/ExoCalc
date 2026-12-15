# ExoCalc for Google Sheets — Marketplace listing

Copy these into Google Cloud Console → Google Workspace Marketplace SDK.

## App Configuration
- App visibility: Public
- Installation settings: Individual + Admin install
- App integration: Google Workspace add-on → **Editor add-on**, Sheets
- Apps Script: Script ID of the project with `dist/ExoCalc.gs` + `dist/appsscript.json`, deployment version (Deploy → New deployment → Add-on)
- OAuth scopes (same as appsscript.json):
  - https://www.googleapis.com/auth/spreadsheets.currentonly
  - https://www.googleapis.com/auth/script.container.ui
  - https://www.googleapis.com/auth/script.external_request
- Developer name: Yan Hordashevskyy
- Developer website: https://exokey.top/exocalc/
- Developer email: (your support email, typed in the console)

## Store Listing — common
- Category: Productivity (or Business tools → Office applications)
- Icons: icon-32.png, icon-48.png, icon-96.png, icon-128.png
- Card banner: banner-220x140.png
- Screenshots (1280×800, 1–5): take after testing, see the list at the end
- Terms of Service URL: https://exokey.top/exocalc/terms/
- Privacy Policy URL: https://exokey.top/exocalc/privacy/
- Support URL: https://exokey.top/feedback/?product=exocalc
- Help URL: https://exokey.top/exocalc/sheets/

OAuth consent screen (Google Auth Platform → Branding): app name ExoCalc, logo icon-128.png,
home page https://exokey.top/exocalc/, same privacy and terms URLs, authorized domain `exokey.top`.

---

## English (default)

**Application name:** ExoCalc

**Short description (≤200):**
Calculate in plain words right in a cell: =EXOCALC("100 USD in EUR"), units, feet and inches, percentages, dates. Live currency and crypto rates.

**Detailed description:**
ExoCalc brings the notepad calculator to Google Sheets. Write a calculation the way you would say it, and the cell shows the answer.

Formulas:
• =EXOCALC("100 USD in EUR") — the number, ready for further formulas
• =EXOCALC_TEXT("1780 mm in ft in") — the result as text: 5′ 10.08″
• =EXOCALC_UNIT("70 kg in lb") — the unit of the result: lb
• =EXOCALC_CONVERT(B2; "CNY"; "USD") — convert a cell from one currency or unit to another
• =EXOCALC_LINES(A2:A20) — a column works like an ExoCalc sheet, with variables, prev and sum
• =EXOCALC_WORDS(B2) — a number in words; =EXOCALC_MONEYWORDS(B2; "UAH") — an amount in words, as in invoices (English, Ukrainian, Russian)

What it understands:
• 160+ currencies and crypto (BTC, ETH, USDT…), codes, signs and names: $, €, ₴, ¥, RMB, 元, 万元
• the official NBU hryvnia rate
• units: length, area, volume, mass, speed, temperature, data, time; feet and inches, pounds and ounces
• percentages: 20% of 150, 1200 + 15%, 10% off 80
• dates and times: 31.12.2026 − today, 15:00 Kyiv in New York
• words in English, Ukrainian, Russian, Spanish and French

Menu Extensions → ExoCalc: Help (sidebar with all examples), Insert examples on a new sheet, Refresh rates and recalculate.

Rates are downloaded from public sources and cached for 4 hours. The add-on does not send your data anywhere and has no accounts, ads or tracking. Free and open source (MIT).

ExoCalc is also available as an app for Mac, Windows, iPhone, iPad and Android: exokey.top/exocalc

Google Sheets™ and Google Workspace™ are trademarks of Google LLC. ExoCalc is not affiliated with or endorsed by Google.

---

## Українська

**Назва:** ExoCalc

**Короткий опис:**
Рахуйте звичайними словами прямо в клітинці: =EXOCALC("100 USD in EUR"), одиниці, фути й дюйми, відсотки, дати. Актуальні курси валют і криптовалют.

**Докладний опис:**
ExoCalc приносить калькулятор-блокнот у Google Таблиці. Пишіть обчислення так, як сказали б уголос, — у клітинці з’явиться відповідь.

Формули:
• =EXOCALC("100 USD in EUR") — число, з яким можна рахувати далі
• =EXOCALC_TEXT("1780 mm in ft in") — результат текстом: 5′ 10.08″
• =EXOCALC_UNIT("70 kg in lb") — одиниця результату: lb
• =EXOCALC_CONVERT(B2; "UAH"; "USD") — переведення клітинки з однієї валюти чи одиниці в іншу
• =EXOCALC_LINES(A2:A20) — стовпець працює як аркуш ExoCalc, зі змінними, prev і sum

Що розуміє:
• понад 160 валют і криптовалюти (BTC, ETH, USDT…), коди, знаки й назви: $, €, ₴, ¥, грн, гривні
• офіційний курс НБУ
• одиниці: довжина, площа, об’єм, маса, швидкість, температура, дані, час; фути й дюйми, фунти й унції
• відсотки: 20% від 150, 1200 + 15%
• дати й час: 31.12.2026 − сьогодні, 15:00 Kyiv in New York
• слова українською, англійською, російською, іспанською та французькою

Меню Розширення → ExoCalc: Довідка (бічна панель з усіма прикладами), Вставити приклади на новий аркуш, Оновити курси й перерахувати.

Курси завантажуються з публічних джерел і кешуються на 4 години. Доповнення нікуди не надсилає ваші дані, у ньому немає акаунтів, реклами й відстеження. Безкоштовно, відкритий код (MIT).

ExoCalc також є програмою для Mac, Windows, iPhone, iPad і Android: exokey.top/exocalc

Google Sheets™ і Google Workspace™ — торговельні марки Google LLC. ExoCalc не пов’язаний із Google.

---

## Русский

**Название:** ExoCalc

**Краткое описание:**
Считайте обычными словами прямо в ячейке: =EXOCALC("100 USD in EUR"), единицы, футы и дюймы, проценты, даты. Актуальные курсы валют и криптовалют.

**Подробное описание:**
ExoCalc приносит калькулятор-блокнот в Google Таблицы. Пишите вычисление так, как сказали бы вслух, — в ячейке появится ответ.

Формулы:
• =EXOCALC("100 USD in EUR") — число, с которым можно считать дальше
• =EXOCALC_TEXT("1780 mm in ft in") — результат текстом: 5′ 10.08″
• =EXOCALC_UNIT("70 kg in lb") — единица результата: lb
• =EXOCALC_CONVERT(B2; "UAH"; "USD") — перевод ячейки из одной валюты или единицы в другую
• =EXOCALC_LINES(A2:A20) — столбец работает как лист ExoCalc, с переменными, prev и sum

Что понимает:
• более 160 валют и криптовалюты (BTC, ETH, USDT…), коды, знаки и названия: $, €, ₴, ¥, грн, гривны
• официальный курс НБУ
• единицы: длина, площадь, объём, масса, скорость, температура, данные, время; футы и дюймы, фунты и унции
• проценты: 20% от 150, 1200 + 15%
• даты и время: 31.12.2026 − сегодня, 15:00 Kyiv in New York
• слова на русском, украинском, английском, испанском и французском

Меню Расширения → ExoCalc: Справка (боковая панель со всеми примерами), Вставить примеры на новый лист, Обновить курсы и пересчитать.

Курсы загружаются из публичных источников и кешируются на 4 часа. Дополнение никуда не отправляет ваши данные, в нём нет аккаунтов, рекламы и отслеживания. Бесплатно, открытый код (MIT).

ExoCalc также есть в виде приложения для Mac, Windows, iPhone, iPad и Android: exokey.top/exocalc

Google Sheets™ и Google Workspace™ — товарные знаки Google LLC. ExoCalc не связан с Google.

---

## Screenshots to take (1280×800, PNG)
1. A sheet with a column of phrases (A) and =EXOCALC_TEXT results (B): currencies, ft/in, percentages, dates.
2. The "ExoCalc examples" sheet from the menu.
3. The help sidebar open next to the sheet.
4. Extensions → ExoCalc menu open.
5. =EXOCALC_LINES on a small budget column (variables, sum).

## Before submitting — check
- [ ] Tested in a real spreadsheet: formulas, menu, sidebar, examples, refresh
- [ ] Privacy and terms pages are live on exokey.top
- [ ] OAuth consent screen: Published (In production); brand verification passed
- [ ] Marketplace SDK: App Configuration + Store Listing filled, then Publish (Google review: days to weeks)
