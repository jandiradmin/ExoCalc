import AppKit
import ExoCalcCore

/// Demo lesson: example lines typed step by step on an empty sheet, with a caption card.
/// The user's sheet is kept aside and comes back at the end; nothing of the demo is saved.
final class DemoPlayer: NSObject {
    private weak var calc: CalcWindowController?
    private var card: DemoCardView?
    private var timer: Timer?
    private var saved = ""
    private var savedSelection = 0
    private var shown = ""
    private var target = ""
    private(set) var step: Int?
    var running: Bool { step != nil }

    init(calc: CalcWindowController) {
        self.calc = calc
    }

    private var steps: [(caption: String, lines: [String])] { Examples.demoSteps(touch: false) }

    func start() {
        guard !running, let c = calc, let cv = c.window.contentView else { return }
        saved = c.textView.string
        UserDefaults.standard.set(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "", forKey: "demoVersion")
        savedSelection = c.textView.selectedRange().location
        shown = ""
        c.textView.isEditable = false
        setText("")
        let card = DemoCardView(frame: NSRect(x: 12, y: 32, width: cv.bounds.width - 24, height: 96))
        card.autoresizingMask = [.width, .maxYMargin]
        card.onNext = { [weak self] in self?.next() }
        card.onSkip = { [weak self] in self?.end() }
        cv.addSubview(card, positioned: .above, relativeTo: nil)
        self.card = card
        step = 0
        show()
    }

    func next() {
        guard let s = step else { return }
        if s + 1 >= steps.count { end(); return }
        finishTyping()
        step = s + 1
        show()
    }

    func end() {
        guard running, let c = calc else { return }
        timer?.invalidate()
        timer = nil
        step = nil
        card?.removeFromSuperview()
        card = nil
        c.textView.isEditable = true
        setText(saved)
        let len = (saved as NSString).length
        c.textView.setSelectedRange(NSRange(location: min(savedSelection, len), length: 0))
        c.window.makeFirstResponder(c.textView)
        c.flashStatus(tr("demoDoneD"))
    }

    private func show() {
        guard let s = step else { return }
        card?.set(caption: steps[s].caption, step: s, count: steps.count, last: s + 1 >= steps.count)
        let lines = steps[s].lines
        guard !lines.isEmpty else { return }
        target = shown + (shown.isEmpty ? "" : "\n\n") + lines.joined(separator: "\n")
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.035, repeats: true) { [weak self] t in
            guard let self = self, self.shown.count < self.target.count else { t.invalidate(); return }
            self.shown = String(self.target.prefix(self.shown.count + 1))
            self.setText(self.shown)
        }
    }

    private func finishTyping() {
        timer?.invalidate()
        if shown.count < target.count {
            shown = target
            setText(shown)
        }
    }

    /// Straight into the text view: no undo step, no textDidChange, so no save.
    private func setText(_ s: String) {
        guard let c = calc else { return }
        c.textView.string = s
        c.recalc()
        c.textView.scrollRangeToVisible(NSRange(location: (s as NSString).length, length: 0))
    }
}

/// Caption with step counter, Skip and Next (Return = Next, Esc = Skip).
final class DemoCardView: NSView {
    var onNext: (() -> Void)?
    var onSkip: (() -> Void)?
    private let caption = NSTextField(wrappingLabelWithString: "")
    private let counter = NSTextField(labelWithString: "")
    private let nextButton = NSButton(title: "", target: nil, action: nil)
    private let skipButton = NSButton(title: "", target: nil, action: nil)

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.backgroundColor = NSColor(white: 0.17, alpha: 0.97).cgColor
        layer?.cornerRadius = 12
        layer?.borderWidth = 1
        layer?.borderColor = NSColor(white: 1, alpha: 0.12).cgColor

        caption.font = .systemFont(ofSize: 14, weight: .medium)
        caption.textColor = .white
        counter.font = .monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        counter.textColor = Theme.status
        nextButton.bezelStyle = .rounded
        nextButton.keyEquivalent = "\r"
        nextButton.target = self
        nextButton.action = #selector(nextPressed)
        skipButton.bezelStyle = .rounded
        skipButton.keyEquivalent = "\u{1b}"
        skipButton.target = self
        skipButton.action = #selector(skipPressed)
        for v in [caption, counter, nextButton, skipButton] as [NSView] {
            v.translatesAutoresizingMaskIntoConstraints = false
            addSubview(v)
        }
        NSLayoutConstraint.activate([
            caption.topAnchor.constraint(equalTo: topAnchor, constant: 12),
            caption.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            caption.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            nextButton.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10),
            nextButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            skipButton.centerYAnchor.constraint(equalTo: nextButton.centerYAnchor),
            skipButton.trailingAnchor.constraint(equalTo: nextButton.leadingAnchor, constant: -8),
            counter.centerYAnchor.constraint(equalTo: nextButton.centerYAnchor),
            counter.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func set(caption text: String, step: Int, count: Int, last: Bool) {
        caption.stringValue = text
        counter.stringValue = "\(step + 1)/\(count)"
        nextButton.title = last ? tr("demoStart") : tr("demoNext")
        skipButton.title = tr("demoSkip")
        skipButton.isHidden = last
        window?.makeFirstResponder(nextButton)
    }

    @objc private func nextPressed() { onNext?() }
    @objc private func skipPressed() { onSkip?() }
}
