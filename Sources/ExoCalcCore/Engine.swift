import Foundation

public final class Engine {
    public var settings = CalcSettings()
    public let rates: RateStore
    public let registry: UnitRegistry
    public private(set) var lastVariables: [String] = []
    /// Overridable in tests.
    public var now: () -> Date = { Date() }
    /// nil = system time zone.
    public var timeZone: TimeZone?

    public init(rates: RateStore) {
        self.rates = rates
        self.registry = UnitRegistry(rates: rates)
    }

    /// Overridable in tests: random numbers in [0, 1).
    public var randomSource: () -> Double = { Double.random(in: 0..<1) }

    /// Evaluates a whole sheet. Lines share variables, `prev` and `sum`.
    /// With `pins`, each line keeps the rates, time and random numbers of its first calculation
    /// until its text changes.
    public func evaluate(lines: [String], recordVariables: Bool = false, pins: PinStore? = nil) -> [LineResult] {
        let ctx = Context()
        ctx.randomSource = randomSource
        let date = now()
        let tz = timeZone ?? TimeZone.current
        ctx.localTZ = tz.identifier
        func setTime(_ d: Date) {
            ctx.now = d
            let t = Int(d.timeIntervalSince1970.rounded(.down)) + tz.secondsFromGMT(for: d)
            ctx.today = Int((Double(t) / 86400).rounded(.down))
            ctx.nowSec = Double(((t % 86400) + 86400) % 86400 / 60 * 60)
        }
        setTime(date)
        guard let store = pins else {
            let res = lines.map { evalLine($0, ctx) }
            if recordVariables { lastVariables = Array(ctx.vars.keys) }
            return res
        }

        var fresh: [String: LinePin] = [:]
        var seen: [String: Int] = [:]
        var dirty = false
        var res: [LineResult] = []
        res.reserveCapacity(lines.count)
        for line in lines {
            let text = line.trimmingCharacters(in: .whitespaces)
            if text.isEmpty {
                res.append(evalLine(line, ctx))
                continue
            }
            let nth = seen[text, default: 0]
            seen[text] = nth + 1
            let key = PinStore.key(text, nth)
            let pin = store.pin(for: key)
            ctx.pin = pin
            ctx.pinDirty = false
            ctx.randomIndex = 0
            setTime(pin.t.map { Date(timeIntervalSince1970: $0) } ?? date)
            ctx.timeUsed = false
            registry.rateLookup = { [rates] code in
                if let r = pin.r?[code] { return r }
                guard let r = rates.perUSD[code] else { return nil }
                pin.r = (pin.r ?? [:]).merging([code: r]) { $1 }
                ctx.pinDirty = true
                return r
            }
            res.append(evalLine(line, ctx))
            if ctx.timeUsed && pin.t == nil {
                pin.t = date.timeIntervalSince1970
                ctx.pinDirty = true
            }
            if ctx.pinDirty { dirty = true }
            if !pin.isEmpty { fresh[key] = pin }
        }
        registry.rateLookup = nil
        ctx.pin = nil
        store.replace(with: fresh, dirty: dirty)
        if recordVariables { lastVariables = Array(ctx.vars.keys) }
        return res
    }

    public func evaluate(_ expression: String) -> LineResult {
        evaluate(lines: [expression])[0]
    }

    func evalLine(_ line: String, _ ctx: Context) -> LineResult {
        var res = LineResult()
        let u = Array(line.utf16)
        var startIdx = 0
        while startIdx < u.count && (u[startIdx] == 32 || u[startIdx] == 9) { startIdx += 1 }
        if startIdx == u.count {
            ctx.block = []
            return res
        }
        // "# heading" or "// comment"
        if u[startIdx] == 35 || (u[startIdx] == 47 && startIdx + 1 < u.count && u[startIdx + 1] == 47) {
            res.highlights.append(Highlight(start: startIdx, end: u.count, kind: .comment))
            ctx.block = []
            return res
        }
        // Inline "// comment"
        var end = u.count
        var k = startIdx
        while k + 1 < u.count {
            if u[k] == 47 && u[k + 1] == 47 {
                end = k
                res.highlights.append(Highlight(start: k, end: u.count, kind: .comment))
                break
            }
            k += 1
        }
        // "Label: expression"
        var colonIdx = u[startIdx..<end].firstIndex(of: 58)
        // "15:00" is a time, not a label
        while let c = colonIdx, c > startIdx, c + 1 < end, Lexer.isDigit(u[c - 1]), Lexer.isDigit(u[c + 1]) {
            colonIdx = u[(c + 1)..<end].firstIndex(of: 58)
        }
        if let colon = colonIdx {
            let pre = u[startIdx..<colon]
            let hasLetter = pre.contains { Lexer.isLetter($0) }
            let hasBad = pre.contains { $0 == 61 || $0 == 40 }
            if hasLetter && !hasBad {
                res.highlights.append(Highlight(start: startIdx, end: colon + 1, kind: .label))
                startIdx = colon + 1
            }
        }

        let body = String(decoding: u[startIdx..<end], as: UTF16.self)
        var parser: Parser? = nil
        do {
            let toks = try Lexer(body, base: startIdx, settings: settings, vars: Set(ctx.vars.keys)).tokenize()
            for tk in toks where [.num, .clock, .date, .coord, .geo].contains(tk.kind) {
                res.highlights.append(Highlight(start: tk.start, end: tk.end, kind: .number))
            }
            let p = Parser(toks, reg: registry, ctx: ctx)
            p.decimals = settings.decimals
            p.fmt = { [unowned self] x in self.number(x, decimals: self.settings.decimals) }
            p.fmtValue = { [unowned self] v in (try? self.format(v)) ?? String(v.num) }
            parser = p
            if let v = try p.parseLine() {
                res.value = v
                res.display = try format(v)
                var stored = v
                stored.sub = nil
                stored.frac = nil
                ctx.prev = stored
                ctx.block.append(stored)
            }
            res.highlights += p.marks + p.lateMarks
            res.warning = p.warnings.first
        } catch let e as CalcError {
            res.error = e.message
            res.value = nil
            res.display = nil
            if let p = parser { res.highlights += p.marks }
        } catch {
            res.error = "\(error)"
        }
        return res
    }

    // MARK: - Formatting

    public func format(_ v: Value) throws -> String {
        switch v.kind {
        case .clock: return formatClock(v)
        case .date: return formatDate(Int(v.num))
        case .geo:
            if v.format == .dms || v.format == .dm { return dms(v.num, .lat, v.format) + " " + dms(v.lon, .lon, v.format) }
            // As maps take it: always a point, six decimals (about 10 cm).
            return String(format: "%.6f, %.6f", v.num, v.lon)
        case .plain: break
        }
        if v.format == .hms { return formatDuration(v.num, v.showSec) }
        guard v.num.isFinite else {
            throw CalcError(v.num.isNaN ? tr("noResult") : tr("tooBig"))
        }
        switch v.format {
        case .hex, .bin, .oct:
            guard v.num == v.num.rounded(), Swift.abs(v.num) < 9.0e15 else {
                throw CalcError(tr("intOnly"))
            }
            let iv = Int64(v.num)
            let radix = v.format == .hex ? 16 : (v.format == .bin ? 2 : 8)
            let prefix = v.format == .hex ? "0x" : (v.format == .bin ? "0b" : "0o")
            let body = String(iv.magnitude, radix: radix, uppercase: true)
            return (iv < 0 ? "-" : "") + prefix + body + unitSuffix(v)
        case .hms:
            return formatDuration(v.num, v.showSec)
        case .dms, .dm:
            return dms(v.num, v.coord ?? .any, v.format)
        case .sci:
            return sci(v.num, digits: max(settings.decimals, 3)) + unitSuffix(v)
        case .dec:
            if let s = v.sub, let u = v.unit, !v.isPercent { return compound(v.num, u, s, frac: v.frac) }
            if let d = v.frac, let u = v.unit, !v.isPercent {
                return fraction(v.num, d) + (u.id == "in" ? "″" : u.id == "ft" ? "′" : " " + unitName(u, v.num, decimals: 4))
            }
            let dec = (v.unit?.isCrypto ?? false) ? max(settings.decimals, 8) : v.coord != nil ? max(settings.decimals, 6) : settings.decimals
            var s = number(v.num, decimals: dec)
            if v.isPercent { s += "%" }
            return s + unitSuffix(v, decimals: dec)
        }
    }

    /// 5.84 ft with sub-unit in → "5′ 10.08″"; 176.37 lb with oz → "176 lb 5.92 oz".
    func compound(_ x: Double, _ u: CalcUnit, _ s: CalcUnit, frac: Int? = nil) -> String {
        let ax = Swift.abs(x)
        let per = u.factor / s.factor
        var whole = (ax + 1e-9).rounded(.down)
        let p = Double(frac ?? 0) > 0 ? Double(frac!) : pow(10, Double(settings.decimals))
        var rest = (max(0, ax - whole) * per * p).rounded() / p
        if rest >= per - 1e-9 { whole += 1; rest = 0 }
        let feet = u.id == "ft" && s.id == "in"
        let a = number(whole, decimals: 0) + (feet ? "′" : " " + unitName(u, whole, decimals: 0))
        let r = frac.map { fraction(rest, $0) } ?? number(rest, decimals: settings.decimals)
        let b = r + (feet ? "″" : " " + unitName(s, rest, decimals: settings.decimals))
        return (x < 0 ? "-" : "") + a + " " + b
    }

    /// 2.75 with 16 → "2¾"; 0.1875 → "³⁄₁₆"; rounded to the nearest 1/d.
    func fraction(_ x: Double, _ d: Int) -> String {
        let n = Int((Swift.abs(x) * Double(d)).rounded())
        let w = n / d, r = n % d
        var s: String
        if r == 0 {
            s = number(Double(w), decimals: 0)
        } else {
            var a = r, b = d
            while b != 0 { (a, b) = (b, a % b) }
            s = (w > 0 ? number(Double(w), decimals: 0) : "") + Fractions.text(r / a, d / a)
        }
        return (x < 0 && n > 0 ? "-" : "") + s
    }

    /// 34.117422 → 34°07'02.72"N, or 34°07.0453'N in degrees and minutes.
    func dms(_ x: Double, _ axis: CoordAxis, _ f: NumFormat) -> String {
        let ax = Swift.abs(x), per = f == .dms ? 6000 : 10000     // parts of a minute: hundredths of a second or 1/10000
        guard ax < 1e9 else { return number(x, decimals: 6) + "°" }
        let total = Int((ax * 60 * Double(per)).rounded())
        let d = total / (60 * per), m = total / per % 60, rest = total % per
        func tail(_ n: Int, _ width: Int) -> String {
            var s = String(n)
            while s.count < width { s = "0" + s }
            while s.hasSuffix("0") { s.removeLast() }
            return s.isEmpty ? "" : String(settings.decimalSeparator) + s
        }
        let body = "\(d)°" + two(m) + (f == .dms ? "'" + two(rest / 100) + tail(rest % 100, 2) + "\"" : tail(rest, 4) + "'")
        switch axis {
        case .lat: return body + (x < 0 ? "S" : "N")
        case .lon: return body + (x < 0 ? "W" : "E")
        case .any: return (x < 0 && total > 0 ? "-" : "") + body
        }
    }

    private func two(_ n: Int) -> String { n < 10 ? "0\(n)" : "\(n)" }

    func formatClock(_ v: Value) -> String {
        let total = Int(v.num.rounded())
        let dayOff = Int((Double(total) / 86400).rounded(.down))
        let sec = total - dayOff * 86400
        var s = "\(two(sec / 3600)):\(two(sec % 3600 / 60))"
        if sec % 60 != 0 || v.showSec { s += ":" + two(sec % 60) }
        if let z = v.tz { s += " " + z.label }
        if dayOff != 0 { s += " " + tr("dayOff", (dayOff > 0 ? "+" : "−") + String(Swift.abs(dayOff))) }
        return s
    }

    func formatDate(_ days: Int) -> String {
        let (y, m, d) = DT.civilFromDays(days)
        let s: String
        switch settings.dateFormat {
        case "mdy": s = "\(two(m))/\(two(d))/\(y)"
        case "ymd": s = "\(y)-\(two(m))-\(two(d))"
        default: s = "\(two(d)).\(two(m)).\(y)"
        }
        return s + ", " + tr("wd\(DT.weekday(days))")
    }

    /// Durations as H:MM (H:MM:SS when seconds matter): 9:15, -9:15, 22:00:00, 36:30.
    func formatDuration(_ secs: Double, _ showSec: Bool = false) -> String {
        let sign = secs < 0 ? "-" : ""
        let t = Int(Swift.abs(secs).rounded())
        let h = t / 3600, m = t % 3600 / 60, s = t % 60
        return sign + "\(h):\(two(m))" + (s != 0 || showSec ? ":" + two(s) : "")
    }

    private func unitSuffix(_ v: Value, decimals: Int? = nil) -> String {
        guard let u = v.unit else { return "" }
        return u.id == "°" ? "°" : " " + unitName(u, v.num, decimals: decimals ?? settings.decimals)
    }

    /// Day, week, month and year are words: written in the interface language,
    /// in the form the shown number takes (1 день, 2 дні, 5 днів, 1,5 дня; 1,5 jour).
    /// Every other unit keeps its symbol.
    func unitName(_ u: CalcUnit, _ x: Double, decimals: Int) -> String {
        guard let key = ["day": "uDay", "week": "uWeek", "month": "uMonth", "year": "uYear"][u.id] else { return u.id }
        let f = tr(key).components(separatedBy: "|")
        guard f.count == 4 else { return u.id }
        let p = pow(10, Double(max(0, min(decimals, 12))))
        let n = Swift.abs((x * p).rounded() / p)
        switch L10n.lang {
        case .ru, .uk:
            if n != n.rounded() { return f[3] }
            let m100 = Int(n.truncatingRemainder(dividingBy: 100)), m10 = m100 % 10
            if m10 == 1 && m100 != 11 { return f[0] }
            if (2...4).contains(m10) && !(12...14).contains(m100) { return f[1] }
            return f[2]
        case .fr: return n < 2 ? f[0] : f[2]
        case .en, .es: return n == 1 ? f[0] : f[2]
        }
    }

    var groupSep: String {
        let g = settings.groupingSeparator
        if g == String(settings.decimalSeparator) { return settings.decimalSeparator == "," ? " " : "," }
        return g
    }

    /// Formats a plain number according to the settings (separators, decimals, trimming).
    public func number(_ x: Double, decimals: Int) -> String {
        guard x.isFinite else { return x.isNaN ? "—" : (x > 0 ? "∞" : "-∞") }
        let ax = Swift.abs(x)
        if ax >= 1e15 { return sci(x, digits: 6) }
        var d = max(0, min(decimals, 12))
        var trim = settings.trimZeros
        let threshold = pow(10.0, Double(-d)) / 2
        if ax != 0 && ax < threshold {
            if ax < 1e-9 { return sci(x, digits: 4) }
            d = Int((-log10(ax)).rounded(.down)) + 4   // show ~4 significant digits
            trim = true
        }
        let s = String(format: "%.\(d)f", ax)
        var intPart = s
        var frac = ""
        if let dot = s.firstIndex(of: ".") {
            intPart = String(s[..<dot])
            frac = String(s[s.index(after: dot)...])
        }
        if trim {
            while frac.hasSuffix("0") { frac.removeLast() }
        }
        let g = groupSep
        if !g.isEmpty && intPart.count > 3 {
            var out = ""
            let n = intPart.count
            for (idx, ch) in intPart.enumerated() {
                if idx > 0 && (n - idx) % 3 == 0 { out += g }
                out.append(ch)
            }
            intPart = out
        }
        var res = intPart
        if !frac.isEmpty { res += String(settings.decimalSeparator) + frac }
        if x < 0 && (Double(s) ?? 0) != 0 { res = "-" + res }
        return res
    }

    private func sci(_ x: Double, digits: Int) -> String {
        let s = String(format: "%.\(digits)e", x)
        let parts = s.split(separator: "e")
        guard parts.count == 2 else { return s }
        var mant = String(parts[0])
        if mant.contains(".") {
            while mant.hasSuffix("0") { mant.removeLast() }
            if mant.hasSuffix(".") { mant.removeLast() }
        }
        let exp = Int(parts[1]) ?? 0
        mant = mant.replacingOccurrences(of: ".", with: String(settings.decimalSeparator))
        return "\(mant)e\(exp)"
    }

    // MARK: - Completion

    /// Completions of a word typed after `head`, as hints: one per unit, in the form that fits
    /// ("1 дюйм", "2 дюйма", "5 дюймов", "в дюймах", "5 inches"). What the user writes most (`weight`) first,
    /// then the usual units, then squares, cubes, currency codes and compound names ("in" → inch before in²).
    public func hintWords(for prefix: String, after head: String = "", weight: (String) -> Double = { _ in 0 }) -> [String] {
        var keys: [String] = [], groups: [String: [String]] = [:]
        for w in completions(for: prefix) where w != prefix {
            let key = registry.forms[w]?.id ?? "\u{0}" + w
            if groups[key] == nil { keys.append(key) }
            groups[key, default: []].append(w)
        }
        let conv = head.range(of: "(^|\\s)(in|to|as|into|в|во|у|en)\\s+$", options: [.regularExpression, .caseInsensitive]) != nil
        let num = head.range(of: "(\\d[\\d\\s.,]*|[½⅓⅔¼¾⅕⅖⅗⅘⅙⅚⅛⅜⅝⅞])\\s*$", options: .regularExpression)
            .map { head[$0].filter { !$0.isWhitespace } }
        let items: [(w: String, i: Int, odd: Int, wt: Double, rare: Int)] = keys.enumerated().map { i, key in
            let forms = groups[key]!
            let w = forms.count > 1 && registry.forms[forms[0]] != nil
                ? pickHintForm(forms.map { ($0, registry.forms[$0]!) }, num: num, conv: conv) { self.registry.lookup($0)?.id == key }
                : forms[0]
            let odd = w.contains(where: { $0.isNumber || "²³^/ ".contains($0) }) ? 2
                : (w.range(of: "^[A-Z]{2,5}$", options: .regularExpression) != nil && prefix != prefix.uppercased() ? 1 : 0)
            return (w, i, odd, forms.reduce(0) { $0 + weight($1) }, Engine.commonHintUnits.contains(key) ? 0 : Engine.rareHintUnits.contains(key) ? 2 : 1)
        }
        return items.sorted { a, b in
            if a.wt != b.wt { return a.wt > b.wt }
            if a.odd != b.odd { return a.odd < b.odd }
            if a.rare != b.rare { return a.rare < b.rare }
            return a.i < b.i
        }.map(\.w)
    }

    /// Offered after everything else.
    private static let rareHintUnits: Set<String> = ["mA", "µA", "nA", "kA", "µW", "GW", "TR", "PS", "mV", "kV", "µV", "MV"]
    private static let commonHintUnits: Set<String> = ["mm", "cm", "m", "km", "in", "ft", "yd", "mi", "g", "kg", "t", "lb", "oz", "ml", "l", "gal", "bbl",
        "s", "min", "h", "day", "week", "month", "year", "°C", "°F", "m²", "ha"]

    /// One name of a unit for a hint, from its names that start with the typed word.
    /// `num` is the number before the word, `conv` — the word goes after "in" / "в", `means` — a made-up name reads as this unit.
    private func pickHintForm(_ forms: [(w: String, f: UnitRegistry.Form)], num: String?, conv: Bool, means: (String) -> Bool) -> String {
        let lang = L10n.lang
        let cyr = UnitRegistry.hasCyrillic(forms[0].w)
        func keep(_ fs: [(w: String, f: UnitRegistry.Form)]) -> [(w: String, f: UnitRegistry.Form)] { fs.isEmpty ? forms : fs }
        var kind = conv ? "conv" : "one"
        if !conv, let num = num {
            if let n = Int(num) {
                if !cyr { kind = n == 1 ? "one" : "many" }
                else { kind = n % 10 == 1 && n % 100 != 11 ? "one" : (2...4).contains(n % 10) && !(12...14).contains(n % 100) ? "few" : "many" }
            } else { kind = "few" }
        }
        if !cyr {
            var fs = keep(forms.filter { $0.f.c0 < 0 || (lang == .es || lang == .fr ? $0.f.pos > $0.f.c1 : $0.f.pos < $0.f.c0) })
                .sorted { $0.f.pos < $1.f.pos }
            if lang == .fr { fs.reverse() } // French names follow the Spanish ones
            func has(_ w: String) -> String? { fs.first { $0.w == w }?.w }
            func plural(_ w: String) -> Bool { has(w + "s") != nil || has(w + "es") != nil }
            // The singular that has a plural, a full name before the symbol ("minute", not "min").
            let one = fs.first { $0.f.pos > 0 && plural($0.w) }?.w ?? fs.first { plural($0.w) }?.w
                ?? fs.min { $0.w.count < $1.w.count }!.w
            if kind == "one" { return one }
            return has(one + "s") ?? has(one + "es") ?? fs.first { $0.w.hasSuffix("s") }?.w ?? one
        }
        let uk = lang == .uk
        // Russian names come before the Ukrainian ones.
        let foreign = uk ? "ыэъё" : "іїєґ"
        let fs = keep(forms.filter { !$0.w.lowercased().contains { foreign.contains($0) } })
            .sorted { uk ? $0.f.pos > $1.f.pos : $0.f.pos < $1.f.pos }
        func by(_ re: String) -> String? { fs.first { $0.w.range(of: re, options: .regularExpression) != nil }?.w }
        func ends(_ w: String, _ set: String) -> Bool { w.last.map { set.contains($0) } ?? false }
        // Feminine names ("миля", "минута", "унция"): 2 мили, 5 миль, 5 минут, 5 унций.
        // Not "литра" of "литр": a masculine name stands before its other forms.
        let fem = fs.first { f in
            ends(f.w, "ая") && fs.contains { $0.w.count == f.w.count && $0.w.dropLast() == f.w.dropLast() && ends($0.w, "иыі") }
                && !forms.contains { $0.w == String(f.w.dropLast()) && $0.f.pos < f.f.pos }
        }
        var one = fem?.w
        if one == nil, uk, fs[0].f.uk0 >= 0 {
            one = fs.filter { $0.f.pos >= $0.f.uk0 - 1 }.min { $0.w.count != $1.w.count ? $0.w.count < $1.w.count : $0.f.pos < $1.f.pos }?.w
        }
        let plain = one ?? fs.min { $0.f.pos < $1.f.pos }!.w
        switch kind {
        case "one": return plain
        case "conv":
            // "в литрах": made from the plain name when the table has no such form, if the stem still reads as this unit.
            let made = ends(plain, "ьйяа") ? String(plain.dropLast()) + (ends(plain, "ьйя") ? "ях" : "ах") : plain + "ах"
            return by("[ая]х$") ?? (!plain.contains(where: { $0 == " " || $0 == "/" }) && means(made) ? made : plain)
        default: break
        }
        if let fem = fem {
            let stem = String(fem.w.dropLast())
            if kind == "few" { return fs.first { $0.w.count == fem.w.count && $0.w.hasPrefix(stem) && ends($0.w, "иыі") }!.w }
            return [stem, stem + "ь", stem + "й"].first { g in fs.contains { $0.w == g } } ?? plain
        }
        if kind == "few" { return (uk ? by("[иі]$") : nil) ?? by("[ая]$") ?? plain }
        return (uk ? by("(ів|їв)$") : nil) ?? by("(ов|ев|ей|ів|їв)$") ?? plain
    }

    public func completions(for prefix: String) -> [String] {
        let p = prefix.lowercased()
        guard !p.isEmpty else { return [] }
        var words = Set(registry.completionWords)
        words.formUnion(Parser.funcAliases.keys)
        words.formUnion(["in", "to", "random", "sum", "prev", "avg", "hex", "bin", "oct", "sci", "dms", "pi", "mod", "of", "off", "итого"])
        words.formUnion(lastVariables)
        // Currencies are offered by code: names repeat from country to country.
        let codes = registry.currencyCodes(for: p)
        return codes + words
            .filter { $0.lowercased().hasPrefix(p) && $0.count > prefix.count && !codes.contains($0) }
            .sorted { ($0.count, $0) < ($1.count, $1) }
    }
}
