import Foundation

/// Sum of the result column (or of the selected rows) for the status line. Keep in sync with Engine.total in engine.js.
public struct ColumnTotal: Equatable {
    /// How many results were added.
    public let count: Int
    /// "419,806.05 USD"; kinds that do not add up stay apart: "50 USD + 5 km".
    public let text: String
    /// The same results as one expression to paste into a calculation: "(9898 + 56553 + 0.05 USD)".
    public let expression: String
}

extension Engine {
    /// `rows`: only these lines. Skips percents, dates, clock times and lines that are totals themselves.
    public func total(lines: [String], results: [LineResult], rows: Range<Int>? = nil) -> ColumnTotal? {
        var vals: [Value] = []
        for k in rows ?? 0..<results.count where k < results.count && k < lines.count {
            guard let v = results[k].value, v.kind == .plain, !v.isPercent, v.num.isFinite, !Engine.isTotalLine(lines[k]) else { continue }
            var c = Value(v.num, unit: v.unit, format: v.format == .hms ? .hms : .dec)
            c.showSec = v.showSec
            vals.append(c)
        }
        guard !vals.isEmpty else { return nil }

        var groups: [Value] = []
        for v in vals {
            var merged = false
            for g in groups.indices {
                if let s = merge(groups[g], v) { groups[g] = s; merged = true; break }
            }
            if !merged { groups.append(v) }
        }
        // Like "total": a bare number takes the unit, when there is only one kind of unit.
        if groups.count == 2, let p = groups.firstIndex(where: { $0.isPlainNumber }), !groups[1 - p].isHMS {
            var u = groups[1 - p]
            u.num += groups[p].num
            groups = [u]
        }
        let text = Engine.joined(groups.map { (try? format($0)) ?? "—" })
        let expr = Engine.joined(vals.map(plainText))
        return ColumnTotal(count: vals.count, text: text, expression: vals.count > 1 ? "(\(expr))" : expr)
    }

    private func merge(_ a: Value, _ b: Value) -> Value? {
        var r = a
        if a.isHMS != b.isHMS {
            // 1:30 + 20 min: counted in the unit.
            guard let au = a.unit, let bu = b.unit, au.dim == bu.dim else { return nil }
            let (h, u) = a.isHMS ? (a, b) : (b, a)
            guard let n = try? registry.convert(h.num, h.unit!, u.unit!) else { return nil }
            r = u
            r.num += n
            return r
        }
        switch (a.unit, b.unit) {
        case (nil, nil): r.num += b.num
        case (.some(let ua), .some(let ub)):
            guard ua.dim == ub.dim, let n = try? registry.convert(b.num, ub, ua) else { return nil }
            r.num += n
            r.showSec = a.showSec || b.showSec
        default: return nil
        }
        return r
    }

    /// "total", "Bills: итого", "total in usd": already a sum of the lines above.
    static func isTotalLine(_ line: String) -> Bool {
        var s = line
        if let c = s.range(of: "//") { s = String(s[..<c.lowerBound]) }
        if let c = s.range(of: ":", options: .backwards) { s = String(s[c.upperBound...]) }
        s = s.trimmingCharacters(in: .whitespaces).lowercased()
        let word = String(s.prefix { $0.isLetter })
        guard Parser.sumWords.contains(word) || Parser.avgWords.contains(word) else { return false }
        let next = s.dropFirst(word.count).first { $0 != " " }
        return next != "(" && next != "="
    }

    /// No thousands separators and up to 12 digits, so the pasted numbers are exact.
    private func plainText(_ v: Value) -> String {
        if v.isHMS { return (try? format(v)) ?? "0" }
        var n = String(Double(String(format: "%.12g", v.num)) ?? v.num)
        if n.hasSuffix(".0") { n.removeLast(2) }
        if settings.decimalSeparator == "," { n = n.replacingOccurrences(of: ".", with: ",") }
        guard let u = v.unit else { return n }
        switch u.id {
        case "in": return n + "″"
        case "ft": return n + "′"
        case "°": return n + "°"
        default: return n + " " + u.id
        }
    }

    private static func joined(_ parts: [String]) -> String {
        var out = parts[0]
        for p in parts.dropFirst() { out += p.hasPrefix("-") ? " - " + p.dropFirst() : " + " + p }
        return out
    }
}
