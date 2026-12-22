import UIKit
import ExoCalcCore

/// Hints shown in the key bar while typing:
/// - a word being typed → its completions (units, currencies, functions, variables);
/// - after "in" / "в" / "у" / "en" → units of the same kind as the left part;
/// - after a number → units used on the sheet lately, then the usual ones.
/// What the user writes most (`HintMemory`) comes first everywhere.
struct Suggestions {
    var items: [String] = []
    /// Characters before the caret that a picked item replaces (the typed part of a word).
    var replace = 0
    /// Picked items go in as a unit after a number (with a space, "%" without).
    var asUnit = false

    static let none = Suggestions()
}

extension CalcTextView {
    static let convWords: Set<String> = ["in", "to", "as", "into", "в", "во", "у", "en"]
    private static let defaultUnits = ["USD", "EUR", "UAH", "km", "kg", "h", "min", "%"]

    func computeSuggestions() -> Suggestions {
        guard let model = model, selectedRange.length == 0, markedTextRange == nil else { return .none }
        let ns = text as NSString
        let caret = selectedRange.location
        let lr = ns.lineRange(for: NSRange(location: caret, length: 0))
        let before = ns.substring(with: NSRange(location: lr.location, length: caret - lr.location))
        let trimmed = before.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, !trimmed.hasPrefix("#"), !trimmed.hasPrefix("//") else { return .none }
        let lineIdx = ns.substring(to: lr.location).filter { $0 == "\n" }.count
        let prev = Array(lines.prefix(lineIdx))

        // The word being typed and what stands before it.
        var word = ""
        for ch in before.reversed() {
            if ch.isLetter || ch == "°" || ch == "µ" || ch == "²" || ch == "³" || ch == "/" && !word.isEmpty { word.insert(ch, at: word.startIndex) } else { break }
        }
        if word.hasPrefix("/") { word.removeFirst() }
        let head = String(before.dropLast(word.count))
        let headWords = head.split(separator: " ")
        let afterConv = headWords.last.map { CalcTextView.convWords.contains($0.lowercased()) && head.hasSuffix(" ") } ?? false
        let left = afterConv ? headWords.dropLast().joined(separator: " ") : ""
        let leftDim = afterConv ? dim(of: left, prev: prev, model: model) : nil

        if !word.isEmpty && !(word.first?.isNumber ?? false) {
            // One chip per unit, in the form that fits the number before it ("5 дю" → дюймов).
            var c = model.engine.hintWords(for: word, after: head, weight: HintMemory.weight)
            if let d = leftDim {
                let same = c.filter { model.engine.registry.lookup($0)?.dim == d }
                if !same.isEmpty { c = same }
            }
            c.removeAll { $0.lowercased() == word.lowercased() }
            return c.isEmpty ? .none : Suggestions(items: Array(c.prefix(12)), replace: (word as NSString).length)
        }
        guard word.isEmpty else { return .none }

        if afterConv {
            guard let lv = leftValue(left, prev: prev, model: model) else { return .none }
            guard let u = lv.unit else { return Suggestions(items: ["hex", "bin", "oct", "sci"]) }
            let reg = model.engine.registry
            var out: [String] = []
            let learned = HintMemory.top("t:\(u.id)>") + HintMemory.top("d:\(u.dim.rawValue)>")
            for cand in learned + recentUnits() + AltKeys.groups.flatMap(\.all) {
                guard let cu = reg.lookup(cand), cu.dim == u.dim, cu.id != u.id else { continue }
                if !out.contains(where: { reg.lookup($0)?.id == cu.id }) { out.append(cand) }
            }
            return out.isEmpty ? .none : Suggestions(items: Array(out.prefix(24)))
        }

        // Right after a number: "250" or "250 ".
        let t = before.hasSuffix(" ") ? String(before.dropLast()) : before
        if let last = t.last, last.isNumber {
            let reg = model.engine.registry
            var out: [String] = []
            for u in HintMemory.top("u:") + recentUnits() + CalcTextView.defaultUnits {
                let id = reg.lookup(u)?.id
                if !out.contains(where: { $0 == u || (id != nil && reg.lookup($0)?.id == id) }) { out.append(u) }
            }
            return Suggestions(items: Array(out.prefix(10)), asUnit: true)
        }
        return .none
    }

    private func leftValue(_ left: String, prev: [String], model: CalcModel) -> Value? {
        guard !left.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        return model.engine.evaluate(lines: prev + [left]).last?.value
    }

    private func dim(of left: String, prev: [String], model: CalcModel) -> UnitDim? {
        leftValue(left, prev: prev, model: model)?.unit?.dim
    }

    /// Units written on the sheet, the latest first.
    func recentUnits() -> [String] {
        var out: [String] = []
        for (line, r) in zip(lines, results).reversed() {
            let u = Array(line.utf16)
            for h in r.highlights.reversed() where h.kind == .unit && h.start < h.end && h.end <= u.count {
                var w = String(decoding: u[h.start..<h.end], as: UTF16.self)
                // Currencies go by code: "долларов" → USD.
                if let cu = model?.engine.registry.lookup(w), cu.dim == .currency { w = cu.id }
                guard !w.contains(where: { $0.isNumber }), !out.contains(w) else { continue }
                out.append(w)
                if out.count >= 6 { return out }
            }
        }
        return out
    }

    /// Enter on a line: its units go to `HintMemory` — those before "in" as units after a number,
    /// those after it as what this unit (and its kind) is converted to.
    func learnHints(line: String, result r: LineResult) {
        guard let reg = model?.engine.registry, r.display != nil else { return }
        let u = Array(line.utf16)
        let hs = r.highlights.filter { $0.start < $0.end && $0.end <= u.count }
        func text(_ h: Highlight) -> String { String(decoding: u[h.start..<h.end], as: UTF16.self) }
        let conv = hs.first { $0.kind == .keyword && CalcTextView.convWords.contains(text($0).split(separator: " ").first.map { $0.lowercased() } ?? "") }
        var keys: [String] = []
        var from: CalcUnit?
        for h in hs where h.kind == .unit {
            var w = text(h)
            guard !w.contains(where: { $0.isNumber }), let cu = reg.lookup(w) else { continue }
            if cu.dim == .currency { w = cu.id }
            if let c = conv, h.start > c.start {
                if let f = from, f.id != cu.id { keys += ["t:\(f.id)>\(w)", "d:\(f.dim.rawValue)>\(w)"] }
            } else {
                keys.append("u:\(w)")
                if from == nil { from = cu }
            }
        }
        HintMemory.learn(keys)
    }

    /// A tapped hint goes into the sheet.
    func pickSuggestion(_ item: String, _ s: Suggestions) {
        if s.replace > 0 {
            let sel = selectedRange
            selectedRange = NSRange(location: sel.location - s.replace, length: s.replace)
        }
        if s.asUnit {
            insert(AltKeys.symbols.contains(item) || item == "%" ? item : " " + item)
        } else if s.replace > 0 {
            insertText(item)
            afterExternalChange()
        } else {
            insert(" " + item)
        }
    }
}

/// Row of hint chips in the key bar.
final class SuggestRow: UIScrollView {
    private let stack = UIStackView()
    var onPick: ((String) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        showsHorizontalScrollIndicator = false
        stack.axis = .horizontal
        stack.spacing = 5
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: contentLayoutGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: contentLayoutGuide.trailingAnchor),
            stack.topAnchor.constraint(equalTo: contentLayoutGuide.topAnchor),
            stack.bottomAnchor.constraint(equalTo: contentLayoutGuide.bottomAnchor),
            stack.heightAnchor.constraint(equalTo: frameLayoutGuide.heightAnchor),
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    private(set) var items: [String] = []

    func show(_ list: [String]) {
        guard list != items else { return }
        items = list
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for it in list {
            var cfg = UIButton.Configuration.filled()
            cfg.title = it
            cfg.cornerStyle = .capsule
            cfg.baseBackgroundColor = UIColor(white: 1, alpha: 0.17)
            cfg.baseForegroundColor = KeyKind.of(it) == .plain ? Theme.unit : KeyKind.of(it).foreground
            cfg.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 11, bottom: 4, trailing: 11)
            cfg.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { a in
                var a = a
                a.font = UIFont.monospacedSystemFont(ofSize: 16, weight: .medium)
                return a
            }
            let b = UIButton(configuration: cfg, primaryAction: UIAction { [weak self] _ in
                UIDevice.current.playInputClick()
                self?.onPick?(it)
            })
            stack.addArrangedSubview(b)
        }
        contentOffset = .zero
    }
}

/// What the user writes most, kept between launches: units after a number ("u:mm"), and what a unit
/// and its kind are converted to ("t:bbl>l", "d:volume>l"). Older use fades a little with each new line.
enum HintMemory {
    private static let key = "hintUse"
    private static var use: [String: Double] = UserDefaults.standard.dictionary(forKey: key) as? [String: Double] ?? [:]

    static func learn(_ keys: [String]) {
        guard !keys.isEmpty else { return }
        for (k, v) in use { use[k] = v * 0.97 }
        for k in Set(keys) { use[k, default: 0] += 1 }
        use = use.filter { $0.value > 0.05 }
        if use.count > 300 {
            use = Dictionary(uniqueKeysWithValues: use.sorted { $0.value > $1.value }.prefix(300).map { ($0.key, $0.value) })
        }
        UserDefaults.standard.set(use, forKey: key)
    }

    /// What is stored under `prefix`, the most used first.
    static func top(_ prefix: String) -> [String] {
        use.filter { $0.key.hasPrefix(prefix) }
            .sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }
            .map { String($0.key.dropFirst(prefix.count)) }
    }

    /// How much a word is written (as a unit after a number or as a conversion target).
    static func weight(_ w: String) -> Double {
        use.reduce(0) { $0 + ($1.key.hasSuffix(":" + w) || $1.key.hasSuffix(">" + w) ? $1.value : 0) }
    }
}
