# ExoCalc

**Type math as plain text, see the answer on the right.** A free notepad calculator with live currency and crypto rates, units, feet and inches, time and dates — in English, Ukrainian and Russian.

**[English](#english) · [Українська](#українська) · [Русский](#русский)**

| Platform | Get it |
|---|---|
| **macOS 12+** (Apple Silicon + Intel) | [ExoCalc-macOS.zip](https://github.com/jandiradmin/ExoCalc/releases/latest/download/ExoCalc-macOS.zip) (notarized) · `brew install --cask jandiradmin/tap/exocalc` · Mac App Store (in review) |
| **Windows 10/11** | [Installer .exe](https://github.com/jandiradmin/ExoCalc/releases/latest) |
| **iPhone / iPad** | App Store (in review) |
| **Android** | [.apk](https://github.com/jandiradmin/ExoCalc/releases/latest) |
| **Google Sheets** | `=EXOCALC("100 USD in EUR")` — [guide](https://exokey.top/exocalc/sheets/), Google Workspace Marketplace |
| **Web** | [exokey.top/exocalc](https://exokey.top/exocalc/) |

![macOS 12+](https://img.shields.io/badge/macOS-12%2B-black) ![Windows 10/11](https://img.shields.io/badge/Windows-10%2F11-0078D6) ![iOS](https://img.shields.io/badge/iOS-iPhone%20%2B%20iPad-blue) ![Android](https://img.shields.io/badge/Android-arm64-3DDC84) ![License: MIT](https://img.shields.io/badge/license-MIT-green)

<p align="center"><img src="docs/screenshot.png" width="560" alt="ExoCalc on macOS"></p>

```
rent = 800 usd                 800 USD
food = 350 usd                 350 USD
rent + food in uah             … UAH (live rate)
1780 mm in ft in               5′ 10.08″
10 mm in inch 1/16             ⅜″
18:45 - 9:30                   9:15
15:00 Kyiv in New York         08:00 New York
20% off 1500                   1,200
```

No accounts, no ads, no tracking. Everything stays on your device; the only network requests fetch exchange rates.

<p align="center"><a href="https://buymeacoffee.com/exokey"><img src="https://img.shields.io/badge/Buy%20me%20a%20coffee-exokey-FFDD00?logo=buymeacoffee&logoColor=black" alt="Buy Me a Coffee"></a></p>

<p align="center"><img src="docs/media/sheets.png" width="640" alt="ExoCalc in Google Sheets"></p>

---

## English

ExoCalc is a minimalist notepad calculator for macOS, Windows, iPhone, iPad, Android and Google Sheets. Type calculations line by line and the result appears on the right. It converts currencies (world rates, the official NBU hryvnia rate, crypto) and units, and understands plain English, Ukrainian and Russian words.

### Features

- **Any arithmetic:** `+ - * / ^ mod !`, parentheses, `800x12`, `0xFF`, `1e6`, `5k`, `2.5 million`
- **Numbers in any format:** `300,000.00` · `300 000,00` · `30000,00` · `1.234.567`
- **Percentages:** `100 + 15%`, `15% of 800`, `20% off 1500`; what percent 1000 is of 1200: `1000/1200%`, how much less: `1000/1200%-100`
- **Currencies:** `600 usd in uah`, `$20 + €15`, `0.05 btc in usd`. About 160 currencies plus BTC, ETH, USDT, SOL, TON and more; hryvnia at the official NBU rate (optional); rates cached for offline use
- **Units:** length, area, volume, mass, time, temperature, data, speed, angle, energy, power, pressure, frequency, fuel economy, flow rate: `18 celsius in fahrenheit`, `100 km in miles`, `9 l/100km in mpg`, `1500 m3/h in l/s`, `1500 m3/h in m/s at 500 mm` (speed in a pipe)
- **Feet and inches:** `1780 mm in ft in` → `5′ 10.08″`, `2 3/4" in mm`, tape-measure fractions `10 mm in inch 1/16` → `⅜″`, `80 kg in lb oz`
- **Time and dates:** `18:45 - 9:30` → `9:15`, `0:45 + 0:30 + 1:15` → `2:30`, `8:30 * $25` → `212.5 USD`, `23:30 + 2 h` → `01:30 (+1 d)`, `15:00 Kyiv in LA`, `now in Kyiv`, `today + 30 days`, `12/31/2026 - today in weeks`, `31.01.2027 + 1 month`
- **Functions:** `sqrt round floor ceil sin cos tan ln log min max avg sum`, constants `pi e`
- **Variables and totals:** `price = 1250`, `prev`, `total`, `avg`, labels `Rent: 2000`, comments `#` and `//`
- **Number bases:** `hex`, `bin`, `oct`, `sci`
- **Always at hand:** runs in the background with a global hotkey (default ⌃⌥=), in the Dock and the menu bar
- **Memory:** the sheet is saved automatically, and searchable history opens with ⌘Y
- **Copying:** click a result to copy it; ⌘-click an expression (Windows: Ctrl+click) or ⇧⌘C copies “expression = result”, ⌥⌘C copies the whole sheet
- **Help:** F1 opens help with live examples, F5 autocompletes
- **Settings:** language (EN/UK/RU), decimal and thousands separators, decimal places, monospaced font, hotkey
- **CLI:** `exocalc "600 usd in uah"`

### Download

**[⬇ Latest release](https://github.com/jandiradmin/ExoCalc/releases/latest)**

- **Windows 10/11:** `ExoCalc_x.y.z_x64-setup.exe`. If SmartScreen warns, click *More info → Run anyway*. Global hotkey: Ctrl+Alt+C.
- **macOS 12+ (Apple Silicon and Intel):** `ExoCalc-macOS.zip` (signed and notarized). Unzip and move ExoCalc.app to Applications. Or `brew install --cask jandiradmin/tap/exocalc`.

### Support

ExoCalc is free. If it helps you, you can [buy me a coffee ☕](https://buymeacoffee.com/exokey). More ExoKey apps: [exokey.top](https://exokey.top/).

### Install from source

Runs on Apple Silicon and Intel Macs. Requires macOS 12+ and the Command Line Tools (`xcode-select --install`). Xcode is not needed.

```
git clone https://github.com/jandiradmin/ExoCalc.git && cd ExoCalc
./build.sh --install
```

Windows: `cd windows && npm ci && npx tauri build` (Rust and Node.js required).

### Data and privacy

Everything is stored locally in `~/Library/Application Support/ExoCalc/`. The only network requests fetch exchange rates from open.er-api.com, bank.gov.ua and api.coingecko.com.

### Code signing policy

Windows releases are built by [GitHub Actions](.github/workflows/windows.yml) from this repository. Free code signing is provided by [SignPath.io](https://about.signpath.io), certificate by [SignPath Foundation](https://signpath.org).

- Committers and reviewers: [Yan Hordashevskyy](https://github.com/jandiradmin)
- Approvers: [Yan Hordashevskyy](https://github.com/jandiradmin)

Privacy: ExoCalc does not send any personal data. Network requests are made only to fetch exchange rates (open.er-api.com, bank.gov.ua, api.coingecko.com, api.coinbase.com) and to check GitHub Releases for updates.

---

## Українська

ExoCalc — мінімалістичний калькулятор-блокнот для macOS, Windows, iPhone, iPad, Android і Google Таблиць. Пишіть обчислення рядками, результат з’являється праворуч. Перераховує валюти (світові курси, офіційний курс гривні НБУ, криптовалюти) та одиниці виміру, розуміє звичайні слова українською, англійською й російською.

### Можливості

- **Будь-яка арифметика:** `+ - * / ^ mod !`, дужки, `800x12`, `0xFF`, `1e6`, `5k`, `2.5 мільйон`
- **Числа в будь-якому форматі:** `300,000.00` · `300 000,00` · `30000,00` · `1.234.567`
- **Відсотки:** `100 + 15%`, `15% від 800`, `20% off 1500`; скільки відсотків 1000 від 1200: `1000/1200%`, на скільки менше: `1000/1200%-100`
- **Валюти:** `600 доларів у гривнях`, `$20 + €15`, `0.05 btc у usd`. Близько 160 валют плюс BTC, ETH, USDT, SOL, TON та інші; гривня за офіційним курсом НБУ (вмикається); курси зберігаються для роботи офлайн
- **Одиниці:** довжина, площа, об’єм, маса, час, температура, дані, швидкість, кути, енергія, потужність, тиск, частота, витрата пального, витрата рідини: `18 цельсія у фаренгейтах`, `100 км у милях`, `9 л/100км у mpg`, `1500 м3/год у л/с`, `1500 м3/год у м/с при 500 мм` (швидкість у трубі)
- **Фути й дюйми:** `1780 mm in ft in` → `5′ 10.08″`, `2 3/4" у мм`, дроби як на рулетці `10 мм у дюймах дробом` → `⅜″`, `80 kg in lb oz`
- **Час і дати:** `18:45 - 9:30` → `9:15`, `0:45 + 0:30 + 1:15` → `2:30`, `8:30 * $25` → `212.5 USD`, `23:30 + 2 h` → `01:30 (+1 d)`, `15:00 Kyiv in LA`, `now in Kyiv`, `today + 30 days`, `12/31/2026 - today in weeks`, `31.01.2027 + 1 month`
- **Функції:** `sqrt round floor ceil sin cos tan ln log min max avg sum`, константи `pi e`
- **Змінні й підсумки:** `ціна = 1250`, `попер`, `разом`, `середнє`, підписи `Оренда: 2000`, коментарі `#` і `//`
- **Системи числення:** `hex`, `bin`, `oct`, `sci`
- **Завжди під рукою:** працює у фоні, глобальна гаряча клавіша (за замовчуванням ⌃⌥=), значок у Dock і рядку меню
- **Пам’ять:** аркуш зберігається автоматично, історія з пошуком відкривається через ⌘Y
- **Копіювання:** клік по результату копіює його; ⌘-клік по виразу (Windows: Ctrl+клік) або ⇧⌘C — «вираз = результат», ⌥⌘C — весь аркуш
- **Довідка:** F1 — довідка з живими прикладами, F5 — автодоповнення
- **Налаштування:** мова (UK/EN/RU), десятковий роздільник і роздільник тисяч, кількість знаків, моноширинний шрифт, гаряча клавіша
- **Командний рядок:** `exocalc "600 usd in uah"`

### Завантаження

**[⬇ Остання версія](https://github.com/jandiradmin/ExoCalc/releases/latest)**

- **Windows 10/11:** `ExoCalc_x.y.z_x64-setup.exe`. Якщо SmartScreen попередить, натисніть *Докладніше → Усе одно запустити*. Гаряча клавіша: Ctrl+Alt+C.
- **macOS 12+ (Apple Silicon та Intel):** `ExoCalc-macOS.zip` (підписана й нотаризована). Розпакуйте й перенесіть ExoCalc.app у «Програми». Або `brew install --cask jandiradmin/tap/exocalc`.

### Підтримати

ExoCalc безкоштовний. Якщо він вам корисний, можна [пригостити кавою ☕](https://buymeacoffee.com/exokey). Інші програми ExoKey: [exokey.top](https://exokey.top/).

### Встановлення з вихідного коду

Працює на Mac з Apple Silicon та Intel. Потрібні macOS 12+ і Command Line Tools (`xcode-select --install`). Xcode не потрібен.

```
git clone https://github.com/jandiradmin/ExoCalc.git && cd ExoCalc
./build.sh --install
```

Windows: `cd windows && npm ci && npx tauri build` (Rust and Node.js required).

### Дані та приватність

Усе зберігається локально в `~/Library/Application Support/ExoCalc/`. Мережеві запити — лише курси валют з open.er-api.com, bank.gov.ua та api.coingecko.com.

---

## Русский

ExoCalc — минималистичный калькулятор-блокнот для macOS, Windows, iPhone, iPad, Android и Google Таблиц. Пишите вычисления строками, результат появляется справа. Пересчитывает валюты (мировые курсы, официальный курс гривны НБУ, криптовалюты) и единицы измерения, понимает обычные слова на русском, украинском и английском.

### Возможности

- **Любая арифметика:** `+ - * / ^ mod !`, скобки, `800x12`, `0xFF`, `1e6`, `5k`, `2.5 млн`
- **Числа в любом формате:** `300,000.00` · `300 000,00` · `30000,00` · `1.234.567`
- **Проценты:** `100 + 15%`, `15% от 800`, `20% off 1500`; сколько процентов 1000 от 1200: `1000/1200%`, на сколько меньше: `1000/1200%-100`
- **Валюты:** `600 долларов в гривнах`, `$20 + €15`, `0.05 btc в usd`. Около 160 валют плюс BTC, ETH, USDT, SOL, TON и другие; гривна по официальному курсу НБУ (включается); курсы сохраняются для работы офлайн
- **Единицы:** длина, площадь, объём, масса, время, температура, данные, скорость, углы, энергия, мощность, давление, частота, расход топлива, расход жидкости: `18 цельсия в фаренгейтах`, `100 км в милях`, `9 л/100км в mpg`, `1500 м3/ч в л/с`, `1500 м3/ч в м/с при 500 мм` (скорость в трубе)
- **Футы и дюймы:** `1780 mm in ft in` → `5′ 10.08″`, `2 3/4" в мм`, дроби как на рулетке `10 мм в дюймах дробью` → `⅜″`, `80 kg in lb oz`
- **Время и даты:** `18:45 - 9:30` → `9:15`, `0:45 + 0:30 + 1:15` → `2:30`, `8:30 * $25` → `212.5 USD`, `23:30 + 2 h` → `01:30 (+1 d)`, `15:00 Kyiv in LA`, `now in Kyiv`, `today + 30 days`, `12/31/2026 - today in weeks`, `31.01.2027 + 1 month`
- **Функции:** `sqrt round floor ceil sin cos tan ln log min max avg sum`, константы `pi e`
- **Переменные и итоги:** `цена = 1250`, `пред`, `итого`, `среднее`, подписи `Аренда: 2000`, комментарии `#` и `//`
- **Системы счисления:** `hex`, `bin`, `oct`, `sci`
- **Всегда под рукой:** работает в фоне, глобальная горячая клавиша (по умолчанию ⌃⌥=), значок в Dock и строке меню
- **Память:** лист сохраняется автоматически, история с поиском открывается по ⌘Y
- **Копирование:** клик по результату копирует его; ⌘-клик по выражению (Windows: Ctrl+клик) или ⇧⌘C — «выражение = результат», ⌥⌘C — весь лист
- **Справка:** F1 — справка с живыми примерами, F5 — автодополнение
- **Настройки:** язык (RU/UK/EN), десятичный разделитель и разделитель тысяч, число знаков, моноширинный шрифт, горячая клавиша
- **Командная строка:** `exocalc "600 usd in uah"`

### Скачать

**[⬇ Последняя версия](https://github.com/jandiradmin/ExoCalc/releases/latest)**

- **Windows 10/11:** `ExoCalc_x.y.z_x64-setup.exe`. Если SmartScreen предупредит, нажмите *Подробнее → Выполнить в любом случае*. Горячая клавиша: Ctrl+Alt+C.
- **macOS 12+ (Apple Silicon и Intel):** `ExoCalc-macOS.zip` (подписана и нотаризована). Распакуйте и перенесите ExoCalc.app в «Программы». Или `brew install --cask jandiradmin/tap/exocalc`.

### Поддержать

ExoCalc бесплатный. Если он вам полезен, можно [угостить кофе ☕](https://buymeacoffee.com/exokey). Другие программы ExoKey: [exokey.top](https://exokey.top/).

### Установка из исходников

Работает на Mac с Apple Silicon и Intel. Нужны macOS 12+ и Command Line Tools (`xcode-select --install`). Xcode не нужен.

```
git clone https://github.com/jandiradmin/ExoCalc.git && cd ExoCalc
./build.sh --install
```

Windows: `cd windows && npm ci && npx tauri build` (Rust and Node.js required).

### Данные и приватность

Всё хранится локально в `~/Library/Application Support/ExoCalc/`. Сетевые запросы — только курсы валют с open.er-api.com, bank.gov.ua и api.coingecko.com.

---

MIT License © 2026 Yan Hordashevskyy
