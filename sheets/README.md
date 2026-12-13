# ExoCalc for Google Sheets

[Українська](#українська) · [English](#english) · [Русский](#русский)

Formulas that calculate text the way ExoCalc does:

```
=EXOCALC("133888 RMB in USD")        → 19126.86
=EXOCALC(A2 & " in EUR")             → the amount in A2, in euros
=EXOCALC_CONVERT(B2, "CNY", "USD")   → a number from one currency to another
```

How to use the formulas (en/uk/ru): https://exokey.top/exocalc/sheets/

The file to install is [`dist/ExoCalc.gs`](dist/ExoCalc.gs) (also attached to every ExoCalc release as `ExoCalc-Sheets.gs`).

---

## Українська

### Встановлення (5 хвилин, один раз на таблицю)
1. Відкрийте таблицю → **Розширення → Apps Script**.
2. Видаліть усе у файлі `Code.gs` і вставте весь вміст `ExoCalc.gs`. Натисніть 💾 **Зберегти**.
3. Поверніться в таблицю й оновіть сторінку. З’явиться меню **Розширення → ExoCalc**.
4. Перший раз, коли виберете пункт меню, Google попросить дозвіл: **Продовжити → ваш акаунт → Додатково → Перейти до проєкту (небезпечно) → Дозволити**. Попередження «неперевірений застосунок» — бо скрипт ваш власний, а не з Marketplace. Дозвіл потрібен, щоб завантажувати курси валют і показувати меню.

Формули `=EXOCALC(…)` працюють одразу після кроку 2, без дозволу.

### Формули
| Формула | Що повертає |
|---|---|
| `=EXOCALC("100 USD у UAH")` | число в одиниці результату: `4150` |
| `=EXOCALC(A2)` або `=EXOCALC(A2:A50)` | текст із клітинки або діапазону, по результату на клітинку |
| `=EXOCALC_TEXT(A2)` | текст з одиницею: `19 126,86 USD` |
| `=EXOCALC_UNIT(A2)` | одиниця або код результату: `USD`, `km`, `°C` |
| `=EXOCALC_CONVERT(B2; "CNY"; "USD")` | число з однієї валюти чи одиниці в іншу |
| `=EXOCALC_LINES(A2:A20)` | стовпець як аркуш ExoCalc: змінні (`ціна = 1250`), `prev`, `разом` |

Дати повертаються як дати, час (`18:15 - 9:40`) — як текст `8:35`, відсотки (`50%`) — як `0,5`.

### Меню Розширення → ExoCalc
- **Довідка** — бічна панель з усіма формулами та прикладами.
- **Вставити приклади на новий аркуш** — аркуш «ExoCalc — приклади»: текст, формула й результат поруч.
- **Оновити курси й перерахувати** — свіжі курси та перерахунок усіх формул EXOCALC у файлі.

### Курси
open.er-api.com, гривня — за НБУ, крипта — CoinGecko. Зберігаються на 4 години. Формули Google перераховує, коли змінюється їхній текст або клітинки, на які вони посилаються; щоб примусово взяти нові курси — меню **Оновити курси й перерахувати**.

### Валюти
Пишіть коди: `USD`, `EUR`, `UAH`, `CNY` або `RMB`, `JPY`. Китайські записи теж розуміє: `133888元`, `CNY133888`, `13.39万元` (万 = 10 000), `CN¥`. Знак `¥` рахується як **китайський юань**, для японської єни пишіть `JPY`.

### Помилки
`#ERROR!` у клітинці — наведіть на неї: там пояснення, що саме не зрозуміло. Мова підказок — як у налаштуваннях таблиці (**Файл → Налаштування → Мовний стандарт**).

---

## English

### Install (5 minutes, once per spreadsheet)
1. Open the spreadsheet → **Extensions → Apps Script**.
2. Delete everything in `Code.gs` and paste the whole `ExoCalc.gs`. Click 💾 **Save**.
3. Go back to the spreadsheet and reload the page. **Extensions → ExoCalc** appears.
4. The first time you pick a menu item, Google asks for permission: **Continue → your account → Advanced → Go to project (unsafe) → Allow**. The “unverified app” warning is there because the script is your own, not from the Marketplace. The permission is for fetching exchange rates and showing the menu.

`=EXOCALC(…)` formulas work right after step 2, without any permission.

### Formulas
| Formula | Returns |
|---|---|
| `=EXOCALC("100 USD in UAH")` | a number in the unit of the result: `4150` |
| `=EXOCALC(A2)` or `=EXOCALC(A2:A50)` | text from a cell or a range, one result per cell |
| `=EXOCALC_TEXT(A2)` | text with the unit: `19,126.86 USD` |
| `=EXOCALC_UNIT(A2)` | the unit or code of the result: `USD`, `km`, `°C` |
| `=EXOCALC_CONVERT(B2, "CNY", "USD")` | a number from one currency or unit to another |
| `=EXOCALC_LINES(A2:A20)` | a column like an ExoCalc sheet: variables (`price = 1250`), `prev`, `sum` |

Dates come back as dates, times (`18:15 - 9:40`) as text `8:35`, percentages (`50%`) as `0.5`.

### Extensions → ExoCalc menu
- **Help** — a sidebar with all formulas and examples.
- **Insert examples on a new sheet** — an “ExoCalc — examples” sheet: text, formula and result side by side.
- **Refresh rates and recalculate** — fresh rates and every EXOCALC formula in the file recalculated.

### Rates
open.er-api.com, hryvnia at the NBU rate, crypto from CoinGecko. Kept for 4 hours. Google recalculates a formula when its text or the cells it reads change; to force new rates use **Refresh rates and recalculate**.

### Currencies
Write codes: `USD`, `EUR`, `UAH`, `CNY` or `RMB`, `JPY`. Chinese notations work too: `133888元`, `CNY133888`, `13.39万元` (万 = 10,000), `CN¥`. The `¥` sign counts as **Chinese yuan**; write `JPY` for Japanese yen.

### Errors
`#ERROR!` in a cell — hover over it to see what wasn't understood. Messages follow the spreadsheet's locale (**File → Settings → Locale**).

---

## Русский

### Установка (5 минут, один раз на таблицу)
1. Откройте таблицу → **Расширения → Apps Script**.
2. Удалите всё в файле `Code.gs` и вставьте весь `ExoCalc.gs`. Нажмите 💾 **Сохранить**.
3. Вернитесь в таблицу и обновите страницу. Появится меню **Расширения → ExoCalc**.
4. Первый раз, когда выберете пункт меню, Google попросит разрешение: **Продолжить → ваш аккаунт → Дополнительно → Перейти к проекту (небезопасно) → Разрешить**. Предупреждение «непроверенное приложение» — потому что скрипт ваш собственный, а не из Marketplace. Разрешение нужно, чтобы загружать курсы и показывать меню.

Формулы `=EXOCALC(…)` работают сразу после шага 2, без разрешения.

### Формулы
| Формула | Что возвращает |
|---|---|
| `=EXOCALC("100 USD в UAH")` | число в единице результата: `4150` |
| `=EXOCALC(A2)` или `=EXOCALC(A2:A50)` | текст из ячейки или диапазона, по результату на ячейку |
| `=EXOCALC_TEXT(A2)` | текст с единицей: `19 126,86 USD` |
| `=EXOCALC_UNIT(A2)` | единица или код результата: `USD`, `km`, `°C` |
| `=EXOCALC_CONVERT(B2; "CNY"; "USD")` | число из одной валюты или единицы в другую |
| `=EXOCALC_LINES(A2:A20)` | столбец как лист ExoCalc: переменные (`цена = 1250`), `prev`, `итого` |

Даты возвращаются датами, время (`18:15 - 9:40`) — текстом `8:35`, проценты (`50%`) — как `0,5`.

### Меню Розширення → ExoCalc
- **Справка** — боковая панель со всеми формулами и примерами.
- **Вставить примеры на новый лист** — лист «ExoCalc — примеры»: текст, формула и результат рядом.
- **Обновить курсы и пересчитать** — свежие курсы и пересчёт всех формул EXOCALC в файле.

### Курсы
open.er-api.com, гривна — по НБУ, крипта — CoinGecko. Хранятся 4 часа. Google пересчитывает формулу, когда меняется её текст или ячейки, на которые она ссылается; чтобы взять новые курсы сразу — меню **Обновить курсы и пересчитать**.

### Валюты
Пишите коды: `USD`, `EUR`, `UAH`, `CNY` или `RMB`, `JPY`. Китайские записи тоже понимает: `133888元`, `CNY133888`, `13.39万元` (万 = 10 000), `CN¥`. Знак `¥` считается **китайским юанем**, для японской иены пишите `JPY`.

### Ошибки
`#ERROR!` в ячейке — наведите на неё: там объяснение, что именно не понято. Язык подсказок — как в настройках таблицы (**Файл → Настройки → Региональные настройки**).

---

## For developers
- `node build.mjs` — builds `dist/ExoCalc.gs` from `windows/src/{datetime,data,engine}.js` + `src/main.js` + `src/help.html`. Rebuild after every engine change.
- `node test.mjs` — runs the built file in Node with stand-ins for UrlFetchApp, CacheService and SpreadsheetApp.
