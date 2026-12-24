import Foundation

/// What "Share" sends: "1250 * 3 = 3,750" or just "3,750".
public struct LastAnswer: Equatable {
    public let full: String
    public let result: String
}

/// Sum of the result column (or of the selected rows) for the status line. Keep in sync with Engine.total in engine.js.
public struct ColumnTotal: Equatable {
    /// How many results there are.
    public let count: Int
    /// "419,806.05", or why the rows cannot be added.
    public let text: String
    /// The sum to copy, without thousands separators; nil when there is an error.
    public let number: String?
}

extension Engine {
    /// A bare number: the unit is dropped. Dates, times, percents, failed lines and different units are an error.
    /// `rows`: only these lines. Lines that are totals themselves are skipped.
    public func total(lines: [String], results: [LineResult], rows: Range<Int>? = nil) -> ColumnTotal? {
        var sum = 0.0, count = 0
        var bad: String?, unit: String?
        for k in rows ?? 0..<results.count where k < results.count && k < lines.count && !Engine.isTotalLine(lines[k]) {
            guard let v = results[k].value else {
                // Plain notes are not an error, a failed calculation is (it shows "?").
                if results[k].error != nil, lines[k].contains(where: { $0.isNumber }) {
                    count += 1
                    bad = bad ?? tr("totalBad", short(lines[k]))
                }
                continue
            }
            count += 1
            guard v.kind == .plain, !v.isPercent, !v.isHMS, v.num.isFinite else {
                bad = bad ?? tr("totalBad", results[k].display ?? short(lines[k]))
                continue
            }
            if let u = v.unit?.id {
                if unit != nil, unit != u { bad = bad ?? tr("totalUnits", unit!, u) }
                unit = unit ?? u
            }
            sum += v.num
        }
        guard count > 0 else { return nil }
        if let b = bad { return ColumnTotal(count: count, text: b, number: nil) }
        let s = number(sum, decimals: settings.decimals)
        return ColumnTotal(count: count, text: s, number: groupSep.isEmpty ? s : s.replacingOccurrences(of: groupSep, with: ""))
    }

    /// The last line of the sheet that has a result, for "Share". Keep in sync with Engine.lastAnswer in engine.js.
    public func lastAnswer(lines: [String], results: [LineResult]) -> LastAnswer? {
        for k in stride(from: min(lines.count, results.count) - 1, through: 0, by: -1) {
            let t = lines[k].trimmingCharacters(in: .whitespaces)
            if let d = results[k].display, !t.isEmpty, !t.hasPrefix("#") {
                return LastAnswer(full: "\(Examples.expression(ofLine: t)) = \(d)", result: d)
            }
        }
        return nil
    }

    /// The rows as one editable expression: "100*3", "20/4" → "(100*3 + 20/4)".
    /// A row that needs other lines (variables, prev, total) gives its result instead.
    /// nil when a row is not a number (the same rows `total` complains about).
    public func expression(lines: [String], results: [LineResult], rows: Range<Int>) -> String? {
        var out: [String] = []
        for k in rows where k < results.count && k < lines.count && !Engine.isTotalLine(lines[k]) {
            guard let v = results[k].value else {
                if results[k].error != nil, lines[k].contains(where: { $0.isNumber }) { return nil }
                continue
            }
            guard v.kind == .plain, !v.isPercent, !v.isHMS, v.num.isFinite else { return nil }
            out.append(sourceText(lines[k], v) ?? plainText(v))
        }
        guard !out.isEmpty else { return nil }
        if out.count == 1 { return out[0] }
        return "(" + out.map { Engine.isSimple($0) ? $0 : "(\($0))" }.joined(separator: " + ") + ")"
    }

    /// What was typed on the line, if it means the same on its own.
    private func sourceText(_ line: String, _ v: Value) -> String? {
        let s = Engine.body(line)
        var tries = [s]
        if let a = s.firstIndex(of: "="), let b = s.lastIndex(of: "=") {
            tries = [String(s[..<b]), String(s[s.index(after: a)...])]   // "14*5 = 70", "price = 1250"
        }
        for t in tries.map({ $0.trimmingCharacters(in: .whitespaces) }) where !t.isEmpty {
            let words = t.lowercased().split { !$0.isLetter }.map(String.init)
            if words.contains(where: { Parser.prevWords.contains($0) || Parser.sumWords.contains($0) || Parser.avgWords.contains($0) }) { continue }
            guard let r = evaluate("(\(t))").value, r.kind == .plain, !r.isPercent, r.unit?.id == v.unit?.id else { continue }
            // Exchange rates may have moved since the line was calculated.
            if v.unit?.dim == .currency || Swift.abs(r.num - v.num) <= 1e-9 * max(1, Swift.abs(v.num)) { return t }
        }
        return nil
    }

    /// Nothing that could mix with the neighbours in a sum: "9898", "100*3", "25 USD".
    static func isSimple(_ s: String) -> Bool {
        s.range(of: #"^[\d.,*/^×÷()½⅓⅔¼¾⅛⅜⅝⅞ ]*\d?[\d½⅓⅔¼¾⅛⅜⅝⅞)]( ?[$€₴£¥″′]| (?!in$)\p{L}+)?$"#, options: .regularExpression) != nil
    }

    /// The line without its comment and label.
    private static func body(_ line: String) -> String {
        var s = line
        if let c = s.range(of: "//") { s = String(s[..<c.lowerBound]) }
        if let r = s.range(of: #"^[^:=(]*\p{L}[^:=(]*:"#, options: .regularExpression) { s = String(s[r.upperBound...]) }
        return s.trimmingCharacters(in: .whitespaces)
    }

    /// "total", "Bills: итого", "total in usd": already a sum of the lines above.
    static func isTotalLine(_ line: String) -> Bool {
        let s = body(line).lowercased()
        let word = String(s.prefix { $0.isLetter })
        guard Parser.sumWords.contains(word) || Parser.avgWords.contains(word) else { return false }
        let next = s.dropFirst(word.count).first { $0 != " " }
        return next != "(" && next != "="
    }

    private func short(_ line: String) -> String {
        let s = Engine.body(line)
        return s.count > 24 ? s.prefix(23) + "…" : s
    }

    /// No thousands separators and up to 12 digits, so the pasted numbers are exact.
    private func plainText(_ v: Value) -> String {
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
}
