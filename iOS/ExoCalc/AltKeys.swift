import UIKit

/// Extra keys behind a long press, grouped by meaning (like accents on the system keyboard).
enum AltKeys {
    static let length = ["mi", "yd", "ft", "inch", "cm", "mm"]
    static let mass = ["g", "t", "lb", "oz"]
    static let volume = ["ml", "gal", "qt", "pt", "cup"]
    static let time = ["s", "week", "month", "year"]
    static let money = ["£", "¥", "chf", "pln", "gbp"]
    static let crypto = ["eth", "usdt", "bnb"]

    /// Alternatives for a key; `sep` is the decimal separator key of the current settings.
    static func of(_ k: String, sep: String) -> [String] {
        switch k {
        case sep: return [":", "/"]
        case "0": return ["00", "000"]
        case "÷": return ["/", ":"]
        case "×": return ["^", "√"]
        case "+": return ["=", "%"]
        case "^": return ["√"]
        case "$", "€", "₴": return money
        case "btc": return crypto
        case "km", "m": return length
        case "kg": return mass
        case "l": return volume
        case "h", "min", "day": return time
        default: return []
        }
    }

    /// Every word-like unit or code: inserted with a space before it.
    static let words: Set<String> = Set(length + mass + volume + time + crypto + ["chf", "pln", "gbp"])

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
        default:
            if words.contains(k) || KeyKind.wordUnits.contains(k) { return " " + k }
            return k
        }
    }
}

/// Row of alternatives shown over a held key; the finger picks one, release inserts it.
final class AltPopup: UIView {
    let options: [String]
    private var labels: [UILabel] = []
    private(set) var selected = 0
    private let cell: CGFloat
    private let selection = UISelectionFeedbackGenerator()

    init(options: [String], cellWidth: CGFloat, height: CGFloat) {
        self.options = options
        cell = cellWidth
        super.init(frame: CGRect(x: 0, y: 0, width: cellWidth * CGFloat(options.count) + 8, height: height))
        backgroundColor = UIColor(white: 0.18, alpha: 1)
        layer.cornerRadius = 10
        layer.borderWidth = 1
        layer.borderColor = UIColor(white: 1, alpha: 0.15).cgColor
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.5
        layer.shadowRadius = 8
        layer.shadowOffset = CGSize(width: 0, height: 3)
        for (i, o) in options.enumerated() {
            let l = UILabel(frame: CGRect(x: 4 + CGFloat(i) * cellWidth, y: 4, width: cellWidth, height: height - 8))
            l.text = o
            l.textAlignment = .center
            l.font = UIFont.systemFont(ofSize: o.count > 3 ? 16 : 20, weight: .medium)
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

    /// Picks the option under `x` (in the popup's own coordinates); outside the row keeps the nearest end.
    func track(x: CGFloat) {
        let i = max(0, min(options.count - 1, Int((x - 4) / cell)))
        if i != selected {
            selected = i
            selection.selectionChanged()
            mark()
        }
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
    static func attach(to button: UIButton, host: UIView, options: [String], insert: @escaping (String) -> Void) -> AltKeyHandler? {
        guard !options.isEmpty else { return nil }
        let h = AltKeyHandler(host: host, options: options, insert: insert)
        let g = UILongPressGestureRecognizer(target: h, action: #selector(held(_:)))
        g.minimumPressDuration = 0.35
        button.addGestureRecognizer(g)
        // The recognizer keeps its target weakly: the button holds the handler.
        objc_setAssociatedObject(button, &AltKeyHandler.key, h, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)

        let dot = UIView()
        dot.backgroundColor = UIColor(white: 1, alpha: 0.4)
        dot.layer.cornerRadius = 2
        dot.isUserInteractionEnabled = false
        dot.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(dot)
        NSLayoutConstraint.activate([
            dot.widthAnchor.constraint(equalToConstant: 4),
            dot.heightAnchor.constraint(equalToConstant: 4),
            dot.topAnchor.constraint(equalTo: button.topAnchor, constant: 4),
            dot.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -4),
        ])

        button.accessibilityCustomActions = options.map { o in
            UIAccessibilityCustomAction(name: o) { _ in insert(o); return true }
        }
        return h
    }

    private static var key = 0

    private init(host: UIView, options: [String], insert: @escaping (String) -> Void) {
        self.host = host
        self.options = options
        self.insert = insert
    }

    @objc private func held(_ g: UILongPressGestureRecognizer) {
        guard let host = host, let key = g.view else { return }
        switch g.state {
        case .began:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            let k = key.convert(key.bounds, to: host)
            let cellW = max(40, min(56, k.width))
            let h = min(50, max(38, k.height))
            let p = AltPopup(options: options, cellWidth: cellW, height: h)
            // Above the key when there is room, otherwise over it.
            var x = k.midX - cellW / 2 - 4
            x = max(4, min(host.bounds.width - p.bounds.width - 4, x))
            let y = k.minY - h - 4 >= 0 ? k.minY - h - 4 : max(0, k.minY)
            p.frame.origin = CGPoint(x: x, y: y)
            host.addSubview(p)
            popup = p
            p.track(x: g.location(in: p).x)
        case .changed:
            popup?.track(x: g.location(in: popup).x)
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
