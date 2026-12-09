import UIKit
import ExoCalcCore

/// Hints shown in the key bar while typing:
/// - a word being typed → its completions (units, currencies, functions, variables);
/// - after "in" / "в" / "у" / "en" → units of the same kind as the left part;
/// - after a number → units used on the sheet lately, then the usual ones.
struct Suggestions {
    var items: [String] = []
    /// Characters before the caret that a picked item replaces (the typed part of a word).
    var replace = 0
    /// Picked items go in as a unit after a number (with a space, "%" without).
    var asUnit = false

    static let none = Suggestions()
}

extension CalcTextView {
    private static let convWords: Set<String> = ["in", "to", "as", "into", "в", "во", "у", "en"]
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
            var c = model.engine.completions(for: word)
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
            for cand in recentUnits() + AltKeys.groups.flatMap(\.all) {
                guard let cu = reg.lookup(cand), cu.dim == u.dim, cu.id != u.id else { continue }
                if !out.contains(where: { reg.lookup($0)?.id == cu.id }) { out.append(cand) }
            }
            return out.isEmpty ? .none : Suggestions(items: Array(out.prefix(24)))
        }

        // Right after a number: "250" or "250 ".
        let t = before.hasSuffix(" ") ? String(before.dropLast()) : before
        if let last = t.last, last.isNumber {
            var out: [String] = []
            for u in recentUnits() + CalcTextView.defaultUnits where !out.contains(u) { out.append(u) }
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
