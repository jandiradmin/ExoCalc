import UIKit
import ExoCalcCore

/// One key per kind of unit: the most used one on the key, the rest behind a long press.
/// Every unit lives in exactly one group, so nothing repeats on the keypad.
struct UnitGroup {
    let name: String      // Strings key of the caption over the key
    let main: String
    let rest: [String]
    var all: [String] { [main] + rest }
}

/// Extra keys behind a long press, grouped by meaning (like accents on the system keyboard).
enum AltKeys {
    static let money = UnitGroup(name: "kgMoney", main: "USD", rest: ["EUR", "UAH", "GBP", "PLN", "CHF", "CAD", "AUD", "CZK", "RON", "MDL", "SEK", "DKK", "NOK", "MXN", "JPY", "CNY"])
    static let crypto = UnitGroup(name: "kgCrypto", main: "BTC", rest: ["ETH", "USDT", "SOL", "TON", "DOGE"])
    static let length = UnitGroup(name: "kgLength", main: "mm", rest: ["cm", "m", "km", "inch", "ft", "yd", "mi"])
    static let mass = UnitGroup(name: "kgMass", main: "kg", rest: ["g", "t", "lb", "oz"])
    static let volume = UnitGroup(name: "kgVolume", main: "l", rest: ["ml", "m³", "gal", "qt", "pt", "cup"])
    static let time = UnitGroup(name: "kgTime", main: "h", rest: ["min", "s", "day", "week", "month", "year"])
    static let speed = UnitGroup(name: "kgSpeed", main: "km/h", rest: ["m/s", "mph", "kn"])
    static let temp = UnitGroup(name: "kgTemp", main: "°C", rest: ["°F", "K"])
    static let area = UnitGroup(name: "kgArea", main: "m²", rest: ["km²", "ha", "acre", "ft²"])
    /// Inch fractions: "2 3/4″", "10 mm in in 1/16" (answer like a tape measure).
    static let frac = UnitGroup(name: "kgFrac", main: "1/16", rest: ["1/8", "1/4", "3/8", "1/2", "5/8", "3/4", "7/8", "1/32", "″", "′"])
    static let other = UnitGroup(name: "kgOther", main: "l/100km", rest: ["mpg", "km/l", "kWh", "kcal", "hp", "kW", "bar", "psi", "GB", "MB", "KB", "TB", "Mb", "bit"])

    static let groups = [money, crypto, length, mass, volume, time, speed, temp, area, frac, other]

    static func group(_ main: String) -> UnitGroup? { groups.first { $0.main == main } }

    /// Signs written without a space before them.
    static let symbols: Set<String> = ["$", "€", "₴", "£", "¥", "″", "′"]
    /// Every unit or code on the keys.
    static let units: Set<String> = Set(groups.flatMap { $0.all })

    /// Alternatives for a key. `bar`: the key row over the text keyboard, where every sign has its own key.
    static func of(_ k: String, sep: String, bar: Bool = false) -> [String] {
        if let g = group(k) { return g.all }   // the key itself first, selected
        switch k {
        case "0": return ["00", "000"]
        case "÷": return bar ? [] : [":"]
        case "×": return bar ? [] : ["^", "√"]
        case "+": return bar ? [] : ["="]
        case "^": return ["√"]
        case "in", "в", "у", "en": return [atWord, ofWord]
        default: return []
        }
    }

    /// Small caption over a key: the group name, or what hides behind it.
    static func caption(_ k: String, options: [String]) -> String {
        if let g = group(k) { return tr(g.name) }
        return options.joined(separator: " ")
    }

    /// "100 km in mi": the conversion word of the current language.
    static var convWord: String {
        switch L10n.lang {
        case .ru: return "в"
        case .uk: return "у"
        case .en: return "in"
        default: return "en"
        }
    }
    /// "20% of 1500": the percent word of the current language.
    static var ofWord: String {
        switch L10n.lang {
        case .ru: return "от"
        case .uk: return "від"
        case .en: return "of"
        default: return "de"
        }
    }
    /// Pipe diameter for flow speed ("1500 m3/h in m/s at 500 mm").
    static var atWord: String { L10n.lang == .ru || L10n.lang == .uk ? "при" : "at" }

    /// Text a key puts into the sheet.
    static func text(_ k: String) -> String {
        switch k {
        case "÷": return " / "
        case "×": return " * "
        case "−": return " - "
        case "+": return " + "
        case "=": return " = "
        case "#": return "# "
        case "␣": return " "
        case "of", "от", "від", "de", "at", "при", "in", "в", "у", "en": return " \(k) "
        default:
            if units.contains(k) && !symbols.contains(k) { return " " + k }
            return k
        }
    }
}

/// Column of alternatives over a held key (several columns when long): the first one sits
/// right above the finger, sliding up picks the next; release inserts it.
final class AltPopup: UIView {
    let options: [String]
    private var labels: [UILabel] = []
    private(set) var selected = 0
    private let cellW: CGFloat
    private let cellH: CGFloat
    private let rows: Int
    private let cols: Int
    private let selection = UISelectionFeedbackGenerator()

    static let maxRows = 6

    init(options: [String], cellWidth: CGFloat, cellHeight: CGFloat) {
        self.options = options
        cellW = cellWidth
        cellH = cellHeight
        cols = (options.count + AltPopup.maxRows - 1) / AltPopup.maxRows
        rows = (options.count + cols - 1) / cols
        super.init(frame: CGRect(x: 0, y: 0, width: cellWidth * CGFloat(cols) + 8, height: cellHeight * CGFloat(rows) + 8))
        backgroundColor = UIColor(white: 0.18, alpha: 1)
        layer.cornerRadius = 10
        layer.borderWidth = 1
        layer.borderColor = UIColor(white: 1, alpha: 0.15).cgColor
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.5
        layer.shadowRadius = 8
        layer.shadowOffset = CGSize(width: 0, height: 3)
        for (i, o) in options.enumerated() {
            let l = UILabel(frame: cellFrame(i))
            l.text = o
            l.textAlignment = .center
            l.font = UIFont.systemFont(ofSize: o.count > 4 ? 15 : (o.count > 2 ? 17 : 20), weight: .medium)
            l.adjustsFontSizeToFitWidth = true
            l.minimumScaleFactor = 0.6
            l.textColor = KeyKind.of(o).foreground
            l.layer.cornerRadius = 7
            l.layer.masksToBounds = true
            labels.append(l)
            addSubview(l)
        }
        mark()
        selection.prepare()
    }

    required init?(coder: NSCoder) { fatalError() }

    /// Option i: columns left to right, each filled from the bottom up.
    private func cellFrame(_ i: Int) -> CGRect {
        let col = i / rows, row = i % rows
        return CGRect(x: 4 + CGFloat(col) * cellW, y: 4 + CGFloat(rows - 1 - row) * cellH, width: cellW, height: cellH)
    }

    /// Picks the option under `p` (in the popup's own coordinates); outside keeps the nearest one.
    func track(_ p: CGPoint) {
        let col = max(0, min(cols - 1, Int(floor((p.x - 4) / cellW))))
        let row = max(0, min(rows - 1, rows - 1 - Int(floor((p.y - 4) / cellH))))
        let i = min(options.count - 1, col * rows + row)
        if i != selected {
            selected = i
            selection.selectionChanged()
            mark()
        }
    }

    /// Demo lesson: picks option i as if the finger slid there.
    func select(_ i: Int) {
        guard i != selected, options.indices.contains(i) else { return }
        selected = i
        selection.selectionChanged()
        mark()
    }

    private func mark() {
        for (i, l) in labels.enumerated() {
            l.backgroundColor = i == selected ? Theme.result.withAlphaComponent(0.55) : .clear
        }
    }
}

/// Adds hold-for-more to a key: a small dot in the corner, the popup, and VoiceOver actions.
final class AltKeyHandler: NSObject {
    private weak var host: UIView?
    private let options: [String]
    private let insert: (String) -> Void
    private var popup: AltPopup?

    @discardableResult
    static func attach(to button: UIButton, host: UIView, options: [String], caption: String? = nil, small: Bool = false, insert: @escaping (String) -> Void) -> AltKeyHandler? {
        guard !options.isEmpty else { return nil }
        let h = AltKeyHandler(host: host, options: options, insert: insert)
        let g = UILongPressGestureRecognizer(target: h, action: #selector(held(_:)))
        g.minimumPressDuration = 0.35
        button.addGestureRecognizer(g)
        // The recognizer keeps its target weakly: the button holds the handler.
        objc_setAssociatedObject(button, &AltKeyHandler.key, h, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)

        // What hides behind the key, written small at its top: one or two signs go to the corners
        // (left and right, so they do not sit on top of each other), a group name or a long list in the middle.
        let corners = caption == nil || caption == options.joined(separator: " ")
        if corners && options.count <= 2 {
            let pair = options.count == 2 ? [options[0], options[1]] : ["", options[0]]
            for (i, t) in pair.enumerated() where !t.isEmpty {
                let l = hintLabel(t, small: small)
                button.addSubview(l)
                NSLayoutConstraint.activate([
                    l.topAnchor.constraint(equalTo: button.topAnchor, constant: small ? 2 : 4),
                    i == 0 ? l.leadingAnchor.constraint(equalTo: button.leadingAnchor, constant: small ? 5 : 8)
                           : l.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: small ? -5 : -8),
                    l.widthAnchor.constraint(lessThanOrEqualTo: button.widthAnchor, multiplier: 0.45),
                ])
            }
            // Title a touch lower, clear of the corner signs.
            if var cfg = button.configuration {
                cfg.contentInsets.top += small ? 3 : 6
                button.configuration = cfg
            }
        } else {
            let hint = hintLabel(caption ?? (options.count > 3 ? options.prefix(3).joined(separator: " ") + "…" : options.joined(separator: " ")), small: small)
            hint.textAlignment = .center
            button.addSubview(hint)
            NSLayoutConstraint.activate([
                hint.topAnchor.constraint(equalTo: button.topAnchor, constant: small ? 1 : 3),
                hint.leadingAnchor.constraint(equalTo: button.leadingAnchor, constant: 3),
                hint.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -3),
            ])
            // Title a little lower, under the hint.
            if var cfg = button.configuration {
                cfg.contentInsets.top += small ? 6 : 9
                button.configuration = cfg
            }
        }

        button.accessibilityCustomActions = options.map { o in
            UIAccessibilityCustomAction(name: o) { _ in insert(o); return true }
        }
        return h
    }

    private static var key = 0

    private static func hintLabel(_ t: String, small: Bool) -> UILabel {
        let l = UILabel()
        l.text = t
        l.font = UIFont.systemFont(ofSize: small ? 9 : 12, weight: .semibold)
        l.textColor = UIColor(white: 1, alpha: 0.55)
        l.adjustsFontSizeToFitWidth = true
        l.minimumScaleFactor = 0.6
        l.isUserInteractionEnabled = false
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }

    private init(host: UIView, options: [String], insert: @escaping (String) -> Void) {
        self.host = host
        self.options = options
        self.insert = insert
    }

    @objc private func held(_ g: UILongPressGestureRecognizer) {
        guard let base = host, let key = g.view else { return }
        // The keyboard window spans the screen: there the row fits above any key, even the top one.
        let host: UIView = base.window ?? base
        switch g.state {
        case .began:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            let k = key.convert(key.bounds, to: host)
            let longest = options.map(\.count).max() ?? 1
            let cellW = max(longest > 4 ? 76 : (longest > 2 ? 60 : 48), min(64, k.width))
            let cellH: CGFloat = 42
            let p = AltPopup(options: options, cellWidth: cellW, cellHeight: cellH)
            // Above the key, so the finger does not hide it; the first column over the key.
            var x = k.midX - cellW / 2 - 4
            x = max(4, min(host.bounds.width - p.bounds.width - 4, x))
            let y = max(host.safeAreaInsets.top, k.minY - p.bounds.height - 6)
            p.frame.origin = CGPoint(x: x, y: y)
            host.addSubview(p)
            popup = p
            p.track(g.location(in: p))
        case .changed:
            if let p = popup { p.track(g.location(in: p)) }
        case .ended:
            if let p = popup {
                UIDevice.current.playInputClick()
                insert(p.options[p.selected])
            }
            fallthrough
        default:
            popup?.removeFromSuperview()
            popup = nil
        }
    }
}
