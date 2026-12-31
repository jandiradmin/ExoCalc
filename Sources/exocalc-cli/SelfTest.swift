import Foundation
import ExoCalcCore

enum SelfTest {
    static func run() -> Bool {
        L10n.lang = .ru
        let rates = RateStore(cacheURL: nil)
        rates.setTestRates(["USD": 1, "EUR": 0.5, "UAH": 40, "BTC": 0.00001, "CAD": 1.25, "AUD": 1.6, "CZK": 20, "SEK": 10, "DKK": 6, "RON": 4, "MDL": 16, "MXN": 17, "PLN": 4, "CHF": 0.8, "JPY": 150, "CNY": 7])
        let e = Engine(rates: rates)

        let cases: [(String, String)] = [
            // coordinates
            ("34°07'02.72\"N", "34.117422°"), ("118°14'23.54\"W", "-118.239872°"), ("34°07'02.72\"N 118°14'23.54\"W", "34.117422, -118.239872"), ("34°07'02.72\"N, 118°14'23.54\"W", "34.117422, -118.239872"),
            ("118°14'23.54\"W 34°07'02.72\"N", "34.117422, -118.239872"), ("34° 7' 2.72\" N", "34.117422°"), ("34°07′02.72″N", "34.117422°"), ("34°07’02.72”N", "34.117422°"),
            ("34°07.0453'N", "34.117422°"), ("N 34°07'02.72\"", "34.117422°"), ("N34.117422° W118.239872°", "34.117422, -118.239872"), ("34.117422° N, 118.239872° W", "34.117422, -118.239872"),
            ("50°27'01\" с. ш.", "50.450278°"), ("50°27'01\" с.ш. 30°31'24\" в.д.", "50.450278, 30.523333"), ("50°27'01\" пн. ш. 30°31'24\" сх. д.", "50.450278, 30.523333"), ("33°51'25\" ю. ш.", "-33.856944°"),
            ("70°40' з. д.", "-70.666667°"), ("33°51'25\" пд. ш.", "-33.856944°"), ("48°51'24\"N 2°21'08\"E", "48.856667, 2.352222"), ("2°21'08\"O", "-2.352222°"),
            ("34.117422° in dms", "34°07'02.72\""), ("34.117422 in dms", "34°07'02.72\""), ("-118.239872° in dms", "-118°14'23.54\""), ("34°07'02.72\"N in dms", "34°07'02.72\"N"),
            ("34°07'02.72\"N in dm", "34°07.0453'N"), ("34°07'02.72\"N в dms", "34°07'02.72\"N"), ("34.117422, -118.239872", "34.117422, -118.239872"), ("34.117422, -118.239872 in dms", "34°07'02.72\"N 118°14'23.54\"W"),
            ("34.117422,-118.239872 in dm", "34°07.0453'N 118°14.3923'W"), ("34°07'02.72\"N 118°14'23.54\"W in dms", "34°07'02.72\"N 118°14'23.54\"W"), ("34°07'02.72\"N in rad", "0.6 rad"), ("34°07'", "34.116667°"),
            ("34°07'02\"", "34.117222°"), ("34°07'02\" + 1°", "35.117222°"), ("18°C", "18 °C"), ("18 °C in °F", "64.4 °F"),
            ("18°F in C", "-7.78 °C"), ("30°", "30°"), ("sin(30°)", "0.5"), ("sin(30°00')", "0.5"),
            ("5' 10\"", "5.83 ft"), ("5' 10\" in cm", "177.8 cm"), ("10 cm in dm", "1 dm"), ("90° in rad", "1.57 rad"),
            ("1,234.567", "1,234.57"), ("3.142", "3.14"), ("30° + 15°", "45°"), ("59.99999999° in dms", "60°00'00\""),
            ("0° in dms", "0°00'00\""), ("-(34°07'02.72\"N)", "-34.117422°"), ("x = 34°07'02.72\"N", "34.117422°"), ("12.345, 67.890", "12.345000, 67.890000"),
            ("-33.8568, 151.2153", "-33.856800, 151.215300"), ("34°07'02.72\"N =", "34.117422°"), ("34°07'02.72\"N = 34.117422", "34.117422°"), ("Home: 34°07'02.72\"N", "34.117422°"),
            ("40°26'46\"N79°58'56\"W", "40.446111, -79.982222"), ("45° W", "-45°"), ("34°07'02.72\"S", "-34.117422°"),
            ("1/8\" in mm", "3.17 mm"), ("5' 10\" in cm", "177.8 cm"), ("3/4 inch in mm", "19.05 mm"), ("5 ft 10 in in cm", "177.8 cm"),
            ("2^10 kg in lb", "2,257.53 lb"), ("2^3 m", "8 m"), ("10^3 g in kg", "1 kg"),
            ("2 3/4\" in mm", "69.85 mm"), ("5′ 10 1/2″ in cm", "179.07 cm"), ("5 ft 10 1/2 in in cm", "179.07 cm"), ("1 1/4 inch + 1/2 inch", "1.75 in"), ("3 1/2 * 2", "7"), ("½", "0.5"), ("2½\" in mm", "63.5 mm"), ("2 ½ in in mm", "63.5 mm"), ("5′ 10½″ in cm", "179.07 cm"), ("¾ + ¼", "1"), ("4 / ½", "8"), ("2^½", "1.41"), ("2³⁄₁₆″ in mm", "55.56 mm"), ("2 3⁄4″ in mm", "69.85 mm"), ("½ kg in g", "500 g"), ("3½x2", "7"), ("3x½", "1.5"), ("½ $", "0.5 USD"), ("10 mm in in ¹⁄₁₆", "⅜″"), ("1220 mm in ″ ⅛", "48″"), ("48″ - 2 * 3¾″ in ″ ⅛", "40½″"), ("70 mm в ″ ⅛", "2¾″"), ("6 ft in ′", "6 ft"), ("1220 mm -> ″", "48.03 in"), ("1220 mm in \"", "48.03 in"), ("70 mm in in ⅛", "2¾″"), ("5 mm in in 1/16", "³⁄₁₆″"), ("1 m²", "1 m²"), ("-2½", "-2.5"), ("10 mm in in 1/16", "⅜″"), ("70 mm in in 1/8", "2¾″"), ("25.4 mm in in 1/16", "1″"), ("1780 mm in ft in 1/16", "5′ 10¹⁄₁₆″"), ("1829 mm in ft in 1/16", "6′ 0″"), ("10 mm в дюймах дробью", "⅜″"),
            ("1780 mm in ft in", "5′ 10.08″"), ("1780 mm in ft+in", "5′ 10.08″"), ("178 cm в футах и дюймах", "5′ 10.08″"), ("80 kg in lb oz", "176 lb 5.92 oz"), ("1829 mm in ft in", "6′ 0.01″"), ("100 min in h min", "1 h 40 min"), ("1780 mm in ft + 1 in", "5.92 ft"), ("1780 mm in ft", "5.84 ft"), ("5 kg in lb oz", "11 lb 0.37 oz"), ("1/2 $", "0.5 USD"),
            ("15% de 800", "120"), ("100 kilómetros en millas", "62.14 mi"), ("5 pieds en cm", "152.4 cm"), ("70 kg en libras", "154.32 lb"), ("3 heures en minutes", "180 min"), ("2 semanas en días", "14 дней"), ("2.5 millones + 5 mil", "2,505,000"), ("1 kilomètre + 300 mètres en m", "1,300 m"),
            ("2 + 3 * 4", "14"), ("(2 + 3) * 4", "20"), ("2^10", "1,024"), ("-2^2", "-4"),
            ("10 mod 3", "1"), ("5!", "120"), ("14/105", "0.13"), ("20/72=0.2777777778", "0.28"),
            ("19,480.00+2150", "21,630"), ("800×12", "9,600"), ("800x12", "9,600"), ("320000/45", "7,111.11"),
            ("1/3", "0.33"), ("0.0004", "0.0004"),
            ("100 + 15%", "115"), ("250 - 20%", "200"), ("15% of 800", "120"), ("20% off 1500", "1,200"),
            ("500 mA in A", "0.5 A"), ("2 A in mA", "2,000 mA"), ("5 ампер в мА", "5,000 mA"), ("250 мкА в мА", "0.25 mA"), ("1.5 kA in amps", "1,500 A"), ("500 мА + 2 А", "2,500 mA"), ("150 л.с. в кВт", "111.85 kW"), ("100 к.с. у кВт", "74.57 kW"), ("100 PS in kW", "73.55 kW"), ("12000 BTU/h in kW", "3.52 kW"), ("2 ГВт в МВт", "2,000 MW"), ("1500 ватт в кВт", "1.5 kW"), ("1000 ккал/ч в Вт", "1,162.22 W"), ("3 TR in kW", "10.55 kW"), ("10 A * 220 V", "2,200 W"), ("2000 W / 120 V", "16.67 A"), ("2000 Вт / 120 В", "16.67 A"), ("10 А * 220 В", "2,200 W"), ("2000 W / 10 A", "200 V"), ("5 W / 220 V", "22.73 mA"), ("1.5 kW / 230 V", "6.52 A"), ("12v * 500 mA", "6 W"), ("110 kV * 1 kA", "110 MW"), ("220 В в кВ", "0.22 kV"), ("1500 mV in V", "1.5 V"), ("230 вольт в мВ", "230,000 mV"), ("10 A * 220 V in kW", "2.2 kW"), ("100 КМ В МИЛЯХ", "62.14 mi"),
            ("1000/1200%", "83.33"), ("1000/1200%-100", "-16.67"), ("1200/1000%-100", "20"), ("1000/20%", "5,000"), ("1200/120%", "1,000"), ("1000/80%", "1,250"), ("$1000/$1200%", "83.33"), ("$1000 / $1200% - 100", "-16.67"), ("1000 usd / 1200 usd %", "83.33"), ("5 kg / 8000 g%", "62.5"), ("$100/20%", "500 USD"),
            ("5% on 200", "210"), ("50%", "50%"),
            ("sqrt(144)", "12"), ("√16", "4"), ("sqrt 81", "9"), ("sin(30°)", "0.5"),
            ("round(3.14159; 1)", "3.1"), ("max(3; 9; 4)", "9"), ("2 pi", "6.28"), ("log(1000)", "3"),
            ("600 usd in uah", "24,000 UAH"), ("$20 + €15", "50 USD"), ("100 eur в грн", "8,000 UAH"),
            ("1000 грн to usd", "25 USD"), ("1 btc in usd", "100,000 USD"), ("usd in uah", "40 UAH"),
            ("18 Celsius in Fahrenheit", "64.4 °F"), ("100 °F in °C", "37.78 °C"), ("1 km + 500 m", "1.5 km"),
            ("5 ft in cm", "152.4 cm"), ("1 mW in W", "0.001 W"), ("1 MW in kW", "1,000 kW"), ("8 b in B", "1 B"), ("100 Mb in MB", "12.5 MB"), ("1000 sq feet in m2", "92.9 m²"), ("1000 кв футов в м2", "92.9 m²"), ("10 cubic feet in l", "283.17 l"), ("2 m * 3 m * 4 m", "24 m³"), ("100 km/h in m/sec", "27.78 m/s"), ("100 km/h in km/minute", "1.67 km/min"), ("1500 m3/h in l/s", "416.67 l/s"), ("1500 м3/ч в м/с при 500 мм", "2.12 m/s"), ("1500 m3/h in m/s at 500 mm", "2.12 m/s"), ("3 m/s in m3/h at 500 mm", "2,120.58 m³/h"), ("1500 m3 / 1 h", "1,500 m³/h"), ("1500 m3/h * 8 h", "12,000 m³"), ("100 gpm in l/min", "378.54 l/min"), ("9 l/100km in mpg", "26.13 mpg"), ("26 mpg in l/100km", "9.05 l/100km"), ("9 л/100км в mpg", "26.13 mpg"), ("9 литров на 100 км в mpg", "26.13 mpg"), ("9 l/100km in km/l", "11.11 km/l"), ("30 mpg in mpg uk", "36.03 mpg uk"), ("0.09 l/km in l/100km", "9 l/100km"), ("10 l/2", "5 l"), ("1 GB in MB", "1,000 MB"), ("90 min in h", "1.5 h"),
            ("100 km/h in m/s", "27.78 m/s"), ("3 m * 4 m", "12 m²"), ("120 km / 1.5 h", "80 km/h"),
            ("10 соток в м2", "1,000 m²"), ("5 in in cm", "12.7 cm"), ("12 in", "12 in"),
            ("70 kg in lb", "154.32 lb"), ("1 gal in l", "3.79 l"),
            ("255 in hex", "0xFF"), ("0xFF + 1", "256"), ("10 in bin", "0b1010"),
            ("5k", "5,000"), ("2.5 млн", "2,500,000"),
            ("Аренда: 2000", "2,000"), ("1/3 // треть", "0.33"),
            ("300,000.00*2", "600,000"), ("300 000,00", "300,000"), ("30000,00*8", "240,000"),
            ("1,500", "1,500"), ("1.5 + 1,5", "3"), ("round(3.14159,1)", "3.1"), ("1 000 000 / 4", "250,000"),
            ("18 цельсия в фаренгейтах", "64.4 °F"), ("18 градусов цельсия в фаренгейтах", "64.4 °F"),
            ("18 цельсія у фаренгейтах", "64.4 °F"), ("100 долларов в гривнах", "4,000 UAH"),
            ("600 доларів у гривнях", "24,000 UAH"), ("100 км в милях", "62.14 mi"), ("70 кг в фунтах", "154.32 lb"),
            ("1.5 часа в минутах", "90 min"), ("1.5 години у хвилинах", "90 min"), ("120 км / 1.5 години", "80 km/h"),
            ("15% від 800", "120"), ("685,00-,99", "684.01"), ("333-0123", "332.88"), ("007*100", "7"), ("01.5+1", "2.5"), ("08:30 + 30 min", "09:00"), ("88+1=89+1=90+55+8=153", "153"), ("88/8=11*2=22+4", "26"), ("10=+5=*2", "30"), ("5==", "5"), ("1 usd in uah = 99 UAH", "40 UAH"), ("2=^10", "1,024"), ("88+1=890+1=891", "90"), ("1/3=0.33*3", "1"), ("1/3=0.3*3", "1"), ("14*5 = 70", "70"), ("685.00 - .99", "684.01"), (",5 * 4", "2"), ("max(1; ,5)", "1"), ("100 євро у грн", "8,000 UAH"),
            ("7000 RMB in $", "1,000 USD"), ("7000RMB in $", "1,000 USD"), ("RMB7000 in usd", "1,000 USD"), ("CNY 7,000.00 in usd", "1,000 USD"), ("CNY7,000.00 in usd", "1,000 USD"), ("7000元 in usd", "1,000 USD"), ("7，000元 in usd", "1,000 USD"), ("0.7万元 in usd", "1,000 USD"), ("0.7 万 人民币 in usd", "1,000 USD"), ("人民币7000 in usd", "1,000 USD"), ("CN¥7000 in usd", "1,000 USD"), ("7000 RMB¥ in usd", "1,000 USD"), ("7000 kuai in usd", "1,000 USD"), ("7000 жэньминьби в usd", "1,000 USD"), ("100 usd in 元", "700 CNY"), ("2亿", "200,000,000"), ("￥7000 in usd", "1,000 USD"), ("7000¥ in $", "1,000 USD"), ("100 $ в ¥", "700 CNY"), ("JP¥150 in usd", "1 USD"), ("150円 in usd", "1 USD"), ("C$125 in usd", "100 USD"), ("US$100 in uah", "4,000 UAH"), ("CAD1 = 5", "5"),
            ("100 канадских долларов в usd", "80 USD"), ("160 австралийских долларов в usd", "100 USD"), ("10 американских долларов в uah", "400 UAH"), ("100 usd в канадских долларах", "125 CAD"), ("1000 чешских крон в евро", "25 EUR"), ("200 Kč in usd", "10 USD"), ("100 шведских крон в usd", "10 USD"), ("60 датских крон в usd", "10 USD"), ("40 румынских леев в usd", "10 USD"), ("160 молдавских леев в usd", "10 USD"), ("170 мексиканских песо в usd", "10 USD"), ("170 mexican pesos in usd", "10 USD"), ("40 злотых в usd", "10 USD"), ("8 швейцарских франков в usd", "10 USD"), ("1500 японских иен в usd", "10 USD"), ("70 китайських юанів у доларах", "10 USD"), ("100 канадських доларів у гривнях", "3,200 UAH"),
        ]

        var ok = true
        for (expr, want) in cases {
            let r = e.evaluate(expr)
            let got = r.display ?? "ERR: \(r.error ?? "?")"
            if got != want {
                ok = false
                print("✗ \(expr)\n    ожидалось: \(want)\n    получено:  \(got)")
            }
        }

        for (expr, warn) in [("88+1=890+1", true), ("88+1=89+1", false), ("1/3=0.33*3", false), ("14*5 = 71", true), ("14/105=0.1333333333", false), ("685,00-0,99=684,01", false), ("¥7000 in usd", true), ("7000 usd in ¥", true), ("¥7000", true), ("CN¥7000 in usd", false), ("JP¥150 in usd", false), ("7000 RMB in $", false)] {
            let r = e.evaluate(expr)
            if (r.warning != nil) != warn { ok = false; print("✗ предупреждение для «\(expr)»: ожидалось \(warn), получено \(r.warning ?? "нет")") }
        }

        // Leading zero → decimal separator when a number is finished while typing.
        for (before, want) in [("333-0123", 5), ("007", 1), ("05", 1), ("x (0123", 4), ("0", nil), ("10", nil), ("0.5", nil), ("01.02", nil), ("1,0123", nil), ("2026-01", nil), ("12/01", nil), ("08:05", nil), ("1e05", nil), ("x0123", nil)] as [(String, Int?)] {
            let got = Typing.leadingZeroFix(before)
            if got != want { ok = false; print("✗ ведущий ноль «\(before)»: ожидалось \(want.map(String.init) ?? "nil"), получено \(got.map(String.init) ?? "nil")") }
        }

        let sheet = ["a = 10", "b = 5", "a * b", "", "x: 100", "y: 50", "sum", "prev * 2", "# заголовок", "avg"]
        let want: [String?] = ["10", "5", "50", nil, "100", "50", "150", "300", nil, "0"]
        let res = e.evaluate(lines: sheet)
        for (idx, line) in sheet.enumerated() where res[idx].display != want[idx] {
            ok = false
            print("✗ лист, строка «\(line)»: ожидалось \(want[idx] ?? "—"), получено \(res[idx].display ?? res[idx].error ?? "—")")
        }

        // Dates and times with a fixed "now": 4 Nov 2026 21:30 in Los Angeles
        let dt = Engine(rates: rates)
        dt.now = { Date(timeIntervalSince1970: 1793856600) }
        dt.timeZone = TimeZone(identifier: "America/Los_Angeles")
        let dtCases: [(String, String)] = [
            ("12 diciembre 2026", "12.12.2026, суббота"), ("12 décembre 2026", "12.12.2026, суббота"), ("hoy", "04.11.2026, среда"), ("aujourd’hui + 1 jour", "05.11.2026, четверг"), ("mañana", "05.11.2026, четверг"),
            ("12:01 + 1 h", "13:01"),
            ("12:01:30 + 45 sec", "12:02:15"),
            ("23:30 + 2 h", "01:30 (+1 дн)"),
            ("18:15 - 9:40", "8:35"),
            ("9:40 - 18:15", "-8:35"),
            ("1:30 * 3", "4:30"),
            ("8 h 35 min in min", "515 min"),
            ("1:30 in min", "90 min"),
            ("15:00 Kyiv in LA", "05:00 LA"),
            ("12:00 UTC in Tokyo", "21:00 Tokyo"),
            ("now", "21:30"),
            ("now in Kyiv", "07:30 Kyiv (+1 дн)"),
            ("3pm + 30 min", "15:30"),
            ("11:30 pm + 1 h", "00:30 (+1 дн)"),
            ("12.12.2026 + 10 days", "22.12.2026, вторник"),
            ("2026-12-12", "12.12.2026, суббота"),
            ("12/31/2026", "31.12.2026, четверг"),
            ("12 декабря 2026", "12.12.2026, суббота"),
            ("December 12, 2026", "12.12.2026, суббота"),
            ("сегодня", "04.11.2026, среда"),
            ("завтра + 30 дней", "05.12.2026, суббота"),
            ("31.12.2026 - сегодня", "57 дней"),
            ("31.12.2026 - today in weeks", "8.14 недели"),
            ("до 31.12", "57 дней"),
            ("31.01.2027 + 1 month", "28.02.2027, воскресенье"),
            ("14:00 Kyiv in Нью Йорк", "07:00 New York"),
            ("сьогодні + 2 тижні", "18.11.2026, среда"),
            ("1 day 2 h in h", "26 h"),
            ("23:30 + 2 h = 01:30 (+1 дн)", "01:30 (+1 дн)"),
            ("12:01 + 1", "ERR"),
            ("12.12.2026 + 1", "ERR"),
            ("12.13.2026", "ERR"),
            ("1.234.567", "1,234,567"), ("10:00:00+12:00:00", "22:00:00"), ("18:45-9:30", "9:15"), ("0:45+0:30+1:15", "2:30"), ("9:30-18:45", "-9:15"), ("36:30 + 1:30", "38:00"), ("8:30 * $25", "212.5 USD"), ("1 h 30 m in min", "90 min"), ("9:15 in h", "9.25 h"), ("9:15 + 30 min", "09:45"), ("10:00 + 18:00", "28:00"), ("7:30 / 2", "3:45"), ("9:15 + 1", "ERR")
        ]
        for (expr, want) in dtCases {
            let r = dt.evaluate(expr)
            let got = r.display ?? "ERR"
            if got != want { ok = false; print("✗ [дата] \(expr)\n    ожидалось: \(want)\n    получено:  \(r.display ?? "ERR: " + (r.error ?? "?"))") }
        }

        // random: fixed random source → predictable results
        var randomCount = 0
        let re = Engine(rates: rates)
        for (r, expr, want) in [(0.0, "random(6)", "1"), (0.999, "random(6)", "6"), (0.5, "random(5; 20)", "13"),
                                (0.5, "random(20; 5)", "13"), (0.25, "random", "0.25"), (0.5, "random(0.5; 1.5)", "1"),
                                (0.999, "random 1 to 100", "100"), (0.0, "random от 1 до 100", "1"), (0.5, "random від 1 до 10", "6"),
                                (0.5, "случайное(10)", "6"), (0.5, "2 random(3)", "4"), (0.5, "random(2.5)", "1.25"),
                                (0.5, "random(1;100) in hex", "0x33"), (0.5, "random(10 usd)", "ERR"), (0.5, "random(1;2;3)", "ERR")] {
            re.randomSource = { r }
            let got = re.evaluate(expr).display ?? "ERR"
            randomCount += 1
            if got != want { ok = false; print("✗ [random] \(expr)\n    ожидалось: \(want)\n    получено:  \(got)") }
        }

        // Currency hints are codes, not names.
        for (typed, want) in [("дол", "USD CAD AUD NZD HKD SGD"), ("доллар", "USD CAD AUD NZD HKD SGD"), ("кро", "CZK SEK DKK NOK"), ("лей", "RON MDL"), ("песо", "MXN"), ("канад", "CAD"), ("dollar", "USD CAD AUD NZD HKD SGD")] {
            let got = e.completions(for: typed).joined(separator: " ")
            randomCount += 1
            if got != want { ok = false; print("✗ [подсказки] \(typed)\n    ожидалось: \(want)\n    получено:  \(got)") }
        }

        // Pins: a line keeps its rates, time and random numbers until its text changes.
        do {
            let pr = RateStore(cacheURL: nil)
            pr.setTestRates(["USD": 1, "UAH": 40])
            let pe = Engine(rates: pr)
            pe.timeZone = TimeZone(identifier: "UTC")
            pe.now = { Date(timeIntervalSince1970: 1793856600) }
            var rnd = 0.1
            pe.randomSource = { rnd }
            let pinsURL = FileManager.default.temporaryDirectory.appendingPathComponent("exocalc-selftest-pins.json")
            try? FileManager.default.removeItem(at: pinsURL)
            var pins = PinStore(url: pinsURL)
            var sheet = ["1 usd in uah", "random(100)", "сегодня", "a = 2", "a * 1 usd in uah", "random(100)"]
            func check(_ step: String, _ want: [String]) {
                let got = pe.evaluate(lines: sheet, pins: pins).map { $0.display ?? ($0.error == nil ? "" : "ERR") }
                randomCount += 1
                if got != want { ok = false; print("✗ [закрепление] \(step)\n    ожидалось: \(want)\n    получено:  \(got)") }
            }
            check("первый расчёт", ["40 UAH", "11", "05.11.2026, четверг", "2", "80 UAH", "11"])
            pins.save()
            pins = PinStore(url: pinsURL)   // saved and loaded back
            try? FileManager.default.removeItem(at: pinsURL)
            pr.setTestRates(["USD": 1, "UAH": 50])
            pe.now = { Date(timeIntervalSince1970: 1793856600 + 86400) }
            rnd = 0.5
            check("на следующий день", ["40 UAH", "11", "05.11.2026, четверг", "2", "80 UAH", "11"])
            sheet[0] = "10 usd in uah"
            sheet[3] = "a = 3"
            check("строка изменена", ["500 UAH", "11", "05.11.2026, четверг", "3", "120 UAH", "11"])
            sheet.insert("", at: 0)
            sheet[6] = "random(10)"
            check("вставка строки и новый random", ["", "500 UAH", "11", "05.11.2026, четверг", "3", "120 UAH", "6"])
            if pins.count != 5 { ok = false; print("✗ [закрепление] лишние записи: \(pins.count)") }
            pins.clearRates()
            check("после смены источника курсов", ["", "500 UAH", "11", "05.11.2026, четверг", "3", "150 UAH", "6"])
        }

        var comma = CalcSettings()
        comma.decimalSeparator = ","
        comma.groupingSeparator = " "
        e.settings = comma
        for (expr, w) in [("1 234,5 + 0,5", "1 235"), ("2,5 * 2", "5"), ("10/3", "3,33"), ("max(1; 2)", "2"), ("1.500", "1 500"), ("300,000.00*2", "600 000")] {
            let got = e.evaluate(expr).display ?? "ERR: \(e.evaluate(expr).error ?? "?")"
            if got != w { ok = false; print("✗ [запятая] \(expr)\n    ожидалось: \(w)\n    получено:  \(got)") }
        }

        // "год": hours in Ukrainian, a year in Russian. Day/week/month/year words in each language.
        e.settings = CalcSettings()
        for (lang, expr, w) in [(Lang.uk, "2 год у хв", "120 min"), (.uk, "15% від 2 год", "0.3 h"), (.ru, "1 год в day", "365.24 дня"), (.fr, "15% від 2 год", "0.3 h"), (.en, "2 год у хв", "120 min"), (.en, "2 semanas en días", "14 days"), (.en, "1 day", "1 day"), (.uk, "1 тиждень в днях", "7 днів"), (.uk, "21 днів у тижнях", "3 тижні"), (.uk, "1.5 тижня у днях", "10.5 дня"), (.uk, "21 день у днях", "21 день"), (.uk, "3 роки у місяцях", "36 місяців"), (.ru, "2 недели в днях", "14 дней"), (.ru, "11 дней", "11 дней"), (.ru, "22 дня", "22 дня"), (.fr, "1.5 jour", "1.5 jour"), (.fr, "3 jours", "3 jours"), (.es, "1 año en meses", "12 meses"), (.uk, "100 h in day h", "4 дні 4 h")] {
            L10n.lang = lang
            let got = e.evaluate(expr).display ?? "ERR: \(e.evaluate(expr).error ?? "?")"
            if got != w { ok = false; print("✗ [год] \(expr)\n    ожидалось: \(w)\n    получено:  \(got)") }
        }
        L10n.lang = .ru

        // An untouched example block follows the language; an edited one and the user's lines stay.
        do {
            L10n.lang = .uk
            let uk = Examples.welcomeLines(hotkey: nil)
            var legacy = uk
            if let k = legacy.firstIndex(of: "600 usd у uah") { legacy[k] = "600 доларів у гривнях" }
            L10n.lang = .fr
            let fr = Examples.welcomeLines(hotkey: nil).joined(separator: "\n")
            let mine = "rent = 500\nrent * 2"
            var edited = uk
            edited[3] = "14*6"
            let checks: [(String, String?)] = [
                (uk.joined(separator: "\n") + "\n\n" + mine, fr + "\n\n" + mine),
                (mine + "\n" + legacy.joined(separator: "\n"), mine + "\n" + fr),
                (uk.map { $0 == "14*5" ? "14*5 = 70" : $0 }.joined(separator: "\n"), fr),
                (edited.joined(separator: "\n"), nil),
                (fr, nil),
            ]
            for (n, (sheet, want)) in checks.enumerated() where Examples.retranslated(sheet, newBlock: fr) != want {
                ok = false; print("✗ [примеры] случай \(n + 1)")
            }
            L10n.lang = .ru
        }


        // Barrels in every language, and every line of the demo lesson gives an answer.
        let barrels: [(Lang, String, String)] = [(.ru, "2 барреля в литрах", "317.97 l"), (.uk, "2 барелі у літрах", "317.97 l"), (.en, "2 barrels in liters", "317.97 l"), (.es, "2 barriles en litros", "317.97 l"), (.fr, "2 barils en litres", "317.97 l")]
        for (lang, expr, w) in barrels {
            L10n.lang = lang
            let got = e.evaluate(expr).display ?? "ERR: \(e.evaluate(expr).error ?? "?")"
            if got != w { ok = false; print("✗ [баррели] \(expr)\n    ожидалось: \(w)\n    получено:  \(got)") }
        }
        // Hints while typing a unit: one name per unit, in the form that fits the number.
        let hints: [(Lang, String, String, String)] = [(.ru, "1 ", "дю", "дюйм"), (.ru, "5 ", "ам", "ампер"), (.ru, "2 ", "ам", "ампера"), (.en, "5 ", "am", "amps"), (.ru, "5 ", "ва", "ватт"), (.ru, "5 ", "воль", "вольт"), (.en, "5 ", "vol", "volts"), (.uk, "5 ", "ам", "амперів"), (.ru, "2 ", "дю", "дюйма"), (.ru, "5 ", "дю", "дюймов"), (.ru, "2,5 ", "дю", "дюйма"), (.ru, "21 ", "мил", "миля"), (.ru, "3 ", "мил", "мили"), (.ru, "7 ", "мил", "миль"), (.ru, "5 ", "то", "тонн"), (.ru, "2 ", "ба", "барреля"), (.ru, "2 барреля в ", "ли", "литрах"), (.uk, "1 ", "ба", "барель"), (.uk, "2 ", "ба", "барелі"), (.uk, "5 ", "ба", "барелів"), (.en, "1 ", "in", "inch"), (.en, "5 ", "in", "inches"), (.en, "5 ", "mil", "miles"), (.es, "5 ", "ba", "barriles"), (.fr, "5 ", "ba", "barils")]
        for (lang, head, word, w) in hints {
            L10n.lang = lang
            let got = e.hintWords(for: word, after: head).first ?? "—"
            if got != w { ok = false; print("✗ [подсказки] \(lang) \(head)\(word)\n    ожидалось: \(w)\n    получено:  \(got)") }
        }
        // The user's own A is not amperes.
        let ownA: [([String], String)] = [
            // coordinates: impossible ones, a variable, the previous line
            (["34°60'N"], "—"),
            (["95°00'N"], "—"),
            (["190°00'E"], "—"),
            (["34°07'02.72\"N 118°14'23.54\"W * 2"], "—"),
            (["34.117422, -118.239872 + 1"], "—"),
            (["5 kg in dms"], "—"),
            (["x = 34°07'02.72\"N", "x in dms"], "34°07'02.72\"N"),
            (["34.117422, -118.239872", "prev in dm"], "34°07.0453'N 118°14.3923'W"),
            (["34°07'02.72\"N", "118°14'23.54\"W"], "-118.239872°"),
            (["A = 5", "3 A"], "15"), (["А = 7", "А + 1"], "8"), (["B = 5", "3 A"], "3 A"), (["V = 5", "3 V"], "15"), (["v = 5", "v * 2"], "10")]
        for (lines, w) in ownA {
            let got = e.evaluate(lines: lines).last?.display ?? "—"
            if got != w { ok = false; print("✗ \(lines.joined(separator: "; "))\n    ожидалось: \(w)\n    получено:  \(got)") }
        }
        for lang in Lang.allCases {
            L10n.lang = lang
            let lines = Examples.demoSteps(touch: true).flatMap(\.lines)
            for (l, r) in zip(lines, e.evaluate(lines: lines)) where r.display == nil {
                ok = false; print("✗ [урок] \(lang) \(l): \(r.error ?? "?")")
            }
        }
        L10n.lang = .ru

        // Sum of the column in the status line and "copy as one expression".
        let totals: [([String], String?, String?, String?)] = [
            (["9898", "56553", "353355", "MXN in USD"], "419,806.06", "419806.06", "(9898 + 56553 + 353355 + (MXN in USD))"),
            (["100*3", "20/4", "5 - 2"], "308", "308", "(100*3 + 20/4 + (5 - 2))"),
            (["Rent: 2000", "Power: 150", "total", "total in usd", "// note", ""], "2,150", "2150", "(2000 + 150)"),
            (["price = 1250", "price * 3", "prev + 1", "14*5 = 70"], "8,821", "8821", "(1250 + 3750 + 3751 + 14*5)"),
            (["5 usd", "7 usd"], "12", "12", "(5 usd + 7 usd)"),
            (["5 km", "300 m"], "ошибка, разные единицы: km и m", nil, "(5 km + 300 m)"),
            (["10", "15%"], "ошибка, не число: 15%", nil, nil),
            (["10", "12.12.2026"], "ошибка, не число: 12.12.2026, суббота", nil, nil),
            (["10", "5 +"], "ошибка, не число: 5 +", nil, nil),
            (["buy milk", "10", "20"], "30", "30", "(10 + 20)"),
            (["2¾", "5 in in mm"], "129.75", "129.75", "(2¾ + (5 in in mm))"),
            (["# x", ""], nil, nil, nil),
        ]
        for (lines, text, number, expr) in totals {
            let res = e.evaluate(lines: lines)
            let t = e.total(lines: lines, results: res), x = e.expression(lines: lines, results: res, rows: 0..<lines.count)
            if t?.text != text || t?.number != number || x != expr || (expr != nil && e.evaluate(expr!).display == nil) {
                ok = false; print("✗ [Σ] \(lines)\n    ожидалось: \(text ?? "nil") · \(number ?? "nil") · \(expr ?? "nil")\n    получено:  \(t?.text ?? "nil") · \(t?.number ?? "nil") · \(x ?? "nil")")
            }
        }

        // "Share": the last line with a result.
        let shares: [([String], String?, String?)] = [
            (["10 + 5", "1250 * 3", "", "# note", "buy milk"], "1250 * 3 = 3,750", "3,750"),
            (["price = 1250", "price * 3 = 1 // rent", "5 +"], "price * 3 = 3,750", "3,750"),
            (["100 km", "5 in in mm"], "5 in in mm = 127 mm", "127 mm"),
            (["# x", ""], nil, nil),
        ]
        for (lines, full, result) in shares {
            let a = e.lastAnswer(lines: lines, results: e.evaluate(lines: lines))
            if a?.full != full || a?.result != result { ok = false; print("✗ [share] \(lines): \(a?.full ?? "nil") · \(a?.result ?? "nil")") }
        }

        let total: Int = cases.count + sheet.count + 9 + dtCases.count + randomCount + totals.count + barrels.count + 1
        let total2: Int = total + hints.count + shares.count
        print(ok ? "✓ Все тесты пройдены (\(total2))" : "Есть ошибки — пришлите этот вывод.")
        return ok
    }
}
