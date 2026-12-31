import Foundation

struct Token {
    enum Kind { case num, ident, op, lparen, rparen, sep, eof, clock, date, coord, geo }
    var kind: Kind
    var text: String
    var num: Double = 0
    var start: Int          // UTF-16 offset in the line
    var end: Int
    var spaceBefore: Bool
    var axis = CoordAxis.any
    var lon = 0.0
}

/// Coordinates: 34°07'02.72"N, 34° 07.045' N, N 34.117°, 34° с. ш., and pairs of them. Keep in sync with engine.js.
enum Coordinates {
    private static let suffix = try! NSRegularExpression(pattern: #"(\d{1,3}(?:[.,]\d+)?)\s{0,2}[°º˚](?:\s{0,2}(\d{1,2}(?:[.,]\d+)?)\s?['′’‘](?!['′’])(?:\s{0,2}(\d{1,2}(?:[.,]\d+)?)\s?(?:["″”“]|''|′′|’’))?)?(?:\s{0,2}([NSEWOnsewo]|[сСюЮ]\.?\s?[шШ]\.?|[вВзЗ]\.?\s?[дД]\.?|(?:пн|Пн|пд|Пд)\.?\s?[шШ]\.?|(?:сх|Сх|зх|Зх)\.?\s?[дД]\.?)(?!\p{L}))?"#)
    private static let prefix = try! NSRegularExpression(pattern: #"([NSEWO])\s{0,2}(\d{1,3}(?:[.,]\d+)?)\s{0,2}[°º˚](?:\s{0,2}(\d{1,2}(?:[.,]\d+)?)\s?['′’‘](?!['′’])(?:\s{0,2}(\d{1,2}(?:[.,]\d+)?)\s?(?:["″”“]|''|′′|’’))?)?"#)
    private static let pair = try! NSRegularExpression(pattern: #"([-−–]?\d{1,2}\.\d{3,})°?\s*[,;]\s*([-−–]?\d{1,3}\.\d{3,})°?(?![\d.,°]*\d)"#)
    private static let gap = try! NSRegularExpression(pattern: #"[\s,;]*"#)

    static func hasDegree(_ s: [UInt16]) -> Bool { s.contains { $0 == 0xB0 || $0 == 0xBA || $0 == 0x2DA } }

    private static func groups(_ re: NSRegularExpression, _ s: NSString, _ i: Int) -> ([String?], Int)? {
        guard let m = re.firstMatch(in: s as String, options: .anchored, range: NSRange(location: i, length: s.length - i)) else { return nil }
        let g = (0..<m.numberOfRanges).map { m.range(at: $0).location == NSNotFound ? nil : s.substring(with: m.range(at: $0)) }
        return (g, i + m.range.length)
    }

    private static func number(_ s: String) -> Double {
        Double(s.replacingOccurrences(of: ",", with: ".").replacingOccurrences(of: "−", with: "-").replacingOccurrences(of: "–", with: "-")) ?? 0
    }

    /// One coordinate at i → signed degrees, axis and end index. nil: an ordinary angle ("30°").
    static func one(_ s: NSString, _ i: Int) throws -> (num: Double, axis: CoordAxis, end: Int)? {
        let deg, min, sec, side: String?, end: Int
        if let (g, e) = groups(prefix, s, i) { (side, deg, min, sec, end) = (g[1], g[2], g[3], g[4], e) }
        else if let (g, e) = groups(suffix, s, i) { (deg, min, sec, side, end) = (g[1], g[2], g[3], g[4], e) }
        else { return nil }
        func whole(_ x: String?) -> Bool { !(x ?? "").contains { $0 == "." || $0 == "," } }
        guard let d = deg, min != nil || (side != nil && side == side?.uppercased()) || (side ?? "").contains(where: { "шШдД".contains($0) }),
              min == nil || whole(deg), sec == nil || whole(min) else { return nil }
        let m = number(min ?? "0"), c = number(sec ?? "0")
        let v = number(d) + m / 60 + c / 3600
        var axis = CoordAxis.any, minus = false
        if let h = side?.lowercased().first {
            axis = "nsсюп".contains(h) && !side!.lowercased().hasPrefix("сх") ? .lat : .lon
            minus = "swoюз".contains(h) || side!.lowercased().hasPrefix("пд")
        }
        guard m < 60, c < 60, axis == .any || v <= (axis == .lat ? 90 : 180) else { throw CalcError(tr("badCoord")) }
        return (minus ? -v : v, axis, end)
    }

    /// Latitude and longitude at i, in any order: 34°07'N 118°14'W.
    static func both(_ s: NSString, _ i: Int, _ a: (num: Double, axis: CoordAxis, end: Int)) throws -> (lat: Double, lon: Double, end: Int)? {
        guard a.axis != .any, let (_, from) = groups(gap, s, a.end), from < s.length,
              let b = try one(s, from), b.axis != .any, b.axis != a.axis else { return nil }
        return a.axis == .lat ? (a.num, b.num, b.end) : (b.num, a.num, b.end)
    }

    /// "34.117422, -118.239872", as maps copy it: at least three decimals, a line or an answer of its own.
    static func plain(_ s: NSString, _ i: Int) -> (lat: Double, lon: Double, end: Int)? {
        guard let (g, e) = groups(pair, s, i) else { return nil }
        let lat = number(g[1]!), lon = number(g[2]!)
        return abs(lat) <= 90 && abs(lon) <= 180 ? (lat, lon, e) : nil
    }
}

/// Typographic fractions: "½", "⅜", "³⁄₁₆". Keep in sync with engine.js.
enum Fractions {
    static let glyphs: [(String, Int, Int)] = [
        ("½", 1, 2), ("⅓", 1, 3), ("⅔", 2, 3), ("¼", 1, 4), ("¾", 3, 4), ("⅕", 1, 5), ("⅖", 2, 5), ("⅗", 3, 5), ("⅘", 4, 5),
        ("⅙", 1, 6), ("⅚", 5, 6), ("⅐", 1, 7), ("⅛", 1, 8), ("⅜", 3, 8), ("⅝", 5, 8), ("⅞", 7, 8), ("⅑", 1, 9), ("⅒", 1, 10)]
    private static let values: [UInt16: Double] = Dictionary(uniqueKeysWithValues: glyphs.map { ($0.0.utf16.first!, Double($0.1) / Double($0.2)) })
    private static let sup = Array("⁰¹²³⁴⁵⁶⁷⁸⁹".utf16), sub = Array("₀₁₂₃₄₅₆₇₈₉".utf16)

    /// 3, 4 → "¾"; 3, 16 → "³⁄₁₆".
    static func text(_ n: Int, _ d: Int) -> String {
        if let g = glyphs.first(where: { $0.1 == n && $0.2 == d }) { return g.0 }
        func small(_ x: Int, _ set: [UInt16]) -> [UInt16] { String(x).utf16.map { set[Int($0) - 48] } }
        return String(decoding: small(n, sup) + [0x2044] + small(d, sub), as: UTF16.self)
    }

    /// Fraction starting at i → its value and end index.
    static func read(_ s: [UInt16], _ i: Int) -> (Double, Int)? {
        guard i < s.count else { return nil }
        if let v = values[s[i]] { return (v, i + 1) }
        func digits(_ from: Int, _ set: [UInt16]) -> (Int, Int)? {
            var j = from, v = 0
            while j < s.count, j - from < 4, let d = set.firstIndex(of: s[j]) { v = v * 10 + d; j += 1 }
            return j > from ? (v, j) : nil
        }
        guard let (n, e) = digits(i, sup), e < s.count, s[e] == 0x2044 || s[e] == 0x2215 || s[e] == 47,
              let (d, end) = digits(e + 1, sub), d > 0 else { return nil }
        return (Double(n) / Double(d), end)
    }
}

struct Lexer {
    private let s: [UInt16]
    private let base: Int
    private let decimal: UInt16
    private let groups: Set<UInt16>
    private let vars: Set<String>

    /// Country letters glued to a sign: "CN¥", "US$", "C$".
    static let signs: [String: String] = ["CN¥": "CNY", "RMB¥": "CNY", "CNY¥": "CNY", "JP¥": "JPY", "US$": "USD", "C$": "CAD", "CA$": "CAD", "A$": "AUD", "AU$": "AUD", "NZ$": "NZD", "HK$": "HKD", "S$": "SGD", "SG$": "SGD"]
    /// Codes that may be glued to the amount: "CNY133888", "人民币133888".
    static let glued: Set<String> = RateStore.commonCodes.union(["RMB", "CNH", "人民币", "人民幣"])
    /// 万 = 10 thousand, 亿 = 100 million.
    static let hanScales: Set<UInt16> = Set("万萬亿億".utf16)

    static func isHan(_ c: UInt16) -> Bool { c >= 0x4E00 && c <= 0x9FFF }

    /// `vars`: names already in use, never split into a code and a number.
    init(_ text: String, base: Int, settings: CalcSettings, vars: Set<String> = []) {
        // Full-width signs of Chinese and Japanese keyboards: "￥", "，", "（".
        s = text.utf16.map { c in
            if c >= 0xFF01 && c <= 0xFF5E { return c - 0xFEE0 }
            return c == 0xFFE5 ? 0xA5 : (c == 0x3000 ? 32 : c)
        }
        self.vars = vars
        self.base = base
        let dec: UInt16 = settings.decimalSeparator == "," ? 44 : 46
        decimal = dec
        // Thousands separators accepted in input.
        var g: Set<UInt16> = dec == 46 ? [44, 39] : [46, 32, 0xA0, 0x202F, 39]
        if let gs = settings.groupingSeparator.utf16.first { g.insert(gs) }
        g.remove(dec)
        groups = g
    }

    static func isDigit(_ c: UInt16) -> Bool { c >= 48 && c <= 57 }

    static func isLetter(_ c: UInt16) -> Bool {
        if (c >= 65 && c <= 90) || (c >= 97 && c <= 122) || c == 95 { return true }
        if c < 0xB0 { return false }
        if c == 0xB0 || c == 0xB5 { return true }                       // ° µ
        if c == 0xB2 || c == 0xB3 || c == 0xB7 || c == 0xD7 || c == 0xF7 { return false }
        guard let u = Unicode.Scalar(UInt32(c)) else { return false }
        return CharacterSet.letters.contains(u)
    }

    static func isIdentCont(_ c: UInt16) -> Bool {
        isLetter(c) || isDigit(c) || c == 0xB2 || c == 0xB3              // ² ³
    }

    private func str(_ a: Int, _ b: Int) -> String {
        String(decoding: s[a..<b], as: UTF16.self)
    }

    func tokenize() throws -> [Token] {
        var toks: [Token] = []
        var i = 0
        var space = false
        let n = s.count
        let ns = String(decoding: s, as: UTF16.self) as NSString
        let degree = Coordinates.hasDegree(s)

        func push(_ k: Token.Kind, _ text: String, _ a: Int, _ b: Int, num: Double = 0) {
            toks.append(Token(kind: k, text: text, num: num, start: base + a, end: base + b, spaceBefore: space))
            space = false
        }

        while i < n {
            let c = s[i]
            if c == 32 || c == 9 || c == 0xA0 || c == 0x202F || c == 0x2009 {
                space = true
                i += 1
                continue
            }
            if toks.isEmpty || (toks.last?.kind == .op && toks.last?.text == "="), Lexer.isDigit(c) || c == 45 || c == 0x2212 || c == 0x2013,
               let p = Coordinates.plain(ns, i) {
                push(.geo, str(i, p.end), i, p.end, num: p.lat)
                toks[toks.count - 1].lon = p.lon
                i = p.end
                continue
            }
            // N S E W O before the number, or the number itself
            if degree, Lexer.isDigit(c) || [78, 83, 69, 87, 79].contains(c), let a = try Coordinates.one(ns, i) {
                if let p = try Coordinates.both(ns, i, a) {
                    push(.geo, str(i, p.end), i, p.end, num: p.lat)
                    toks[toks.count - 1].lon = p.lon
                    i = p.end
                } else {
                    push(.coord, str(i, a.end), i, a.end, num: a.num)
                    toks[toks.count - 1].axis = a.axis
                    i = a.end
                }
                continue
            }
            // ",99" / ".99" at the start of an operand means 0.99
            let prevAllowsLeadingSep: Bool = {
                guard let p = toks.last else { return true }
                return p.kind == .op || p.kind == .lparen || p.kind == .sep
            }()
            let leadingSep = (c == 44 || c == 46) && i + 1 < n && Lexer.isDigit(s[i + 1]) && prevAllowsLeadingSep
            if Lexer.isDigit(c), let dt = try lexDateTime(i) {
                push(dt.kind, str(i, dt.end), i, dt.end, num: dt.num)
                i = dt.end
                continue
            }
            let glyph = Fractions.read(s, i)
            if Lexer.isDigit(c) || leadingSep || glyph != nil {
                var (v, e) = try glyph ?? lexNumber(i)
                // "2½", "2 ½": a whole number and a fraction.
                if glyph == nil, v == v.rounded(), let f = Fractions.read(s, e < n && s[e] == 32 ? e + 1 : e) { v += f.0; e = f.1 }
                push(.num, str(i, e), i, e, num: v)
                i = e
                // 800x12 → 800 * 12
                if i + 1 < n, s[i] == 120 || s[i] == 88 || s[i] == 0x445, Lexer.isDigit(s[i + 1]) || Fractions.read(s, i + 1) != nil {
                    push(.op, "*", i, i + 1)
                    i += 1
                }
                continue
            }
            if Lexer.isLetter(c) {
                // "л.с.", "к.с.": horsepower
                if c == 0x43B || c == 0x43A, i + 2 < n, s[i + 1] == 46 {
                    let k = s[i + 2] == 32 ? i + 3 : i + 2
                    if k < n, s[k] == 0x441, k + 1 >= n || s[k + 1] == 46 || !Lexer.isIdentCont(s[k + 1]) {
                        let e = k + 1 < n && s[k + 1] == 46 ? k + 2 : k + 1
                        push(.ident, "лс", i, e)
                        i = e
                        continue
                    }
                }
                var j = i + 1
                // An apostrophe between letters stays in the word: "aujourd’hui".
                while j < n && (Lexer.isIdentCont(s[j])
                                || ((s[j] == 0x27 || s[j] == 0x2019) && j + 1 < n && Lexer.isLetter(s[j + 1]))) { j += 1 }
                // "13.39万元" → 万, 元
                if Lexer.hanScales.contains(c), j > i + 1, toks.last?.kind == .num { j = i + 1 }
                // "CNY133888" → CNY, 133888 (unless it is a variable: "usd1 = 5")
                if let d = (i..<j).first(where: { Lexer.isDigit(s[$0]) }), Lexer.glued.contains(str(i, d)), !vars.contains(str(i, j)) {
                    var k = j
                    while k < n && s[k] == 32 { k += 1 }
                    if !(toks.isEmpty && k < n && s[k] == 61) { j = d }
                }
                push(.ident, str(i, j), i, j)
                i = j
                continue
            }
            let ch = Character(Unicode.Scalar(UInt32(c)) ?? "?")
            switch ch {
            case _ where (ch == "$" || ch == "¥") && toks.last?.kind == .ident && toks.last?.end == base + i && Lexer.signs[toks.last!.text.uppercased() + String(ch)] != nil:
                toks[toks.count - 1].text = Lexer.signs[toks.last!.text.uppercased() + String(ch)]!
                toks[toks.count - 1].end += 1
                i += 1
            case "$", "€", "£", "₴", "¥", "₿", "√", "℃", "℉":
                push(.ident, String(ch), i, i + 1); i += 1
            // Inches and feet right after a number (1/8", 5' 10") or as the target of a conversion ("in ″", "-> ′").
            // (A `where` on a case with several patterns would check only the last one.)
            case "\"", "″", "'", "′":
                guard Lexer.unitSignAllowed(toks, base + i) else { throw CalcError(tr("unknownChar", String(ch))) }
                push(.ident, ch == "″" ? "\"" : (ch == "′" ? "'" : String(ch)), i, i + 1); i += 1
            case "(", "[":
                push(.lparen, "(", i, i + 1); i += 1
            case ")", "]":
                push(.rparen, ")", i, i + 1); i += 1
            case ";", ",":
                push(.sep, ",", i, i + 1); i += 1
            case "-", "−", "–":
                if i + 1 < n && s[i + 1] == 62 {
                    push(.op, "->", i, i + 2); i += 2
                } else {
                    push(.op, "-", i, i + 1); i += 1
                }
            case "*":
                if i + 1 < n && s[i + 1] == 42 {
                    push(.op, "^", i, i + 2); i += 2
                } else {
                    push(.op, "*", i, i + 1); i += 1
                }
            case "×", "·", "∙":
                push(.op, "*", i, i + 1); i += 1
            case "÷", "⁄", "∕":
                push(.op, "/", i, i + 1); i += 1
            case "→":
                push(.op, "->", i, i + 1); i += 1
            case "+", "/", "^", "%", "!", "=":
                push(.op, String(ch), i, i + 1); i += 1
            default:
                throw CalcError(tr("unknownChar", String(ch)))
            }
        }
        toks.append(Token(kind: .eof, text: "", start: base + n, end: base + n, spaceBefore: space))
        return toks
    }

    /// An inch or foot sign is a unit right after a number or after a conversion word ("in", "в", "->").
    static func unitSignAllowed(_ toks: [Token], _ at: Int) -> Bool {
        guard let p = toks.last else { return false }
        if p.kind == .num { return p.end == at }
        return (p.kind == .ident && Parser.convWords.contains(p.text.lowercased())) || (p.kind == .op && p.text == "->")
    }

    private func digitValue(_ c: UInt16, _ radix: Int) -> Int? {
        var v = -1
        if c >= 48 && c <= 57 { v = Int(c) - 48 }
        else if c >= 97 && c <= 102 { v = Int(c) - 87 }
        else if c >= 65 && c <= 70 { v = Int(c) - 55 }
        return (v >= 0 && v < radix) ? v : nil
    }

    private func ascii(_ c: UInt16) -> Character {
        Character(Unicode.Scalar(UInt8(truncatingIfNeeded: c)))
    }

    /// Reads 1...maxLen digits at i; returns value and end index.
    private func digits(_ i: Int, _ minLen: Int, _ maxLen: Int) -> (Int, Int)? {
        var j = i
        var v = 0
        while j < s.count && j - i < maxLen && Lexer.isDigit(s[j]) {
            v = v * 10 + Int(s[j]) - 48
            j += 1
        }
        if j - i < minLen || (j < s.count && Lexer.isDigit(s[j])) { return nil }
        return (v, j)
    }

    private func at(_ j: Int) -> UInt16 { j < s.count ? s[j] : 0 }

    /// 23:30, 23:30:15, 12.12.2026, 2026-12-12, 12/31/2026 (US order).
    private func lexDateTime(_ i: Int) throws -> (kind: Token.Kind, num: Double, end: Int)? {
        // clock
        if let (h, e1) = digits(i, 1, 3), at(e1) == 58, let (mi, e2) = digits(e1 + 1, 2, 2) {
            var sec = 0
            var end = e2
            if at(e2) == 58, let (se, e3) = digits(e2 + 1, 2, 2) { sec = se; end = e3 }
            if at(end) != 58 && mi < 60 && sec < 60 {
                return (.clock, Double(h * 3600 + mi * 60 + sec), end)
            }
        }
        // 12.12.2026
        if let (d, e1) = digits(i, 1, 2), at(e1) == 46, let (m, e2) = digits(e1 + 1, 1, 2), at(e2) == 46,
           let (y, e3) = digits(e2 + 1, 4, 4), at(e3) != 46 {
            guard DT.valid(y, m, d) else { throw CalcError(tr("badDate")) }
            return (.date, Double(DT.daysFromCivil(y, m, d)), e3)
        }
        // 2026-12-12
        if let (y, e1) = digits(i, 4, 4), at(e1) == 45, let (m, e2) = digits(e1 + 1, 1, 2), at(e2) == 45,
           let (d, e3) = digits(e2 + 1, 1, 2), DT.valid(y, m, d) {
            return (.date, Double(DT.daysFromCivil(y, m, d)), e3)
        }
        // 12/31/2026
        if let (m, e1) = digits(i, 1, 2), at(e1) == 47, let (d, e2) = digits(e1 + 1, 1, 2), at(e2) == 47,
           let (y, e3) = digits(e2 + 1, 4, 4), DT.valid(y, m, d) {
            return (.date, Double(DT.daysFromCivil(y, m, d)), e3)
        }
        return nil
    }

    private func lexNumber(_ start: Int) throws -> (Double, Int) {
        let n = s.count
        var i = start

        // 0xFF, 0b1010, 0o17
        if s[i] == 48 && i + 2 < n {
            let p = s[i + 1]
            var radix = 0
            if p == 120 || p == 88 { radix = 16 }
            else if p == 98 || p == 66 { radix = 2 }
            else if p == 111 || p == 79 { radix = 8 }
            if radix > 0 {
                var j = i + 2
                while j < n, digitValue(s[j], radix) != nil { j += 1 }
                if j > i + 2, let v = UInt64(str(i + 2, j), radix: radix) {
                    return (Double(v), j)
                }
            }
        }

        // Leading zero means a fraction: 0123 → 0.123, 007 → 0.07 (not when a separator follows: 01.5, 01,5).
        if s[i] == 48 && i + 1 < n && Lexer.isDigit(s[i + 1]) {
            var j = i + 1
            while j < n && Lexer.isDigit(s[j]) { j += 1 }
            let sepFollows = j + 1 < n && (s[j] == 44 || s[j] == 46 || s[j] == 39) && Lexer.isDigit(s[j + 1])
            if !sepFollows, let v = Double("0." + str(i + 1, j)) { return (v, j) }
        }

        // Collect digit groups and the separators between them.
        // Understands 300,000.00 · 300 000,00 · 30000,00 · 1.234.567 · 1'000 regardless of settings.
        var groupsArr: [String] = []
        var seps: [UInt16] = []
        var ends: [Int] = []          // end index after each group
        func readDigits() -> String {
            var g = ""
            while i < n && Lexer.isDigit(s[i]) { g.append(ascii(s[i])); i += 1 }
            return g
        }
        groupsArr.append(readDigits())
        ends.append(i)
        while i + 1 < n {
            let c = s[i]
            let last = groupsArr[groupsArr.count - 1]
            if c == 44 || c == 46 || c == 39 {                      // , . '
                guard Lexer.isDigit(s[i + 1]) else { break }
                i += 1
                seps.append(c)
                groupsArr.append(readDigits())
                ends.append(i)
            } else if c == 32 || c == 0xA0 || c == 0x202F {          // space grouping: "300 000"
                guard i + 3 < n,
                      Lexer.isDigit(s[i + 1]), Lexer.isDigit(s[i + 2]), Lexer.isDigit(s[i + 3]),
                      i + 4 >= n || !Lexer.isDigit(s[i + 4]),
                      last.count >= 1 && last.count <= 3,
                      !seps.contains(where: { $0 == 44 || $0 == 46 }) || seps.allSatisfy({ $0 == 32 }) else { break }
                i += 1
                seps.append(32)
                groupsArr.append(readDigits())
                ends.append(i)
            } else {
                break
            }
        }

        // Interpret the longest valid prefix.
        var digits = ""
        var chosen = 0
        for k in stride(from: groupsArr.count, through: 1, by: -1) {
            if let d = interpretNumber(Array(groupsArr[0..<k]), Array(seps[0..<(k - 1)])) {
                digits = d
                chosen = k
                break
            }
        }
        guard chosen > 0 else { throw CalcError(tr("badNumber")) }
        i = ends[chosen - 1]

        // Exponent: 1e6, 2.5E-3
        if i < n, s[i] == 101 || s[i] == 69 {
            var j = i + 1
            if j < n, s[j] == 43 || s[j] == 45 { j += 1 }
            if j < n, Lexer.isDigit(s[j]) {
                var k = j
                while k < n && Lexer.isDigit(s[k]) { k += 1 }
                if k >= n || !Lexer.isLetter(s[k]) {
                    digits += "e" + str(i + 1, k)
                    i = k
                }
            }
        }

        guard let v = Double(digits) else { throw CalcError(tr("badNumber")) }
        return (v, i)
    }

    /// Turns groups/separators into a plain "1234.5" string, or nil if the combination is invalid.
    private func interpretNumber(_ g: [String], _ seps: [UInt16]) -> String? {
        if seps.isEmpty { return g[0].isEmpty ? nil : g[0] }
        let punct = seps.enumerated().filter { $0.element == 44 || $0.element == 46 }
        var decimalIndex: Int? = nil      // index into seps
        let kinds = Set(punct.map { $0.element })
        if kinds.count == 2 {
            guard let lastP = punct.last else { return nil }
            decimalIndex = lastP.offset
            if punct.filter({ $0.element == lastP.element }).count > 1 { return nil }
        } else if punct.count == 1 {
            let p = punct[0]
            let after = g[p.offset + 1]
            let before = g[p.offset]
            let couldGroup = after.count == 3 && before.count >= 1 && before.count <= 3
            if couldGroup && p.element != decimal && p.offset == seps.count - 1 {
                decimalIndex = nil        // 1,500 in "." mode → 1500
            } else {
                decimalIndex = p.offset   // 30000,00 / 1.5 / 1,500 in "," mode
            }
        }
        if let d = decimalIndex, d != seps.count - 1 { return nil }  // decimal must be last
        // Validate grouping: first group 1-3 digits, following groups exactly 3.
        let lastGroupIdx = decimalIndex ?? seps.count
        if lastGroupIdx > 0 {
            guard g[0].count >= 1 && g[0].count <= 3 else { return nil }
            for k in 1...lastGroupIdx where g[k].count != 3 { return nil }
        }
        var out = g[0...lastGroupIdx].joined()
        if let d = decimalIndex {
            if out.isEmpty { out = "0" }
            out += "." + g[d + 1]
        }
        return out.isEmpty ? nil : out
    }
}

/// Typing helpers shared by the editors.
public enum Typing {
    private static let leadingZero = try! NSRegularExpression(
        pattern: #"(?:^|[^\p{L}\d_.,:'/])(0)\d+$"#)
    private static let isoDate = try! NSRegularExpression(pattern: #"\d{4}-0\d*$"#)

    /// Where to put a decimal separator when a number like "0123" is finished
    /// (the user typed a space, an operator or Enter right after it): "333-0123" → 4, giving "333-0.123".
    /// Returns a UTF-16 offset in `before` (text of the line up to the caret), or nil.
    public static func leadingZeroFix(_ before: String) -> Int? {
        let r = NSRange(location: 0, length: (before as NSString).length)
        guard let m = leadingZero.firstMatch(in: before, range: r),
              isoDate.firstMatch(in: before, range: r) == nil else { return nil }
        return m.range(at: 1).location + 1
    }

    /// Characters that finish a number and trigger `leadingZeroFix` ("/", ".", ":" do not: dates and times).
    public static func finishesNumber(_ c: Character) -> Bool {
        " +-−*×÷·^%=);\n\t".contains(c)
    }
}
