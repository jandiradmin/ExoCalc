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
            for tk in toks where tk.kind == .num || tk.kind == .clock || tk.kind == .date {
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
        case .sci:
            return sci(v.num, digits: max(settings.decimals, 3)) + unitSuffix(v)
        case .dec:
            if let s = v.sub, let u = v.unit, !v.isPercent { return compound(v.num, u, s, frac: v.frac) }
            if let d = v.frac, let u = v.unit, !v.isPercent {
                return fraction(v.num, d) + (u.id == "in" ? "″" : u.id == "ft" ? "′" : " " + unitName(u, v.num, decimals: 4))
            }
            let dec = (v.unit?.isCrypto ?? false) ? max(settings.decimals, 8) : settings.decimals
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

    private var groupSep: String {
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

    public func completions(for prefix: String) -> [String] {
        let p = prefix.lowercased()
        guard !p.isEmpty else { return [] }
        var words = Set(registry.completionWords)
        words.formUnion(Parser.funcAliases.keys)
        words.formUnion(["in", "to", "random", "sum", "prev", "avg", "hex", "bin", "oct", "sci", "pi", "mod", "of", "off", "итого"])
        words.formUnion(lastVariables)
        // Currencies are offered by code: names repeat from country to country.
        let codes = registry.currencyCodes(for: p)
        return codes + words
            .filter { $0.lowercased().hasPrefix(p) && $0.count > prefix.count && !codes.contains($0) }
            .sorted { ($0.count, $0) < ($1.count, $1) }
    }
}
