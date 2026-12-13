import AppKit
import ExoCalcCore

/// Text editor that draws each line's result right-aligned in a column on the right.
final class CalcTextView: NSTextView {
    var results: [LineResult] = []
    var lineRanges: [NSRange] = []
    var resultFont = NSFont.monospacedSystemFont(ofSize: 15, weight: .medium)
    var resultColumn: CGFloat = 140
    var showHints = true
    var flashLine: Int?

    var onEscape: (() -> Void)?
    var onNewline: ((Int) -> Void)?
    var onResultClick: ((Int, Bool) -> Void)?
    var completionProvider: ((String) -> [String])?

    private let rightPad: CGFloat = 18

    // MARK: - Air below the text

    /// Empty rows kept under the caret; with "last 20 lines" also room to scroll an old line to the top.
    static let airRows: CGFloat = 4
    var lastLinesOnly = false { didSet { if oldValue != lastLinesOnly { sizeToFitAir() } } }
    var rowHeight: CGFloat { ceil(layoutManager?.defaultLineHeight(for: font ?? NSFont.monospacedSystemFont(ofSize: 15, weight: .regular)) ?? 18) }

    private var bottomAir: CGFloat {
        var b = rowHeight * CalcTextView.airRows
        if lastLinesOnly, let sv = enclosingScrollView { b = max(b, sv.contentSize.height - rowHeight * 2) }
        return b
    }

    /// NSTextView sizes itself to the text; the extra height lets the last line scroll up.
    override func setFrameSize(_ newSize: NSSize) {
        var sz = newSize
        if isVerticallyResizable, let lm = layoutManager, let tc = textContainer {
            let used = lm.usedRect(for: tc).height + textContainerInset.height * 2
            sz.height = max(sz.height, used + bottomAir)
        }
        super.setFrameSize(sz)
        updateContainerWidth()
        refreshResults()
    }

    func sizeToFitAir() { sizeToFit(); setFrameSize(frame.size) }

    /// Scrolls so the caret has 4 empty rows below; keepLast with "last 20 lines" puts the 20th line from the end at the top.
    func scrollCaretWithAir(keepLast: Bool = false) {
        guard let lm = layoutManager, let tc = textContainer, let clip = enclosingScrollView?.contentView else { return }
        lm.ensureLayout(for: tc)
        sizeToFitAir()
        let loc = selectedRange().location
        var caret: NSRect
        if lm.numberOfGlyphs == 0 || loc >= (string as NSString).length && (string.isEmpty || string.hasSuffix("\n")) {
            caret = lm.extraLineFragmentRect
            if caret.height == 0 { caret = NSRect(x: 0, y: lm.usedRect(for: tc).maxY, width: 1, height: rowHeight) }
        } else {
            let g = lm.glyphIndexForCharacter(at: min(loc, max(0, (string as NSString).length - 1)))
            caret = lm.lineFragmentRect(forGlyphAt: g, effectiveRange: nil)
        }
        caret.origin.y += textContainerOrigin.y
        let visH = clip.bounds.height
        var y = clip.bounds.origin.y
        let need = caret.maxY + rowHeight * CalcTextView.airRows
        if need > y + visH { y = need - visH }
        if keepLast, lastLinesOnly {
            let k = max(0, lineRanges.count - 20 - (string.hasSuffix("\n") ? 1 : 0))
            if k > 0, k < lineRanges.count, lm.numberOfGlyphs > 0 {
                let g = lm.glyphIndexForCharacter(at: min(lineRanges[k].location, (string as NSString).length - 1))
                let top = lm.lineFragmentRect(forGlyphAt: g, effectiveRange: nil).minY + textContainerOrigin.y - 4
                y = max(y, top)
            }
        }
        if caret.minY < y { y = caret.minY - 8 }
        y = min(max(0, y), max(0, frame.height - visH))
        if Swift.abs(y - clip.bounds.origin.y) > 0.5 {
            clip.scroll(to: NSPoint(x: 0, y: y))
            enclosingScrollView?.reflectScrolledClipView(clip)
        }
    }

    private struct Slot {
        let rect: NSRect
        let line: Int
        let text: NSAttributedString
        let isResult: Bool
    }
    private var slots: [Slot] = []

    // MARK: - Lines

    static func splitLines(_ ns: NSString) -> [NSRange] {
        var ranges: [NSRange] = []
        var loc = 0
        let len = ns.length
        while true {
            let r = ns.range(of: "\n", options: [], range: NSRange(location: loc, length: len - loc))
            if r.location == NSNotFound {
                ranges.append(NSRange(location: loc, length: len - loc))
                break
            }
            ranges.append(NSRange(location: loc, length: r.location - loc))
            loc = r.location + 1
        }
        return ranges
    }

    func lineIndex(forChar loc: Int) -> Int {
        for (idx, r) in lineRanges.enumerated() where loc <= r.location + r.length {
            return idx
        }
        return max(0, lineRanges.count - 1)
    }

    var currentLine: Int { lineIndex(forChar: selectedRange().location) }

    private func lineHasDigit(_ r: NSRange) -> Bool {
        let ns = string as NSString
        guard r.location + r.length <= ns.length else { return false }
        return ns.substring(with: r).contains { $0.isNumber }
    }

    // MARK: - Layout of the result column

    func updateContainerWidth() {
        guard let tc = textContainer else { return }
        let w = max(80, bounds.width - resultColumn - textContainerInset.width * 2)
        if Swift.abs(tc.containerSize.width - w) > 0.5 {
            tc.containerSize = NSSize(width: w, height: CGFloat.greatestFiniteMagnitude)
        }
    }


    private func computeSlots() {
        slots = []
        guard let lm = layoutManager else { return }
        let length = (string as NSString).length
        let origin = textContainerOrigin
        for (idx, r) in lineRanges.enumerated() {
            guard idx < results.count, r.location < length, r.length > 0 else { continue }
            let res = results[idx]
            let text: String
            let color: NSColor
            var isResult = true
            if let d = res.display {
                text = d
                color = Theme.result
            } else if res.error != nil && showHints && lineHasDigit(r) {
                text = "?"
                color = Theme.hint
                isResult = false
            } else {
                continue
            }
            let gi = lm.glyphIndexForCharacter(at: r.location)
            let frag = lm.lineFragmentRect(forGlyphAt: gi, effectiveRange: nil)
            let glyphLoc = lm.location(forGlyphAt: gi)
            let attr = NSAttributedString(string: text, attributes: [.font: resultFont, .foregroundColor: color])
            let size = attr.size()
            let x = bounds.width - rightPad - size.width
            let y = frag.minY + origin.y + glyphLoc.y - resultFont.ascender
            slots.append(Slot(rect: NSRect(x: x, y: y, width: size.width, height: size.height),
                              line: idx, text: attr, isResult: isResult))
        }
    }

    /// Results are drawn by a transparent overlay placed above the scroll view
    /// (drawing inside NSTextView is not shown on recent macOS).
    weak var overlay: ResultOverlay?

    func debugSlots() -> String {
        computeSlots()
        let first = slots.first.map { "\($0.rect) \($0.text.string)" } ?? "none"
        return "bounds=\(bounds) slots=\(slots.count) first=\(first) overlay=\(String(describing: overlay?.frame)) draws=\(ResultOverlay.drawCount)"
    }

    func refreshResults() {
        computeSlots()
        overlay?.needsDisplay = true
    }

    fileprivate func drawResults(in view: NSView, _ dirtyRect: NSRect) {
        computeSlots()
        for s in slots {
            let r = convert(s.rect, to: view)
            guard r.insetBy(dx: -8, dy: -4).intersects(dirtyRect) else { continue }
            if s.line == flashLine {
                NSColor(white: 1, alpha: 0.14).setFill()
                NSBezierPath(roundedRect: r.insetBy(dx: -6, dy: -1), xRadius: 4, yRadius: 4).fill()
            }
            s.text.draw(at: r.origin)
        }
    }

    func flash(_ line: Int) {
        flashLine = line
        refreshResults()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            self?.flashLine = nil
            self?.refreshResults()
        }
    }

    // MARK: - Mouse

    /// Line whose result is under a window point (for the window-level click monitor).
    func resultLine(atWindowPoint wp: NSPoint) -> Int? {
        let p = convert(wp, from: nil)
        guard visibleRect.contains(p) else { return nil }
        computeSlots()
        return slots.first(where: { $0.isResult && hitRect($0).contains(p) })?.line
    }

    /// Line with a result under a window point, anywhere on the line (for ⌘-click).
    func lineWithResult(atWindowPoint wp: NSPoint) -> Int? {
        let p = convert(wp, from: nil)
        guard visibleRect.contains(p) else { return nil }
        let line = lineIndex(forChar: characterIndexForInsertion(at: p))
        return line < results.count && results[line].display != nil ? line : nil
    }

    /// Generous click area around a result: a bit wider and the full line height.
    private func hitRect(_ s: Slot) -> NSRect {
        NSRect(x: s.rect.minX - 12, y: s.rect.minY - 4,
               width: bounds.width - s.rect.minX + 12, height: s.rect.height + 8)
    }

    override func mouseDown(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        let mods = event.modifierFlags
        if let s = slots.first(where: { $0.isResult && hitRect($0).contains(p) }) {
            onResultClick?(s.line, mods.contains(.shift) || mods.contains(.command))
            flash(s.line)
            return
        }
        // ⌘-click on an expression copies "expression = result"
        if mods.contains(.command) && !mods.contains(.shift) {
            let ch = characterIndexForInsertion(at: p)
            let line = lineIndex(forChar: ch)
            if line < results.count, results[line].display != nil {
                onResultClick?(line, true)
                flash(line)
                return
            }
        }
        super.mouseDown(with: event)
    }

    override func resetCursorRects() {
        super.resetCursorRects()
        for s in slots where s.isResult {
            addCursorRect(hitRect(s), cursor: .pointingHand)
        }
    }

    // MARK: - Keys

    override func cancelOperation(_ sender: Any?) {
        onEscape?()
    }

    /// Enter never splits a line: it moves to the empty last line of the sheet (adding one if needed).
    /// Shift/Option+Enter inserts a plain line break.
    /// "0123" + space/operator/Enter → "0.123" (separator from settings).
    private func fixLeadingZero() {
        let sel = selectedRange()
        guard sel.length == 0, !hasMarkedText() else { return }
        let ns = string as NSString
        let lineStart = ns.lineRange(for: NSRange(location: sel.location, length: 0)).location
        let before = ns.substring(with: NSRange(location: lineStart, length: sel.location - lineStart))
        guard let off = Typing.leadingZeroFix(before) else { return }
        let sep = UserDefaults.standard.string(forKey: "decimalSeparator") == "," ? "," : "."
        let at = NSRange(location: lineStart + off, length: 0)
        setSelectedRange(at)
        super.insertText(sep, replacementRange: at)
        setSelectedRange(NSRange(location: sel.location + 1, length: 0))
    }

    override func insertText(_ s: Any, replacementRange r: NSRange) {
        let str = (s as? String) ?? (s as? NSAttributedString)?.string ?? ""
        if r.location == NSNotFound, str == "(" || str == ")", autoBracket(str) { return }
        if r.location == NSNotFound, str.count == 1, let c = str.first, Typing.finishesNumber(c) {
            fixLeadingZero()
        }
        super.insertText(s, replacementRange: r)
    }

    /// Typed brackets: "(" with a selection wraps it; "(" not followed by a number becomes "()"
    /// with the caret inside; ")" in front of a ")" just steps over it. Returns true if handled.
    private func autoBracket(_ b: String) -> Bool {
        let ns = string as NSString
        let sel = selectedRange()
        let next: Character? = sel.location + sel.length < ns.length
            ? Character(ns.substring(with: NSRange(location: sel.location + sel.length, length: 1))) : nil
        if b == ")" {
            guard sel.length == 0, next == ")" else { return false }
            setSelectedRange(NSRange(location: sel.location + 1, length: 0))
            return true
        }
        if sel.length > 0 {
            let inner = ns.substring(with: sel)
            super.insertText("(" + inner + ")", replacementRange: sel)
            return true
        }
        if let n = next, n.isNumber || n.isLetter || n == "(" || n == "$" || n == "€" || n == "₴" { return false }
        super.insertText("()", replacementRange: sel)
        setSelectedRange(NSRange(location: sel.location + 1, length: 0))
        return true
    }

    /// Backspace in an empty pair "(|)" removes both brackets.
    override func deleteBackward(_ sender: Any?) {
        let ns = string as NSString
        let sel = selectedRange()
        if sel.length == 0, sel.location > 0, sel.location < ns.length,
           ns.substring(with: NSRange(location: sel.location - 1, length: 2)) == "()" {
            setSelectedRange(NSRange(location: sel.location - 1, length: 2))
        }
        super.deleteBackward(sender)
    }

    override func insertNewline(_ sender: Any?) {
        fixLeadingZero()
        onNewline?(currentLine)
        let mods = NSApp.currentEvent?.modifierFlags ?? []
        if mods.contains(.shift) || mods.contains(.option) {
            super.insertNewline(sender)
            return
        }
        let ns = string as NSString
        let lastStart = ns.range(of: "\n", options: .backwards).location
        let last = lastStart == NSNotFound ? string : ns.substring(from: lastStart + 1)
        let end = NSRange(location: ns.length, length: 0)
        setSelectedRange(end)
        if !last.trimmingCharacters(in: .whitespaces).isEmpty {
            insertText("\n", replacementRange: end)
        }
        scrollCaretWithAir(keepLast: true)
        enclosingScrollView?.contentView.needsDisplay = true
    }

    override func completions(forPartialWordRange charRange: NSRange,
                              indexOfSelectedItem index: UnsafeMutablePointer<Int>) -> [String]? {
        let partial = (string as NSString).substring(with: charRange)
        guard let list = completionProvider?(partial), !list.isEmpty else { return nil }
        index.pointee = 0
        return list
    }
}

final class ResultOverlay: NSView {
    static var drawCount = 0
    weak var owner: CalcTextView?
    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    override func draw(_ dirtyRect: NSRect) {
        ResultOverlay.drawCount += 1
        owner?.drawResults(in: self, dirtyRect)
    }
}
