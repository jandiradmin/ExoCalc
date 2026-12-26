import Foundation

public enum UnitDim: String {
    case length, area, volume, mass, time, temperature, data, speed, angle, energy, power, current, voltage, pressure, frequency, fuel, flow, currency
}

/// A unit. Conversion to the base unit of its dimension: base = value * factor + offset.
public struct CalcUnit: Equatable {
    public let id: String
    public let dim: UnitDim
    public let factor: Double
    public let offset: Double
    public let isCrypto: Bool

    public init(_ id: String, _ dim: UnitDim, _ factor: Double, offset: Double = 0, isCrypto: Bool = false) {
        self.id = id
        self.dim = dim
        self.factor = factor
        self.offset = offset
        self.isCrypto = isCrypto
    }

    public static func == (a: CalcUnit, b: CalcUnit) -> Bool { a.id == b.id && a.dim == b.dim }
}

private struct Def {
    let id: String
    let dim: UnitDim
    let f: Double
    let off: Double
    let a: [String]
}

private func d(_ id: String, _ dim: UnitDim, _ f: Double, _ a: [String], off: Double = 0) -> Def {
    Def(id: id, dim: dim, f: f, off: off, a: a)
}

private let unitDefs: [Def] = [
    // Length — base metre
    d("mm", .length, 0.001, ["millimeter", "millimeters", "millimetre", "millimetres", "мм", "миллиметр", "миллиметров", "миллиметра", "міліметр", "міліметрів", "milímetro", "milímetros", "millimètre", "millimètres"]),
    d("cm", .length, 0.01, ["centimeter", "centimeters", "centimetre", "centimetres", "см", "сантиметр", "сантиметров", "сантиметра", "centímetro", "centímetros", "centimètre", "centimètres"]),
    d("dm", .length, 0.1, ["decimeter", "decimeters", "дм"]),
    d("m", .length, 1, ["meter", "meters", "metre", "metres", "м", "метр", "метров", "метра", "метры", "метрів", "metro", "metros", "mètre", "mètres"]),
    d("km", .length, 1000, ["kilometer", "kilometers", "kilometre", "kilometres", "км", "километр", "километров", "километра", "кілометр", "кілометрів", "кілометри", "kilómetro", "kilómetros", "kilometro", "kilometros", "kilomètre", "kilomètres"]),
    d("µm", .length, 1e-6, ["um", "micrometer", "micrometers", "micron", "microns", "мкм"]),
    d("nm", .length, 1e-9, ["nanometer", "nanometers", "нм"]),
    d("in", .length, 0.0254, ["\"", "inch", "inches", "дюйм", "дюймов", "дюйма", "pulgada", "pulgadas", "pouce", "pouces"]),
    d("ft", .length, 0.3048, ["'", "foot", "feet", "фут", "футов", "фута", "pie", "pies", "pied", "pieds"]),
    d("yd", .length, 0.9144, ["yard", "yards", "ярд", "ярдов", "ярда", "yarda", "yardas"]),
    d("mi", .length, 1609.344, ["mile", "miles", "миля", "миль", "мили", "милях", "миля", "milla", "millas"]),
    d("nmi", .length, 1852, ["nautical mile", "nautical miles", "морская миля", "морских миль"]),

    // Area — base m²
    d("mm²", .area, 1e-6, ["mm2", "mm^2", "sq mm", "мм²", "мм2"]),
    d("cm²", .area, 1e-4, ["cm2", "cm^2", "sq cm", "см²", "см2"]),
    d("m²", .area, 1, ["m2", "m^2", "sq m", "sqm", "square meter", "square meters", "square metre", "м²", "м2", "кв м", "квм"]),
    d("km²", .area, 1e6, ["km2", "km^2", "sq km", "square kilometer", "square kilometers", "км²", "км2", "кв км"]),
    d("ha", .area, 1e4, ["hectare", "hectares", "га", "гектар", "гектаров", "гектара", "hectárea", "hectáreas"]),
    d("сотка", .area, 100, ["сотки", "соток", "ar", "are", "ares"]),
    d("ft²", .area, 0.09290304, ["ft2", "ft^2", "sq ft", "sqft", "square foot", "square feet"]),
    d("in²", .area, 0.00064516, ["in2", "in^2", "sq in", "square inch", "square inches"]),
    d("yd²", .area, 0.83612736, ["yd2", "sq yd", "square yard", "square yards"]),
    d("acre", .area, 4046.8564224, ["acres", "ac", "акр", "акров", "акра"]),
    d("mi²", .area, 2589988.110336, ["mi2", "sq mi", "square mile", "square miles"]),

    // Volume — base m³
    d("ml", .volume, 1e-6, ["mL", "milliliter", "milliliters", "millilitre", "мл", "миллилитр", "миллилитров", "mililitro", "mililitros"]),
    d("cl", .volume, 1e-5, ["centiliter", "centiliters"]),
    d("l", .volume, 1e-3, ["L", "liter", "liters", "litre", "litres", "л", "литр", "литров", "литра", "литры", "літр", "літрів", "літри", "litro", "litros"]),
    d("m³", .volume, 1, ["m3", "m^3", "cubic meter", "cubic meters", "cubic metre", "м³", "м3", "куб", "кубов", "куба", "кубометр", "кубометров"]),
    d("cm³", .volume, 1e-6, ["cm3", "cm^3", "cc", "см³", "см3"]),
    d("mm³", .volume, 1e-09, ["mm3", "mm^3"]),
    d("km³", .volume, 1000000000.0, ["km3", "km^3"]),
    d("ft³", .volume, 0.028316846592, ["ft3", "ft^3", "cu ft", "cubic foot", "cubic feet"]),
    d("in³", .volume, 1.6387064e-05, ["in3", "in^3", "cu in", "cubic inch", "cubic inches"]),
    d("yd³", .volume, 0.764554857984, ["yd3", "yd^3", "cu yd", "cubic yard", "cubic yards"]),
    d("gal", .volume, 0.003785411784, ["gallon", "gallons", "галлон", "галлонов", "галлона", "галон", "галонів", "галони", "galón", "galones"]),
    d("qt", .volume, 0.000946352946, ["quart", "quarts"]),
    d("pt", .volume, 0.000473176473, ["pint", "pints"]),
    d("cup", .volume, 0.0002365882365, ["cups", "стакан", "стакана", "стаканов", "taza", "tazas", "tasse", "tasses"]),
    d("fl oz", .volume, 2.95735295625e-5, ["floz", "fluid ounce", "fluid ounces"]),
    d("tbsp", .volume, 1.478676478125e-5, ["tablespoon", "tablespoons"]),
    d("tsp", .volume, 4.92892159375e-6, ["teaspoon", "teaspoons"]),
    d("bbl", .volume, 0.158987294928, ["barrel", "barrels", "баррель", "баррелей", "барреля", "баррелях", "барель", "барелі", "барелів", "барелях", "barril", "barriles", "baril", "barils"]),

    // Mass — base kg
    d("mg", .mass, 1e-6, ["milligram", "milligrams", "мг", "миллиграмм"]),
    d("g", .mass, 1e-3, ["gram", "grams", "gramme", "gr", "г", "гр", "грамм", "граммов", "грамма", "грам", "грамів", "gramo", "gramos", "grammes"]),
    d("kg", .mass, 1, ["kilogram", "kilograms", "kilo", "kilos", "кг", "килограмм", "килограммов", "килограмма", "кило", "кілограм", "кілограмів", "kilogramo", "kilogramos", "kilogramme", "kilogrammes"]),
    d("t", .mass, 1000, ["ton", "tons", "tonne", "tonnes", "т", "тонна", "тонн", "тонны", "тонну", "tonelada", "toneladas"]),
    d("lb", .mass, 0.45359237, ["lbs", "pound", "pounds", "фунт", "фунтов", "фунта", "libra", "libras", "livre", "livres"]),
    d("oz", .mass, 0.028349523125, ["ounce", "ounces", "унция", "унций", "унции", "унція", "унцій", "унції", "унціях", "onza", "onzas"]),
    d("st", .mass, 6.35029318, ["stone", "stones"]),
    d("ct", .mass, 0.0002, ["carat", "carats", "карат", "карата"]),

    // Time — base second
    d("ms", .time, 0.001, ["millisecond", "milliseconds", "мс"]),
    d("s", .time, 1, ["sec", "secs", "second", "seconds", "с", "сек", "секунда", "секунд", "секунды", "секунду", "секунди", "segundo", "segundos", "seconde", "secondes"]),
    d("min", .time, 60, ["mins", "minute", "minutes", "мин", "минута", "минут", "минуты", "минуту", "хв", "хвилина", "хвилин", "хвилини", "minuto", "minutos"]),
    d("h", .time, 3600, ["hr", "hrs", "hour", "hours", "ч", "час", "часа", "часов", "година", "годин", "години", "hora", "horas", "heure", "heures"]),
    d("day", .time, 86400, ["days", "d", "день", "дня", "дней", "дн", "сутки", "суток", "днів", "дні", "доба", "діб", "днях", "día", "días", "dia", "dias", "jour", "jours"]),
    d("week", .time, 604800, ["weeks", "wk", "неделя", "недели", "недель", "нед", "неделю", "тиждень", "тижні", "тижнів", "тижня", "неделях", "тижнях", "semana", "semanas", "semaine", "semaines"]),
    d("month", .time, 2629746, ["months", "мес", "месяц", "месяца", "месяцев", "місяць", "місяці", "місяців", "місяця", "месяцах", "місяцях", "mes", "meses", "mois"]),
    d("year", .time, 31556952, ["years", "yr", "yrs", "год", "года", "лет", "рік", "роки", "років", "року", "годах", "роках", "año", "años", "an", "ans", "année", "années"]),

    // Temperature — base kelvin
    d("°C", .temperature, 1, ["C", "℃", "°С", "celsius", "цельсий", "цельсия", "цельсію", "цельсіях", "градус цельсия", "градусов цельсия", "градус цельсія", "градусів цельсія", "degree celsius", "degrees celsius", "centígrado", "centígrados"], off: 273.15),
    d("°F", .temperature, 5.0 / 9.0, ["F", "℉", "fahrenheit", "фаренгейт", "фаренгейта", "фаренгейтах", "градус фаренгейта", "градусов фаренгейта", "градусів фаренгейта", "degree fahrenheit", "degrees fahrenheit"], off: 459.67 * 5.0 / 9.0),
    d("K", .temperature, 1, ["kelvin", "kelvins", "кельвин", "кельвина", "кельвін", "кельвіна"]),

    // Data — base byte
    d("bit", .data, 0.125, ["b", "bits", "бит", "бита", "битов"]),
    d("B", .data, 1, ["byte", "bytes", "байт", "байта", "байтов", "Б"]),
    d("KB", .data, 1e3, ["kB", "kilobyte", "kilobytes", "КБ", "Кб", "кб"]),
    d("MB", .data, 1e6, ["megabyte", "megabytes", "МБ", "Мб", "мб"]),
    d("GB", .data, 1e9, ["gigabyte", "gigabytes", "ГБ", "Гб", "гб"]),
    d("TB", .data, 1e12, ["terabyte", "terabytes", "ТБ", "Тб", "тб"]),
    d("PB", .data, 1e15, ["petabyte", "petabytes"]),
    d("KiB", .data, 1024, ["kibibyte", "kibibytes"]),
    d("MiB", .data, 1048576, ["mebibyte", "mebibytes"]),
    d("GiB", .data, 1073741824, ["gibibyte", "gibibytes"]),
    d("TiB", .data, 1099511627776, ["tebibyte", "tebibytes"]),
    d("Kb", .data, 125, ["kbit", "kilobit", "kilobits"]),
    d("Mb", .data, 125000, ["Mbit", "megabit", "megabits", "Мбит", "мбит"]),
    d("Gb", .data, 1.25e8, ["Gbit", "gigabit", "gigabits", "Гбит", "гбит"]),

    // Speed — base m/s
    d("m/s", .speed, 1, ["mps", "м/с", "m/sec", "meters per second", "metres per second", "м/сек", "метров в секунду", "метрів на секунду"]),
    d("km/h", .speed, 1.0 / 3.6, ["kmh", "kph", "kmph", "км/ч", "кмч", "km/hr", "km/hour", "kilometers per hour", "км/год", "км/час", "километров в час", "кілометрів на годину", "km/hora", "kilómetros por hora", "kilomètres par heure"]),
    d("km/s", .speed, 1000, ["km/sec", "км/с", "км/сек"]),
    d("km/min", .speed, 16.666666666666668, ["km/minute", "km/mn", "км/мин", "км/хв"]),
    d("m/min", .speed, 0.016666666666666666, ["m/minute", "м/мин", "м/хв"]),
    d("mph", .speed, 0.44704, ["mi/h", "миль/ч"]),
    d("kn", .speed, 0.5144444444444445, ["knot", "knots", "узел", "узлов", "узла"]),
    d("ft/s", .speed, 0.3048, ["fps"]),

    // Angle — base radian
    d("rad", .angle, 1, ["radian", "radians", "рад"]),
    d("°", .angle, Double.pi / 180, ["deg", "degree", "degrees", "градус", "градуса", "градусов", "градусів"]),

    // Energy — base joule
    d("J", .energy, 1, ["joule", "joules", "Дж", "дж"]),
    d("kJ", .energy, 1000, ["kilojoule", "kilojoules", "кДж"]),
    d("cal", .energy, 4.184, ["calorie", "calories", "кал"]),
    d("kcal", .energy, 4184, ["kilocalorie", "kilocalories", "ккал"]),
    d("Wh", .energy, 3600, ["watt hour", "watt hours", "Втч"]),
    d("kWh", .energy, 3.6e6, ["kilowatt hour", "kilowatt hours", "кВтч", "квтч"]),
    d("BTU", .energy, 1055.05585262, ["btu"]),

    // Power — base watt
    d("W", .power, 1, ["watt", "watts", "Вт", "вт", "ватт", "ватта", "ват", "вата", "ватів", "vatio", "vatios"]),
    d("kW", .power, 1000, ["kilowatt", "kilowatts", "кВт", "квт", "киловатт", "киловатта", "кіловат", "кіловата", "кіловатів", "kilovatio", "kilovatios"]),
    d("MW", .power, 1000000.0, ["megawatt", "megawatts", "МВт", "мегаватт", "мегаватта", "мегават", "мегаватів", "megavatio", "megavatios"]),
    d("mW", .power, 0.001, ["milliwatt", "milliwatts", "мВт", "милливатт", "милливатта", "міліват", "міліватів", "milivatio", "milivatios"]),
    d("GW", .power, 1000000000.0, ["gigawatt", "gigawatts", "ГВт", "гигаватт", "гигаватта", "гігават", "гігаватів", "gigavatio", "gigavatios"]),
    d("µW", .power, 1e-06, ["uW", "μW", "microwatt", "microwatts", "мкВт", "микроватт", "микроватта", "мікроват", "мікроватів", "microvatio", "microvatios"]),
    d("hp", .power, 745.69987158227, ["horsepower", "лс", "лошадиных сил", "лошадиная сила", "лошадиные силы", "лошадиных силах", "кінських сил", "кінська сила", "кінські сили", "кінських силах"]),
    d("PS", .power, 735.49875, ["metric hp", "metric horsepower", "метрических лс", "метрические лс"]),
    d("BTU/h", .power, 0.29307107017222, ["BTU/hr", "BTU/hour", "BTUh", "BTU per hour", "БТЕ/ч", "БТЕ/час", "БТЕ/год", "БТО/год"]),
    d("kcal/h", .power, 1.1622222222222223, ["kcal/hr", "kcal/hour", "kcal per hour", "ккал/ч", "ккал/час", "ккал/год"]),
    d("TR", .power, 3516.8528420667, ["refrigeration ton", "refrigeration tons", "ton of refrigeration", "tons of refrigeration", "тонна холода", "тонны холода", "тонн холода", "тоннах холода"]),

    // Electric current — base ampere
    d("A", .current, 1, ["amp", "amps", "ampere", "amperes", "А", "ампер", "ампера", "амперів", "amperio", "amperios", "ampère", "ampères"]),
    d("mA", .current, 0.001, ["milliamp", "milliamps", "milliampere", "milliamperes", "мА", "миллиампер", "миллиампера", "міліампер", "міліампера", "міліамперів", "miliamperio", "miliamperios", "milliampère", "milliampères"]),
    d("µA", .current, 1e-06, ["uA", "μA", "microamp", "microamps", "microampere", "microamperes", "мкА", "микроампер", "микроампера", "мікроампер", "мікроампера", "мікроамперів", "microamperio", "microamperios", "microampère", "microampères"]),
    d("nA", .current, 1e-09, ["nanoamp", "nanoamps", "nanoampere", "nanoamperes", "нА", "наноампер", "наноампера", "наноамперів", "nanoamperio", "nanoamperios", "nanoampère", "nanoampères"]),
    d("kA", .current, 1000, ["kiloamp", "kiloamps", "kiloampere", "kiloamperes", "кА", "килоампер", "килоампера", "кілоампер", "кілоампера", "кілоамперів", "kiloamperio", "kiloamperios", "kiloampère", "kiloampères"]),

    // Voltage — base volt
    d("V", .voltage, 1, ["v", "volt", "volts", "В", "вольт", "вольта", "вольтів", "voltio", "voltios"]),
    d("mV", .voltage, 0.001, ["millivolt", "millivolts", "мВ", "милливольт", "милливольта", "мілівольт", "мілівольта", "мілівольтів", "milivoltio", "milivoltios"]),
    d("kV", .voltage, 1000, ["kilovolt", "kilovolts", "кВ", "киловольт", "киловольта", "кіловольт", "кіловольта", "кіловольтів", "kilovoltio", "kilovoltios"]),
    d("µV", .voltage, 1e-06, ["uV", "μV", "microvolt", "microvolts", "мкВ", "микровольт", "микровольта", "мікровольт", "мікровольта", "мікровольтів", "microvoltio", "microvoltios"]),
    d("MV", .voltage, 1000000.0, ["megavolt", "megavolts", "МВ", "мегавольт", "мегавольта", "мегавольтів", "megavoltio", "megavoltios"]),

    // Pressure — base pascal
    d("Pa", .pressure, 1, ["pascal", "pascals", "Па"]),
    d("kPa", .pressure, 1000, ["kilopascal", "kilopascals", "кПа"]),
    d("MPa", .pressure, 1e6, ["megapascal", "megapascals", "МПа"]),
    d("bar", .pressure, 1e5, ["bars", "бар"]),
    d("atm", .pressure, 101325, ["atmosphere", "atmospheres", "атм"]),
    d("psi", .pressure, 6894.757293168, []),
    d("mmHg", .pressure, 133.322387415, ["torr"]),

    // Frequency — base hertz
    d("Hz", .frequency, 1, ["hertz", "Гц"]),
    d("kHz", .frequency, 1e3, ["кГц"]),
    d("MHz", .frequency, 1e6, ["МГц"]),
    d("GHz", .frequency, 1e9, ["ГГц"]),

    // Flow rate — base m³/s
    d("m³/s", .flow, 1, ["m3/s", "m^3/s", "m3/sec", "m³/sec", "cumec", "м3/с", "м³/с", "м3/сек", "кубов в секунду", "кубометров в секунду"]),
    d("m³/min", .flow, 0.016666666666666666, ["m3/min", "m^3/min", "м3/мин", "м³/мин", "м3/хв", "м³/хв"]),
    d("m³/h", .flow, 0.0002777777777777778, ["m3/h", "m^3/h", "m3/hr", "m³/hr", "m3/hour", "cubic meters per hour", "cubic metres per hour", "м3/ч", "м³/ч", "м3/час", "м3/год", "м³/год", "кубов в час", "куб/ч", "кубометров в час", "кубів на годину"]),
    d("m³/day", .flow, 1.1574074074074073e-05, ["m3/day", "m3/d", "m^3/day", "м3/сут", "м³/сут", "м3/добу", "кубов в сутки"]),
    d("l/s", .flow, 0.001, ["L/s", "lps", "l/sec", "л/с", "л/сек", "литров в секунду", "літрів на секунду"]),
    d("l/min", .flow, 1.6666666666666667e-05, ["L/min", "lpm", "л/мин", "л/хв", "литров в минуту", "літрів на хвилину"]),
    d("l/h", .flow, 2.7777777777777776e-07, ["L/h", "л/ч", "л/час", "л/год", "литров в час", "літрів на годину"]),
    d("gpm", .flow, 6.30901964e-05, ["gal/min", "US gpm", "gallons per minute", "галлонов в минуту"]),
    d("cfm", .flow, 0.0004719474432, ["ft3/min", "ft³/min", "cubic feet per minute"]),

    // Fuel economy — base km/l; a negative factor means an inverse unit (l/100km = 100 / km/l)
    d("km/l", .fuel, 1, ["kmpl", "km per liter", "km per litre", "км/л", "км на литр", "км на літр"]),
    d("l/100km", .fuel, -100, ["l/100 km", "L/100km", "L/100 km", "l per 100 km", "liters per 100 km", "litres per 100 km", "liter per 100 km", "л/100км", "л/100 км", "л на 100 км", "литров на 100 км", "литра на 100 км", "литр на 100 км", "літрів на 100 км", "літра на 100 км", "літр на 100 км"]),
    d("l/km", .fuel, -1, ["L/km", "л/км"]),
    d("mpg", .fuel, 0.425143707430272, ["mpg us", "us mpg", "miles per gallon", "mile per gallon", "миль на галлон", "миль на галон", "миля на галлон"]),
    d("mpg uk", .fuel, 0.3540061899346471, ["mpg imp", "uk mpg", "imperial mpg", "miles per imperial gallon"]),
]

private let currencyAliases: [(String, [String])] = [
    ("USD", ["$", "usd", "us dollar", "us dollars", "dollar", "dollars", "buck", "bucks", "доллар", "доллара", "долларов", "доллары", "долларах", "долл", "бакс", "бакса", "баксов", "долар", "долари", "доларів", "доларах", "dólar", "dólares", "dolar", "dolares", "美元"]),
    ("EUR", ["€", "eur", "euro", "euros", "евро", "євро", "欧元", "歐元"]),
    ("UAH", ["₴", "uah", "hryvnia", "hryvnias", "hryvna", "грн", "гривна", "гривны", "гривен", "гривну", "гривнах", "гривень", "гривня", "гривні", "гривнях", "grivna", "grivnas"]),
    ("GBP", ["£", "gbp", "sterling", "фунтов стерлингов", "фунт стерлингов", "фунтів стерлінгів", "libra esterlina", "libras esterlinas", "livre sterling", "livres sterling"]),
    ("CAD", ["canadian dollar", "canadian dollars", "dólar canadiense", "dólares canadienses", "dollar canadien", "dollars canadiens"]),
    ("AUD", ["australian dollar", "australian dollars", "dólar australiano", "dólares australianos", "dollar australien", "dollars australiens"]),
    ("NZD", ["new zealand dollar", "new zealand dollars", "dólar neozelandés", "dólares neozelandeses", "dollar néo-zélandais", "dollars néo-zélandais"]),
    ("HKD", ["hong kong dollar", "hong kong dollars", "港元", "港币", "港幣"]),
    ("SGD", ["singapore dollar", "singapore dollars"]),
    ("CZK", ["czech koruna", "czech korunas", "czech crown", "czech crowns", "koruna", "koruny", "korun", "Kč", "corona checa", "coronas checas", "couronne tchèque", "couronnes tchèques"]),
    ("SEK", ["swedish krona", "swedish kronor", "krona", "kronor", "corona sueca", "coronas suecas", "couronne suédoise", "couronnes suédoises"]),
    ("DKK", ["danish krone", "danish kroner", "corona danesa", "coronas danesas", "couronne danoise", "couronnes danoises"]),
    ("NOK", ["norwegian krone", "norwegian kroner", "corona noruega", "coronas noruegas", "couronne norvégienne", "couronnes norvégiennes"]),
    ("RON", ["romanian leu", "romanian lei", "leu rumano", "lei rumanos", "leu roumain", "lei roumains"]),
    ("MDL", ["moldovan leu", "moldovan lei", "leu moldavo", "lei moldavos", "leu moldave", "lei moldaves"]),
    ("MXN", ["mexican peso", "mexican pesos", "peso mexicano", "pesos mexicanos", "peso mexicain", "pesos mexicains"]),
    ("PLN", ["zloty", "zlotys", "zł", "złoty", "złotych", "polish zloty", "polish zlotys", "zloty polaco", "zlotys polacos", "zloty polonais", "злотый", "злотых", "злотого", "злотые", "злотий", "злотих", "злоті"]),
    ("CHF", ["franc", "francs", "франк", "франков", "франка", "франки", "франках", "франків", "swiss franc", "swiss francs", "franco suizo", "francos suizos", "franc suisse", "francs suisses"]),
    ("JPY", ["円", "yen", "иена", "иен", "иены", "иенах", "йена", "йен", "йены", "йенах", "єна", "єн", "єни", "єнах", "ієна", "japanese yen", "yen japonés", "yenes", "yen japonais", "日元", "日圆"]),
    ("CNY", ["¥", "yuan", "юань", "юаней", "юаня", "юани", "юанях", "юанів", "renminbi", "rmb", "chinese yuan", "yuan chino", "yuan chinois", "yuans", "kuai", "cnh", "жэньминьби", "женьминьби", "元", "圆", "圓", "块", "塊", "人民币", "人民幣"]),
    ("TRY", ["lira", "лира", "лир"]),
    ("BTC", ["₿", "bitcoin", "bitcoins", "биткоин", "биткоина", "биткоинов", "биток", "біткоїн", "біткоін"]),
    ("ETH", ["ether", "ethereum", "эфир", "эфира"]),
    ("USDT", ["tether"]),
    ("SOL", ["solana"]),
    ("DOGE", ["dogecoin"]),
    ("TON", ["toncoin"]),
]

/// Adjective + noun currency names: every adjective form × every noun form ("канадских долларов", "чешской кроны").
/// The first pair of each group is offered as a completion.
private let currencyPhrases: [(String, [([String], [String])])] = [
    ("CAD", [(["канадский", "канадского", "канадских", "канадские", "канадском", "канадским"], ["доллар", "доллара", "долларов", "доллары", "долларах", "долларам"]), (["канадський", "канадського", "канадських", "канадські", "канадському"], ["долар", "долара", "доларів", "долари", "доларах", "доларам"])]),
    ("AUD", [(["австралийский", "австралийского", "австралийских", "австралийские"], ["доллар", "доллара", "долларов", "доллары", "долларах"]), (["австралійський", "австралійського", "австралійських", "австралійські"], ["долар", "долара", "доларів", "долари", "доларах"])]),
    ("NZD", [(["новозеландский", "новозеландского", "новозеландских", "новозеландские"], ["доллар", "доллара", "долларов", "доллары", "долларах"]), (["новозеландський", "новозеландського", "новозеландських", "новозеландські"], ["долар", "долара", "доларів", "долари", "доларах"])]),
    ("HKD", [(["гонконгский", "гонконгского", "гонконгских", "гонконгские"], ["доллар", "доллара", "долларов", "доллары", "долларах"]), (["гонконзький", "гонконзького", "гонконзьких", "гонконзькі"], ["долар", "долара", "доларів", "долари", "доларах"])]),
    ("SGD", [(["сингапурский", "сингапурского", "сингапурских", "сингапурские"], ["доллар", "доллара", "долларов", "доллары", "долларах"]), (["сінгапурський", "сінгапурського", "сінгапурських", "сінгапурські"], ["долар", "долара", "доларів", "долари", "доларах"])]),
    ("USD", [(["американский", "американского", "американских", "американские"], ["доллар", "доллара", "долларов", "доллары", "долларах"]), (["американський", "американського", "американських", "американські"], ["долар", "долара", "доларів", "долари", "доларах"])]),
    ("CZK", [(["чешская", "чешской", "чешских", "чешские", "чешскую"], ["крона", "кроны", "крон", "кронах", "крону"]), (["чеська", "чеської", "чеських", "чеські", "чеську"], ["крона", "крони", "крон", "кронах", "крону"])]),
    ("SEK", [(["шведская", "шведской", "шведских", "шведские", "шведскую"], ["крона", "кроны", "крон", "кронах", "крону"]), (["шведська", "шведської", "шведських", "шведські", "шведську"], ["крона", "крони", "крон", "кронах", "крону"])]),
    ("DKK", [(["датская", "датской", "датских", "датские", "датскую"], ["крона", "кроны", "крон", "кронах", "крону"]), (["данська", "данської", "данських", "данські", "данську", "датська", "датської", "датських", "датські"], ["крона", "крони", "крон", "кронах", "крону"])]),
    ("NOK", [(["норвежская", "норвежской", "норвежских", "норвежские", "норвежскую"], ["крона", "кроны", "крон", "кронах", "крону"]), (["норвезька", "норвезької", "норвезьких", "норвезькі", "норвезьку"], ["крона", "крони", "крон", "кронах", "крону"])]),
    ("RON", [(["румынский", "румынского", "румынских", "румынские", "румынских"], ["лей", "лея", "леев", "леи", "леях"]), (["румунський", "румунського", "румунських", "румунські"], ["лей", "лея", "леїв", "леї", "леях"])]),
    ("MDL", [(["молдавский", "молдавского", "молдавских", "молдавские", "молдовский", "молдовского", "молдовских", "молдовские"], ["лей", "лея", "леев", "леи", "леях"]), (["молдовський", "молдовського", "молдовських", "молдовські", "молдавський", "молдавського", "молдавських", "молдавські"], ["лей", "лея", "леїв", "леї", "леях"])]),
    ("MXN", [(["мексиканский", "мексиканского", "мексиканских", "мексиканские", "мексиканское"], ["песо"]), (["мексиканський", "мексиканського", "мексиканських", "мексиканські", "мексиканське"], ["песо"])]),
    ("PLN", [(["польский", "польского", "польских", "польские"], ["злотый", "злотых", "злотого", "злотые"]), (["польський", "польського", "польських", "польські"], ["злотий", "злотих", "злотого", "злоті"])]),
    ("CHF", [(["швейцарский", "швейцарского", "швейцарских", "швейцарские"], ["франк", "франка", "франков", "франки", "франках"]), (["швейцарський", "швейцарського", "швейцарських", "швейцарські"], ["франк", "франка", "франків", "франки", "франках"])]),
    ("JPY", [(["японская", "японской", "японских", "японские", "японскую"], ["иена", "иены", "иен", "иенах", "иену", "йена", "йены", "йен", "йенах", "йену"]), (["японська", "японської", "японських", "японські", "японську"], ["єна", "єни", "єн", "єнах", "єну", "ієна"])]),
    ("CNY", [(["китайский", "китайского", "китайских", "китайские"], ["юань", "юаня", "юаней", "юани", "юанях"]), (["китайський", "китайського", "китайських", "китайські"], ["юань", "юаня", "юанів", "юані", "юанях"])]),
]

/// Codes in hints: the most used first.
private let currencyOrder = ["USD", "EUR", "UAH", "GBP", "PLN", "CHF", "CAD", "AUD", "CZK", "RON", "MDL", "SEK", "DKK", "NOK", "MXN", "JPY", "CNY", "NZD", "HKD", "SGD", "TRY"]

public final class UnitRegistry {
    /// Taken only as written: in lower case these are everyday words ("a", "на") or a country ("ua").
    static let caseSensitive: Set<String> = ["A", "А", "nA", "нА", "uA", "TR", "PS", "V", "v", "В"]
    private var exact: [String: CalcUnit] = [:]
    private var lower: [String: CalcUnit] = [:]
    private var curExact: [String: String] = [:]
    private var curLower: [String: String] = [:]
    private var stemUnit: [String: CalcUnit] = [:]
    private var stemCur: [String: String] = [:]
    /// Lower-case spellings shared by units that differ only in case: "mw" → [MW, mW].
    private var lowerAll: [String: [CalcUnit]] = [:]
    public let rates: RateStore
    /// Units per 1 USD for the line being calculated (pinned rates); falls back to `rates`.
    var rateLookup: ((String) -> Double?)?
    public private(set) var completionWords: [String] = []
    /// Where each name stands in its unit's list: English names come first, then Russian, Ukrainian,
    /// Spanish and French. c0/c1 — the first and last Cyrillic name, uk0 — the first with Ukrainian letters.
    struct Form { let id: String; let pos: Int; let c0: Int; let c1: Int; let uk0: Int }
    private(set) var forms: [String: Form] = [:]
    /// Code → lower-case words of its names.
    private var currencyHints: [String: Set<String>] = [:]

    public init(rates: RateStore) {
        self.rates = rates
        var words = Set<String>()
        for def in unitDefs {
            let u = CalcUnit(def.id, def.dim, def.f, offset: def.off)
            for a in [def.id] + def.a {
                if exact[a] == nil { exact[a] = u }
                words.insert(a)
                if UnitRegistry.caseSensitive.contains(a) { continue }
                let l = a.lowercased()
                if lower[l] == nil { lower[l] = u }
                if !(lowerAll[l] ?? []).contains(where: { $0.id == u.id }) { lowerAll[l, default: []].append(u) }
                if UnitRegistry.hasCyrillic(a) {
                    let st = UnitRegistry.stem(a)
                    if stemUnit[st] == nil { stemUnit[st] = u }
                }
            }
        }
        // Names only lead to codes in hints: "дол" → USD, CAD, AUD…
        func hint(_ name: String, _ code: String) {
            for w in name.lowercased().split(separator: " ") where w.count >= 3 { currencyHints[code, default: []].insert(String(w)) }
        }
        for (code, aliases) in currencyAliases {
            words.insert(code)
            for a in aliases {
                if curExact[a] == nil { curExact[a] = code }
                let l = a.lowercased()
                if curLower[l] == nil { curLower[l] = code }
                if UnitRegistry.hasCyrillic(a) {
                    let st = UnitRegistry.stem(a)
                    if stemCur[st] == nil { stemCur[st] = code }
                }
                hint(a, code)
            }
        }
        for (code, groups) in currencyPhrases {
            for (adjs, nouns) in groups {
                (adjs + nouns).forEach { hint($0, code) }
                for a in adjs {
                    for n in nouns {
                        let p = a + " " + n
                        if curLower[p] == nil { curLower[p] = code }
                        let st = UnitRegistry.stem(p)
                        if stemCur[st] == nil { stemCur[st] = code }
                    }
                }
            }
        }
        for c in RateStore.commonCodes { words.insert(c) }
        for def in unitDefs {
            let all = [def.id] + def.a
            let cyr = all.map(UnitRegistry.hasCyrillic)
            let c0 = cyr.firstIndex(of: true) ?? -1, c1 = cyr.lastIndex(of: true) ?? -1
            let uk0 = all.firstIndex { $0.lowercased().contains { "іїєґ".contains($0) } } ?? -1
            for (pos, a) in all.enumerated() where forms[a] == nil {
                forms[a] = Form(id: def.id, pos: pos, c0: c0, c1: c1, uk0: uk0)
            }
        }
        completionWords = words.filter { w in
            guard let f = w.unicodeScalars.first else { return false }
            return CharacterSet.letters.contains(f)
        }.sorted()
    }

    /// Codes of the currencies whose name has a word starting with `prefix` (3+ letters), the most used first.
    func currencyCodes(for prefix: String) -> [String] {
        let p = prefix.lowercased()
        guard p.count >= 3 else { return [] }
        func rank(_ c: String) -> Int { currencyOrder.firstIndex(of: c) ?? currencyOrder.count }
        return currencyHints.filter { $0.key.lowercased() != p && $0.value.contains { $0.hasPrefix(p) } }.map { $0.key }
            .sorted { (rank($0), $0) < (rank($1), $1) }
    }

    public func currency(_ code: String) -> CalcUnit {
        CalcUnit(code, .currency, 1, isCrypto: RateStore.cryptoIDs[code] != nil)
    }

    /// Order: exact-case unit → exact currency alias/code → case-insensitive unit → case-insensitive currency.
    public func lookup(_ s: String) -> CalcUnit? {
        // "год" is hours in Ukrainian ("2 год", "км/год") and a year in Russian:
        // a year only with the Russian interface, hours with any other.
        if L10n.lang != .ru, s.lowercased() == "год", let h = exact["h"] { return h }
        if let u = exact[s] { return u }
        if let c = curExact[s] { return currency(c) }
        let codeLike = UnitRegistry.isCodeLike(s)
        if codeLike, s == s.uppercased(), rates.knows(s) { return currency(s) }
        let l = s.lowercased()
        if let u = lower[l] { return u }
        if let c = curLower[l] { return currency(c) }
        let up = s.uppercased()
        if codeLike, rates.knows(up) { return currency(up) }
        // Russian/Ukrainian word forms: "фаренгейтах", "гривнях", "долларов", "милях"
        if UnitRegistry.hasCyrillic(s) {
            let st = UnitRegistry.stem(s)
            if let u = stemUnit[st] { return u }
            if let c = stemCur[st] { return currency(c) }
        }
        return nil
    }

    /// Units this spelling could mean when its case doesn't match exactly ("mw" → MW or mW).
    public func ambiguity(_ s: String) -> [CalcUnit]? {
        if exact[s] != nil || curExact[s] != nil { return nil }
        guard let list = lowerAll[s.lowercased()], list.count > 1 else { return nil }
        return list
    }

    static func hasCyrillic(_ s: String) -> Bool {
        s.unicodeScalars.contains { $0.value >= 0x400 && $0.value <= 0x4FF }
    }

    private static let endings: [String] = [
        "ами", "ями", "ією", "ах", "ях", "ов", "ев", "ей", "ів", "їв", "ам", "ям", "ом", "ем", "ою", "ею",
        "ий", "ій", "ия", "ія", "ию", "ію", "ые", "ых", "и", "ы", "і", "а", "я", "у", "ю", "е", "є", "о", "ь", "й",
    ]

    /// Crude stemmer: strips a common case/plural ending from each word (keeps ≥3 letters).
    static func stem(_ s: String) -> String {
        s.lowercased().split(separator: " ").map { part -> String in
            let w = String(part)
            guard w.count >= 4, hasCyrillic(w) else { return w }
            for e in endings where w.hasSuffix(e) && w.count - e.count >= 3 {
                return String(w.dropLast(e.count))
            }
            return w
        }.joined(separator: " ")
    }

    static func isCodeLike(_ s: String) -> Bool {
        let n = s.unicodeScalars.count
        guard n >= 3 && n <= 5 else { return false }
        return s.unicodeScalars.allSatisfy { ($0.value >= 65 && $0.value <= 90) || ($0.value >= 97 && $0.value <= 122) }
    }

    public func convert(_ v: Double, _ from: CalcUnit, _ to: CalcUnit) throws -> Double {
        if from == to { return v }
        guard from.dim == to.dim else { throw CalcError(tr("cantConvert", from.id, to.id)) }
        if from.dim == .currency {
            let rate = { (code: String) in self.rateLookup?(code) ?? self.rates.perUSD[code] }
            guard let a = rate(from.id), let b = rate(to.id), a > 0 else {
                if rates.perUSD.count <= 1 { throw CalcError(tr("noRates")) }
                let missing = rate(from.id) == nil ? from.id : to.id
                throw CalcError(tr("noRate", missing))
            }
            return v / a * b
        }
        // Inverse units (l/100km): base = |factor| / value
        if from.factor < 0 || to.factor < 0 {
            if v == 0 { throw CalcError(tr("divZero")) }
            let base = from.factor < 0 ? -from.factor / v : v * from.factor + from.offset
            if to.factor < 0 { return -to.factor / base }
            return (base - to.offset) / to.factor
        }
        let base = v * from.factor + from.offset
        return (base - to.offset) / to.factor
    }
}
