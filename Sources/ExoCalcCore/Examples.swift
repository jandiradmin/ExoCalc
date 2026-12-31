import Foundation

/// Example sheets and help examples shared by the Mac and iPhone/iPad apps.
public enum Examples {
    static let percentExamples = ["1000/1200%", "1000/1200%-100", "1200/1000%-100", "1000/20%", "1200/120%", "1000/80%"]

    /// Descriptions in the help: for an example, or for a section by its title.
    public static func helpNotes() -> [String: String] {
        var notes = [tr("hPctHow"): tr("pctRule")]
        for (n, ex) in percentExamples.enumerated() { notes[ex] = tr("pct\(n + 1)") }
        return notes
    }

    public static func helpSections() -> [(String, [String])] {
        let ru = L10n.lang == .ru, uk = L10n.lang == .uk, es = L10n.lang == .es, fr = L10n.lang == .fr
        let conv = ru ? "в" : (uk ? "у" : (es || fr ? "en" : "in"))
        return [
            (tr("hArith"), ["2 + 3 * 4", "(2 + 3) * 4", "2^10", "10 mod 3", "5!", "800 * 12", "800x12", "1/3"]),
            (tr("hNumbers"), ["300,000.00 * 2", "300 000,00 * 2", "30000,00 * 8", "1.5 + 1,5", "19,480.00 + 2150"]),
            (tr("hPercent"), ["100 + 15%", "250 - 20%",
                              ru ? "15% от 800" : (uk ? "15% від 800" : (es || fr ? "15% de 800" : "15% of 800")),
                              ru ? "20% от $1500" : (uk ? "20% від $1500" : (es || fr ? "20% de $1500" : "20% of $1500")),
                              ru ? "15% от 2 ч" : (uk ? "15% від 2 год" : (es || fr ? "15% de 2 h" : "15% of 2 h")),
                              "20% off 1500", "5% on 200"]),
            (tr("hPctHow"), percentExamples),
            (tr("hFunc"), ["sqrt(144)", "sqrt 2", "sin(30 deg)", "cos(pi)", "log(1000)", "ln(e)",
                           "round(3.14159; 1)", "max(3; 9; 4)", "avg(10; 20; 60)", "2 pi",
                           "random", "random(6)", "random(1; 100)", "random(0.5; 1.5)",
                           ru ? "random от 1 до 100" : (uk ? "random від 1 до 100"
                                : (es ? "random de 1 a 100" : (fr ? "random de 1 à 100" : "random 1 to 100")))]),
            (tr("hCurrency"), ru ? ["600 usd в uah", "600 долларов в гривнах", "$20 + €15", "100 евро в грн",
                                    "1000 грн в долларах", "0.05 btc в usd", "1 eth в гривнах"]
                            : uk ? ["600 usd у uah", "600 доларів у гривнях", "$20 + €15", "100 євро у грн",
                                    "1000 грн у доларах", "0.05 btc у usd", "1 eth у гривнях"]
                            : es ? ["600 usd en eur", "600 dólares en euros", "$20 + €15", "100 euros en dólares",
                                    "100 libras esterlinas en euros", "0.05 btc en usd", "1 eth en euros"]
                            : fr ? ["600 usd en eur", "600 dollars en euros", "$20 + €15", "100 euros en dollars",
                                    "100 livres sterling en euros", "0.05 btc en usd", "1 eth en euros"]
                                 : ["600 usd in uah", "$20 + €15", "100 eur in uah", "1000 uah in usd",
                                    "0.05 btc in usd", "1 eth in uah"]),
            (tr("hUnits"), ru ? ["18 цельсия в фаренгейтах", "100 км в милях", "5 футов в см", "70 кг в фунтах", "178 см в футах и дюймах", "5′ 10 1/2″ в см", "10 мм в дюймах дробью", "80 кг в фунтах и унциях",
                                 "1.5 часа в минутах", "1 GB \(conv) MB", "100 км/ч в m/s", "3 m * 4 m",
                                 "120 км / 1.5 ч", "10 соток в м2", "1 км + 300 м", "9 л/100км в mpg", "30 mpg в л/100км", "100 км/ч в м/сек", "1500 м3/ч в л/с", "1500 м3/ч в м/с при 500 мм", "2 м/с в м3/ч при 100 мм", "30 л/мин в м/с при 1 дюйм", "150 л.с. в кВт", "12000 BTU/h в кВт", "500 мА в А", "10 А * 220 В", "2000 Вт / 120 В"]
                         : uk ? ["18 цельсія у фаренгейтах", "100 км у милях", "5 футів у см", "70 кг у фунтах", "178 см у футах і дюймах", "5′ 10 1/2″ у см", "10 мм у дюймах дробом", "80 кг у фунтах і унціях",
                                 "1.5 години у хвилинах", "1 GB \(conv) MB", "100 км/ч у m/s", "3 m * 4 m",
                                 "120 км / 1.5 години", "1 км + 300 м", "9 л/100км у mpg", "30 mpg у л/100км", "100 км/год у м/сек", "1500 м3/год у л/с", "1500 м3/год у м/с при 500 мм", "2 м/с у м3/год при 100 мм", "30 л/хв у м/с при 1 дюйм", "150 к.с. у кВт", "12000 BTU/h у кВт", "500 мА у А", "10 А * 220 В", "2000 Вт / 120 В"]
                         : es ? ["18 centígrados en fahrenheit", "100 km en millas", "5 pies en cm", "70 kg en libras", "178 cm en pies y pulgadas", "5′ 10 1/2″ en cm", "10 mm en pulgadas 1/16", "80 kg in lb oz",
                                 "1.5 horas en minutos", "1 GB en MB", "100 km/h en m/s", "3 m * 4 m",
                                 "120 km / 1.5 h", "1 km + 300 m", "9 l/100km en mpg", "30 mpg en l/100km", "100 km/h en m/sec", "1500 m3/h en l/s", "1500 m3/h en m/s at 500 mm", "2 m/s en m3/h at 100 mm", "30 l/min en m/s at 1 inch", "150 hp en kW", "12000 BTU/h en kW", "500 mA en A", "10 A * 220 V", "2000 W / 120 V"]
                         : fr ? ["18 celsius en fahrenheit", "100 km en miles", "5 pieds en cm", "70 kg en livres", "178 cm en pieds et pouces", "5′ 10 1/2″ en cm", "10 mm en pouces 1/16", "80 kg in lb oz",
                                 "1.5 heures en minutes", "1 GB en MB", "100 km/h en m/s", "3 m * 4 m",
                                 "120 km / 1.5 h", "1 km + 300 m", "9 l/100km en mpg", "30 mpg en l/100km", "100 km/h en m/sec", "1500 m3/h en l/s", "1500 m3/h en m/s at 500 mm", "2 m/s en m3/h at 100 mm", "30 l/min en m/s at 1 inch", "150 hp en kW", "12000 BTU/h en kW", "500 mA en A", "10 A * 220 V", "2000 W / 120 V"]
                              : ["18 celsius in fahrenheit", "100 km in miles", "5 ft in cm", "70 kg in lb", "1780 mm in ft in", "5′ 10 1/2″ in cm", "10 mm in in 1/16", "80 kg in lb oz",
                                 "1.5 hours in minutes", "1 GB in MB", "100 km/h in m/s", "3 m * 4 m",
                                 "120 km / 1.5 h", "1 km + 300 m", "9 l/100km in mpg", "30 mpg in l/100km", "100 km/h in m/sec", "1500 m3/h in l/s", "1500 m3/h in m/s at 500 mm", "2 m/s in m3/h at 100 mm", "30 l/min in m/s at 1 inch", "150 hp in kW", "12000 BTU/h in kW", "500 mA in A", "10 A * 220 V", "2000 W / 120 V"]),
            (tr("hCoords"), ["34°07'02.72\"N", "118°14'23.54\"W", "34°07'02.72\"N 118°14'23.54\"W", "34.117422° \(conv) dms",
                              "34.117422, -118.239872 \(conv) dms", "34°07'02.72\"N \(conv) dm"]
                + (ru ? ["50°27'01\" с. ш."] : uk ? ["50°27'01\" пн. ш."] : [])),
            (tr("hTime"), ru ? ["12:30 + 1 h 15 min", "23:30 + 2 h", "18:15 - 9:40", "8 h 35 min в мин", "3pm + 30 min", "сейчас", "сейчас в Киеве", "15:00 Киев в LA"]
                        : uk ? ["12:30 + 1 h 15 min", "23:30 + 2 h", "18:15 - 9:40", "8 h 35 min у хв", "3pm + 30 min", "зараз", "зараз у Києві", "15:00 Київ у LA"]
                        : es ? ["12:30 + 1 h 15 min", "23:30 + 2 h", "18:15 - 9:40", "8 h 35 min en min", "3pm + 30 min", "ahora", "ahora en Madrid", "15:00 Madrid en LA"]
                        : fr ? ["12:30 + 1 h 15 min", "23:30 + 2 h", "18:15 - 9:40", "8 h 35 min en min", "3pm + 30 min", "maintenant", "15:00 Paris en Tokyo", "15:00 Paris en LA"]
                             : ["12:30 + 1 h 15 min", "23:30 + 2 h", "18:15 - 9:40", "8 h 35 min in min", "3pm + 30 min", "now", "now in Kyiv", "15:00 Kyiv in LA"]),
            (tr("hDates"), ru ? ["сегодня + 30 дней", "12.12.2026 + 2 недели", "31.01.2027 + 1 месяц", "31.12.2026 - сегодня", "до 31.12", "до 31.12 в неделях", "12 декабря 2026"]
                         : uk ? ["сьогодні + 30 днів", "12.12.2026 + 2 тижні", "31.01.2027 + 1 місяць", "31.12.2026 - сьогодні", "до 31.12", "до 31.12 у тижнях", "12 грудня 2026"]
                         : es ? ["hoy + 30 días", "12.12.2026 + 2 semanas", "31.01.2027 + 1 mes", "31.12.2026 - hoy", "hasta 31.12", "hasta 31.12 en semanas", "12 diciembre 2026"]
                         : fr ? ["aujourd’hui + 30 jours", "12.12.2026 + 2 semaines", "31.01.2027 + 1 mois", "31.12.2026 - aujourd’hui", "31.12.2026 - aujourd’hui en semaines", "demain", "12 décembre 2026"]
                              : ["today + 30 days", "12/12/2026 + 2 weeks", "01/31/2027 + 1 month", "12/31/2026 - today", "12/31/2026 - today in weeks", "December 12, 2026"]),
            (tr("hBases"), ["255 \(conv) hex", "0xFF + 1", "10 \(conv) bin", ru ? "5k + 2.5 млн" : (uk ? "5k + 2.5 мільйон" : (es ? "5 mil + 2.5 millones" : (fr ? "5k + 2.5 millions" : "5k + 2.5 million"))), "1234567 \(conv) sci"]),
            (tr("hVars"), ru ? ["цена = 1250", "кол = 3", "цена * кол", "пред + 100"]
                        : uk ? ["ціна = 1250", "кількість = 3", "ціна * кількість", "попер + 100"]
                        : es ? ["precio = 1250", "cantidad = 3", "precio * cantidad", "anterior + 100"]
                        : fr ? ["prix = 1250", "quantité = 3", "prix * quantité", "préc + 100"]
                             : ["price = 1250", "qty = 3", "price * qty", "prev + 100"]),
            (tr("hTotals"), ru ? ["Аренда: 2000", "Свет: 150", "Интернет: 30", "итого"]
                          : uk ? ["Оренда: 2000", "Світло: 150", "Інтернет: 30", "разом"]
                          : es ? ["Alquiler: 2000", "Luz: 150", "Internet: 30", "total"]
                          : fr ? ["Loyer: 2000", "Électricité: 150", "Internet: 30", "total"]
                               : ["Rent: 2000", "Power: 150", "Internet: 30", "total"]),
        ]
    }

    /// Demo lesson: caption and the lines typed for it, step by step.
    /// `touch`: iPhone/iPad — adds the keypad and hint bar steps, and the last tip speaks of taps.
    public static func demoSteps(touch: Bool = true) -> [(caption: String, lines: [String])] {
        let ru = L10n.lang == .ru, uk = L10n.lang == .uk, es = L10n.lang == .es, fr = L10n.lang == .fr
        let c = ru ? "в" : (uk ? "у" : (es || fr ? "en" : "in"))
        let mm = ru || uk ? "мм" : "mm", cm = ru || uk ? "см" : "cm"
        // Built step by step: older Swift compilers (GitHub Actions) cannot type-check it as one expression.
        let units: [String]
        switch L10n.lang {
        case .ru: units = ["2 барреля в литрах", "12 дюймов в мм", "100 usd в uah"]
        case .uk: units = ["2 барелі у літрах", "12 дюймів у мм", "100 usd у uah"]
        case .es: units = ["2 barriles en litros", "12 pulgadas en mm", "100 usd en eur"]
        case .fr: units = ["2 barils en litres", "12 pouces en mm", "100 usd en eur"]
        case .en: units = ["2 barrels in liters", "12 inches in mm", "100 usd in eur"]
        }
        var steps: [(caption: String, lines: [String])] = []
        steps.append((tr("demo1"), ["45 + 18", "1250 * 3", "1500 - 20%"]))
        if touch { steps.append((tr("demoKeys"), [])) }
        steps.append((tr("demoPct"), Array(percentExamples.prefix(3))))
        steps.append((tr("demo2"), units))
        steps.append((tr("demo3"), ["5′ 10½″ \(c) \(cm)", "48″ - 2 * 3¾″ \(c) ″ ⅛", "1780 \(mm) \(c) ft in ⅛"]))
        if touch { steps.append((tr("demo4"), [])) }
        steps.append((tr(touch ? "demo7" : "demo7d"), []))
        return steps
    }

    /// First-run sheet. `hotkey` nil → touch version (iPhone/iPad).
    public static func welcomeLines(hotkey: String?) -> [String] {
        switch L10n.lang {
        case .ru: return [
            "# Добро пожаловать в ExoCalc! Пишите выражение — ответ появится справа.",
            hotkey.map { "# F1 — справка · Esc — спрятать · \($0) — вызвать из любого приложения" } ?? "# Нажмите на зелёный результат — скопировать, удерживайте — «выражение = результат»",
            "14*5", "500*4", "(2+2)*4", "2^10", "1/3", "",
            "# Проценты", "20% от 1500", "1500 - 20%", "",
            "# Валюты (курсы обновляются сами)", "600 usd в uah", "100 eur в uah", "0.01 btc в usd", "",
            "# Единицы измерения", "18 цельсия в фаренгейтах", "100 км в милях", "1 галлон в литрах", "70 кг в фунтах", "",
            "# Время и даты", "18:15 - 9:40", "23:30 + 2 h", "15:00 Киев в LA", "сегодня + 30 дней", "31.12.2026 - сегодня", "",
            "# Числа в любом формате", "300 000,00 * 2", "300,000.00 * 2", "",
            "# Переменные и итоги", "цена = 1250", "цена * 3", "",
            "Аренда: 2000", "Свет: 150", "итого",
        ]
        case .uk: return [
            "# Ласкаво просимо до ExoCalc! Пишіть вираз — відповідь з’явиться праворуч.",
            hotkey.map { "# F1 — довідка · Esc — сховати · \($0) — викликати з будь-якої програми" } ?? "# Натисніть на зелений результат — скопіювати, утримуйте — «вираз = результат»",
            "14*5", "500*4", "(2+2)*4", "2^10", "1/3", "",
            "# Відсотки", "20% від 1500", "1500 - 20%", "",
            "# Валюти (курси оновлюються самі)", "600 usd у uah", "100 eur у uah", "0.01 btc у usd", "",
            "# Одиниці виміру", "18 цельсія у фаренгейтах", "100 км у милях", "1 галон у літрах", "70 кг у фунтах", "",
            "# Час і дати", "18:15 - 9:40", "23:30 + 2 h", "15:00 Київ у LA", "сьогодні + 30 днів", "31.12.2026 - сьогодні", "",
            "# Числа в будь-якому форматі", "300 000,00 * 2", "300,000.00 * 2", "",
            "# Змінні та підсумки", "ціна = 1250", "ціна * 3", "",
            "Оренда: 2000", "Світло: 150", "разом",
        ]
        case .en: return [
            "# Welcome to ExoCalc! Type an expression — the answer appears on the right.",
            hotkey.map { "# F1 — help · Esc — hide · \($0) — open from any app" } ?? "# Tap a green result to copy it, hold to copy “expression = result”",
            "14*5", "500*4", "(2+2)*4", "2^10", "1/3", "",
            "# Percentages", "20% of 1500", "1500 - 20%", "",
            "# Currencies (rates update automatically)", "600 usd in uah", "100 eur in usd", "0.01 btc in usd", "",
            "# Units", "18 celsius in fahrenheit", "100 km in miles", "1 gallon in liters", "70 kg in lb", "",
            "# Time and dates", "18:15 - 9:40", "23:30 + 2 h", "15:00 Kyiv in LA", "today + 30 days", "12/31/2026 - today", "",
            "# Numbers in any format", "300 000,00 * 2", "300,000.00 * 2", "",
            "# Variables and totals", "price = 1250", "price * 3", "",
            "Rent: 2000", "Power: 150", "total",
        ]
        case .es: return [
            "# ¡Bienvenido a ExoCalc! Escribe una expresión — la respuesta aparece a la derecha.",
            hotkey.map { "# F1 — ayuda · Esc — ocultar · \($0) — abrir desde cualquier app" } ?? "# Toca un resultado verde para copiarlo, mantén pulsado para copiar «expresión = resultado»",
            "14*5", "500*4", "(2+2)*4", "2^10", "1/3", "",
            "# Porcentajes", "20% de 1500", "1500 - 20%", "",
            "# Divisas (los tipos se actualizan solos)", "600 usd en eur", "100 eur en usd", "0.01 btc en usd", "",
            "# Unidades", "18 centígrados en fahrenheit", "100 km en millas", "1 galón en litros", "70 kg en libras", "",
            "# Hora y fechas", "18:15 - 9:40", "23:30 + 2 h", "15:00 Madrid en LA", "hoy + 30 días", "31.12.2026 - hoy", "",
            "# Números en cualquier formato", "300 000,00 * 2", "300,000.00 * 2", "",
            "# Variables y totales", "precio = 1250", "precio * 3", "",
            "Alquiler: 2000", "Luz: 150", "total",
        ]
        case .fr: return [
            "# Bienvenue dans ExoCalc ! Tapez une expression — la réponse apparaît à droite.",
            hotkey.map { "# F1 — aide · Échap — masquer · \($0) — ouvrir depuis n’importe quelle app" } ?? "# Touchez un résultat vert pour le copier, maintenez pour copier « expression = résultat »",
            "14*5", "500*4", "(2+2)*4", "2^10", "1/3", "",
            "# Pourcentages", "20% de 1500", "1500 - 20%", "",
            "# Devises (taux mis à jour automatiquement)", "600 usd en eur", "100 eur en usd", "0.01 btc en usd", "",
            "# Unités", "18 celsius en fahrenheit", "100 km en miles", "1 gallon en litres", "70 kg en livres", "",
            "# Heures et dates", "18:15 - 9:40", "23:30 + 2 h", "15:00 Paris en LA", "aujourd’hui + 30 jours", "31.12.2026 - aujourd’hui", "",
            "# Nombres dans tous les formats", "300 000,00 * 2", "300,000.00 * 2", "",
            "# Variables et totaux", "prix = 1250", "prix * 3", "",
            "Loyer: 2000", "Électricité: 150", "total",
        ]
        }
    }

    /// Example sheet; each line shows its answer after "=", like a worked example.
    public static func welcomeText(engine: Engine, hotkey: String?) -> String {
        let lines = welcomeLines(hotkey: hotkey)
        let res = engine.evaluate(lines: lines)
        return zip(lines, res).map { line, r in
            let t = line.trimmingCharacters(in: .whitespaces)
            if t.isEmpty || t.hasPrefix("#") || t.contains("=") || t.allSatisfy({ $0.isLetter }) { return line }
            // Lines that depend on today/now are not frozen with "= answer" (it would go stale).
            if t.range(of: "(today|now|сегодня|сейчас|сьогодні|зараз|завтра|tomorrow|вчера|вчора|yesterday|\\bдо\\b|until|kyiv|київ|киев|\\bla\\b|hoy|ahora|mañana|ayer|hasta|aujourd|maintenant|demain|hier)",
                       options: [.regularExpression, .caseInsensitive]) != nil { return line }
            guard let d = r.display else { return line }
            return "\(line) = \(d)"
        }.joined(separator: "\n")
    }

    /// Example lines of earlier versions, so an untouched example block from then is still recognised.
    static let legacyLines: Set<String> = [
        "600 долларов в гривнах", "100 евро в грн", "600 доларів у гривнях", "100 євро у грн",
        "600 dólares en euros", "100 euros en dólares", "600 dollars en euros", "100 euros en dollars",
    ]

    /// The language changed: an example block on the sheet that nobody edited, in another
    /// language, becomes `newBlock` (the examples as the app writes them now).
    /// Everything else on the sheet stays. nil when there is nothing to change.
    public static func retranslated(_ text: String, newBlock: String) -> String? {
        let cur = L10n.lang
        var sheets: [[String]] = []
        for l in Lang.allCases { L10n.lang = l; sheets.append(welcomeLines(hotkey: nil)) }
        L10n.lang = cur
        return replaceExampleBlock(text, sheets: sheets, legacy: legacyLines, newBlock: newBlock)
    }

    /// A block starts at a sheet's title line, ends at a sheet's last line ("total"), and has
    /// only example lines in between (a frozen " = answer" and the "# F1 …" hotkey line allowed).
    static func replaceExampleBlock(_ text: String, sheets: [[String]], legacy: Set<String>, newBlock: String) -> String? {
        func trim(_ s: String) -> String { s.trimmingCharacters(in: .whitespaces) }
        var known = legacy
        for sh in sheets { known.formUnion(sh) }
        let titles = Set(sheets.compactMap { $0.first }), ends = Set(sheets.compactMap { $0.last })
        func isKnown(_ l: String) -> Bool {
            let t = trim(l)
            if t.isEmpty || known.contains(t) || t.hasPrefix("# F1 ") { return true }
            if let r = t.range(of: " = ", options: .backwards) { return known.contains(trim(String(t[..<r.lowerBound]))) }
            return false
        }
        let newLines = newBlock.components(separatedBy: "\n")
        let newTitle = trim(newLines.first ?? "")
        var lines = text.components(separatedBy: "\n")
        var changed = false
        var i = 0
        while i < lines.count {
            let t = trim(lines[i])
            if titles.contains(t), t != newTitle {
                var j = i + 1
                var end: Int?
                while j < lines.count, isKnown(lines[j]) {
                    if ends.contains(trim(lines[j])) { end = j; break }
                    j += 1
                }
                if let e = end, e - i >= 10 {
                    lines.replaceSubrange(i...e, with: newLines)
                    i += newLines.count
                    changed = true
                    continue
                }
            }
            i += 1
        }
        return changed ? lines.joined(separator: "\n") : nil
    }

    /// The expression part of a sheet line: without "// comment" and a trailing "= answer".
    public static func expression(ofLine line: String) -> String {
        var expr = line
        if let cut = expr.range(of: "//") { expr = String(expr[..<cut.lowerBound]) }
        if let eq = expr.range(of: "=", options: .backwards) {
            let before = String(expr[..<eq.lowerBound]).trimmingCharacters(in: .whitespaces)
            if !before.isEmpty { expr = before }
        }
        return expr.trimmingCharacters(in: .whitespaces)
    }
}
