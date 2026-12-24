import SwiftUI
import UIKit
import ExoCalcCore

/// Text editor with a column of results on the right.
/// Tap a green result to copy it; hold it to copy "expression = result".
final class CalcTextView: UITextView, UITextViewDelegate, UIGestureRecognizerDelegate {
    weak var model: CalcModel?
    private(set) var results: [LineResult] = []
    private var lineRanges: [NSRange] = []
    private let overlay = ResultLayer()
    private let rightPad: CGFloat = 14
    /// Space between an expression and its result on the same row.
    private let gap: CGFloat = 18
    /// Lines whose result does not fit next to the expression: it goes on its own row below.
    private var stacked: Set<Int> = []
    private var styledWidth: CGFloat = -1
    private var isHighlighting = false
    private var tapGR: UITapGestureRecognizer!
    private var holdGR: UILongPressGestureRecognizer!

    struct Slot {
        let rect: CGRect
        let line: Int
        let text: NSAttributedString
        let isResult: Bool
    }
    private(set) var slots: [Slot] = []
    var flashLine: Int?

    init(model: CalcModel) {
        self.model = model
        // TextKit 1 stack: results are placed with NSLayoutManager line fragments.
        let storage = NSTextStorage()
        let lm = NSLayoutManager()
        storage.addLayoutManager(lm)
        let tc = NSTextContainer(size: CGSize(width: 0, height: CGFloat.greatestFiniteMagnitude))
        tc.widthTracksTextView = true
        lm.addTextContainer(tc)
        super.init(frame: .zero, textContainer: tc)
        backgroundColor = Theme.bg
        textColor = Theme.text
        tintColor = Theme.result
        keyboardAppearance = .dark
        keyboardType = .default
        inputView = numericKeyboard ? NumPad(target: self) : nil
        autocorrectionType = .no
        autocapitalizationType = .none
        spellCheckingType = .no
        smartQuotesType = .no
        smartDashesType = .no
        smartInsertDeleteType = .no
        alwaysBounceVertical = true
        keyboardDismissMode = .interactive
        textContainerInset = UIEdgeInsets(top: 12, left: 12, bottom: 40, right: rightPad)
        delegate = self
        overlay.owner = self
        overlay.isUserInteractionEnabled = false
        overlay.backgroundColor = .clear
        overlay.contentMode = .redraw
        addSubview(overlay)
        inputAccessoryView = KeyBar(target: self)

        let tap = UITapGestureRecognizer(target: self, action: #selector(onTap(_:)))
        tap.delegate = self
        addGestureRecognizer(tap)
        tapGR = tap
        let hold = UILongPressGestureRecognizer(target: self, action: #selector(onHold(_:)))
        hold.minimumPressDuration = 0.4
        hold.delegate = self
        addGestureRecognizer(hold)
        holdGR = hold

        applyFont()
        text = model.text
        recalc()
    }

    required init?(coder: NSCoder) { fatalError() }

    func applyFont() {
        let size = CGFloat(model?.fontSize ?? 15)
        font = UIFont.monospacedSystemFont(ofSize: size, weight: .regular)
        updateAir()
        recalc()
    }

    // MARK: - Air below the caret, last 20 lines, coming back

    /// Empty rows kept under the caret so new lines are not typed at the very edge.
    static let airRows: CGFloat = 4
    private var rowHeight: CGFloat { ceil(font?.lineHeight ?? 18) }

    /// Room under the text: 4 rows, or (with "last 20 lines") enough to scroll an old line to the top.
    func updateAir() {
        var b = rowHeight * CalcTextView.airRows + 12
        if model?.lastLinesOnly == true { b = max(b, bounds.height - rowHeight * 2) }
        if abs(textContainerInset.bottom - b) > 0.5 { textContainerInset.bottom = b }
    }

    private var visibleHeight: CGFloat { bounds.height - adjustedContentInset.top - adjustedContentInset.bottom }

    /// Scrolls so the caret has 4 empty rows under it; with "last 20 lines" the 20th line from the end is at the top.
    func scrollCaretWithAir(animated: Bool = true, keepLast: Bool = false) {
        guard let pos = selectedTextRange?.end else { return }
        layoutManager.ensureLayout(for: textContainer)
        let caret = caretRect(for: pos)
        let top = -adjustedContentInset.top
        var y = contentOffset.y
        let need = caret.maxY + rowHeight * CalcTextView.airRows
        if need > y + adjustedContentInset.top + visibleHeight { y = need - visibleHeight - adjustedContentInset.top }
        if keepLast, model?.lastLinesOnly == true {
            let k = max(0, lineRanges.count - 20 - (text.hasSuffix("\n") ? 1 : 0))
            if k > 0, k < lineRanges.count {
                let g = layoutManager.glyphRange(forCharacterRange: NSRange(location: lineRanges[k].location, length: 0), actualCharacterRange: nil)
                let lineTop = layoutManager.lineFragmentRect(forGlyphAt: min(g.location, max(0, layoutManager.numberOfGlyphs - 1)), effectiveRange: nil).minY
                y = max(y, lineTop + textContainerInset.top - adjustedContentInset.top - 4)
            }
        }
        if caret.minY < y + adjustedContentInset.top { y = caret.minY - adjustedContentInset.top - 8 }
        let maxY = max(top, contentSize.height + adjustedContentInset.bottom - bounds.height)
        y = min(max(y, top), maxY)
        if abs(y - contentOffset.y) > 0.5 { setContentOffset(CGPoint(x: contentOffset.x, y: y), animated: animated) }
    }

    /// App goes to the background: remember when, where the caret was and whether the keyboard was up.
    func appWillLeave() {
        let d = UserDefaults.standard
        d.set(Date().timeIntervalSince1970, forKey: "leftAt")
        d.set(selectedRange.location, forKey: "leftCaret")
        d.set(isFirstResponder, forKey: "leftFocused")
    }

    /// Back within a minute: everything as it was. Later (or first launch): caret on a new empty line
    /// at the end, digits keypad, room below.
    func appDidReturn(coldStart: Bool) {
        guard model?.demoRunning != true else { return }
        let d = UserDefaults.standard
        let t = d.double(forKey: "leftAt")
        guard t > 0 || coldStart else { return }   // only inactive (Control Center, a call banner)
        d.removeObject(forKey: "leftAt")
        if t > 0, Date().timeIntervalSince1970 - t < 60 {
            guard coldStart else { return }   // the view kept its caret and keyboard
            let len = (text as NSString).length
            selectedRange = NSRange(location: min(max(0, d.integer(forKey: "leftCaret")), len), length: 0)
            if d.bool(forKey: "leftFocused") { _ = becomeFirstResponder() }
            DispatchQueue.main.async { self.scrollCaretWithAir(animated: false) }
            return
        }
        startFresh()
    }

    /// Caret at the start of a new empty last line, digits keypad, the sheet scrolled to show room below.
    func startFresh() {
        if !numericKeyboard {
            numericKeyboard = true
            inputView = NumPad(target: self)
            (inputAccessoryView as? KeyBar)?.updateModeKey()
            if isFirstResponder { reloadInputViews() }
        }
        let ns = text as NSString
        let lastStart = ns.range(of: "\n", options: .backwards).location
        let last = lastStart == NSNotFound ? text ?? "" : ns.substring(from: lastStart + 1)
        if !last.trimmingCharacters(in: .whitespaces).isEmpty {
            text += "\n"
            model?.textChanged(text)
            recalc()
        }
        selectedRange = NSRange(location: (text as NSString).length, length: 0)
        _ = becomeFirstResponder()
        DispatchQueue.main.async { self.scrollCaretWithAir(animated: false, keepLast: true) }
    }

    private var resultFont: UIFont {
        UIFont.monospacedSystemFont(ofSize: CGFloat(model?.fontSize ?? 15), weight: .medium)
    }

    // MARK: - Evaluate and highlight

    private static func splitLines(_ ns: NSString) -> [NSRange] {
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

    var lines: [String] { text.components(separatedBy: "\n") }

    func recalc() {
        guard let model = model else { return }
        let ns = text as NSString
        lineRanges = CalcTextView.splitLines(ns)
        results = model.evaluate(lines)
        highlight()
        setNeedsLayout()
        overlay.setNeedsDisplay()
        scheduleSuggestions()
        updateTotal()
    }

    /// Rows of a selection that spans several lines, else nil.
    private func selectedRows() -> Range<Int>? {
        let s = selectedRange, end = s.location + s.length
        guard s.length > 0, let a = lineRanges.firstIndex(where: { s.location <= $0.location + $0.length }),
              var b = lineRanges.firstIndex(where: { end <= $0.location + $0.length }) else { return nil }
        if b > a, lineRanges[b].location == end { b -= 1 }   // ends at the very start of a line
        return b > a ? a..<(b + 1) : nil
    }

    private func updateTotal() {
        guard let model = model else { return }
        let rows = selectedRows()
        var t = model.engine.total(lines: lines, results: results, rows: rows)
        if (t?.count ?? 0) < 2 { t = nil }
        if model.total != t { model.total = t }
        let last = model.engine.lastAnswer(lines: lines, results: results)
        if model.lastAnswer != last { model.lastAnswer = last }
    }

    var hasRowSelection: Bool { selectedRows() != nil }

    func selectionExpression() -> String? {
        guard let rows = selectedRows() else { return nil }
        return model?.engine.expression(lines: lines, results: results, rows: rows)
    }

    private static var hintPending = false

    /// Once per run loop pass: typing fires both a text and a selection change.
    func scheduleSuggestions() {
        guard !CalcTextView.hintPending else { return }
        CalcTextView.hintPending = true
        DispatchQueue.main.async { [weak self] in
            CalcTextView.hintPending = false
            guard let self = self, let bar = self.inputAccessoryView as? KeyBar else { return }
            bar.showSuggestions(self.isFirstResponder ? self.computeSuggestions() : .none)
        }
    }

    /// Language or decimal separator changed: key titles and captions are built anew.
    func rebuildKeys() {
        inputAccessoryView = KeyBar(target: self)
        inputView = numericKeyboard ? NumPad(target: self) : nil
        if isFirstResponder { reloadInputViews() }
        scheduleSuggestions()
    }

    /// What to show on the right of a line: its result, or "?" for a failed line with numbers.
    private func resultInfo(_ idx: Int, _ r: NSRange) -> (text: String, color: UIColor, isResult: Bool)? {
        guard idx < results.count, r.length > 0, r.location + r.length <= textStorage.length else { return nil }
        let res = results[idx]
        if let d = res.display { return (d, res.warning != nil ? Theme.hint : Theme.result, true) }
        if res.error != nil, (textStorage.string as NSString).substring(with: r).contains(where: { $0.isNumber }) {
            return ("?", Theme.hint, false)
        }
        return nil
    }

    private var textAreaWidth: CGFloat {
        bounds.width - textContainerInset.left - textContainerInset.right - 2 * textContainer.lineFragmentPadding
    }

    private func highlight() {
        guard let font = font else { return }
        isHighlighting = true
        let sel = selectedRange
        let storage = textStorage
        let ns = storage.string as NSString
        storage.beginEditing()
        storage.setAttributes([.font: font, .foregroundColor: Theme.text], range: NSRange(location: 0, length: storage.length))
        // Layout per line: the result sits on the same row when both fit, else on its own row below
        // (the expression then gets the full width — readable with a large font).
        stacked = []
        styledWidth = bounds.width
        let avail = textAreaWidth
        let rFont = resultFont
        // A small gap after every line, like a new paragraph: rows do not merge with a large font.
        let lineGap = ceil(font.pointSize * 0.3)
        for (idx, r) in lineRanges.enumerated() {
            let ps = NSMutableParagraphStyle()
            ps.paragraphSpacing = lineGap
            if avail > 0, let info = resultInfo(idx, r) {
                let rw = min((info.text as NSString).size(withAttributes: [.font: rFont]).width, avail)
                let ew = ns.substring(with: r).size(withAttributes: [.font: font]).width
                if ew + gap + rw <= avail {
                    ps.tailIndent = -(rw + gap)
                } else {
                    ps.paragraphSpacing += ceil(rFont.lineHeight) + 2
                    stacked.insert(idx)
                }
            }
            let end = min(r.location + r.length + 1, storage.length)
            storage.addAttribute(.paragraphStyle, value: ps, range: NSRange(location: r.location, length: end - r.location))
        }
        for (idx, r) in lineRanges.enumerated() where idx < results.count {
            for h in results[idx].highlights {
                let start = r.location + h.start, len = h.end - h.start
                guard len > 0, start + len <= storage.length else { continue }
                storage.addAttribute(.foregroundColor, value: Theme.color(h.kind), range: NSRange(location: start, length: len))
            }
        }
        storage.endEditing()
        selectedRange = sel
        isHighlighting = false
    }

    // MARK: - Layout of results

    override func layoutSubviews() {
        super.layoutSubviews()
        // Same row or own row depends on the width; at launch the sheet is styled before the view has its real size.
        if bounds.width != styledWidth {
            highlight()
            overlay.setNeedsDisplay()
        }
        let h = max(contentSize.height, bounds.height)
        let f = CGRect(x: 0, y: 0, width: bounds.width, height: h)
        if overlay.frame != f {
            overlay.frame = f
            overlay.setNeedsDisplay()
        }
        bringSubviewToFront(overlay)
        if bounds.height != airHeight { airHeight = bounds.height; updateAir() }
    }
    private var airHeight: CGFloat = -1

    /// The caret keeps the text height (the row under a stacked line is paragraph spacing, not text).
    override func caretRect(for position: UITextPosition) -> CGRect {
        var r = super.caretRect(for: position)
        if let f = font, r.height > f.lineHeight + 4 { r.size.height = ceil(f.lineHeight) + 2 }
        return r
    }

    func computeSlots() {
        slots = []
        let lm = layoutManager
        let length = textStorage.length
        let font = resultFont
        for (idx, r) in lineRanges.enumerated() {
            guard r.location < length, let info = resultInfo(idx, r) else { continue }
            let attr = NSAttributedString(string: info.text, attributes: [.font: font, .foregroundColor: info.color])
            var size = attr.size()
            let maxW = bounds.width - rightPad - textContainerInset.left
            if size.width > maxW { size.width = maxW }
            let x = bounds.width - rightPad - size.width
            let y: CGFloat
            if stacked.contains(idx) {
                // Own row under the last wrapped piece of the expression.
                let gi = lm.glyphIndexForCharacter(at: r.location + r.length - 1)
                let used = lm.lineFragmentUsedRect(forGlyphAt: gi, effectiveRange: nil)
                y = used.maxY + textContainerInset.top + 1
            } else {
                let gi = lm.glyphIndexForCharacter(at: r.location)
                let used = lm.lineFragmentUsedRect(forGlyphAt: gi, effectiveRange: nil)
                y = used.minY + textContainerInset.top + (used.height - size.height) / 2
            }
            slots.append(Slot(rect: CGRect(x: x, y: y, width: size.width, height: size.height),
                              line: idx, text: attr, isResult: info.isResult))
        }
    }

    fileprivate func drawResults(_ rect: CGRect) {
        computeSlots()
        for s in slots where s.rect.insetBy(dx: -8, dy: -4).intersects(rect) {
            if s.line == flashLine {
                Theme.number.withAlphaComponent(0.16).setFill()
                UIBezierPath(roundedRect: s.rect.insetBy(dx: -6, dy: -2), cornerRadius: 5).fill()
            }
            s.text.draw(with: s.rect, options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], context: nil)
        }
    }

    private func flash(_ line: Int) {
        flashLine = line
        overlay.setNeedsDisplay()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            self?.flashLine = nil
            self?.overlay.setNeedsDisplay()
        }
    }

    // MARK: - Taps on results

    private func resultSlot(at p: CGPoint) -> Slot? {
        computeSlots()
        return slots.first { s in
            s.isResult && CGRect(x: s.rect.minX - 16, y: s.rect.minY - 8,
                                 width: bounds.width - s.rect.minX + 16, height: s.rect.height + 16).contains(p)
        }
    }

    /// Line under a point, if it has a result (for holding on an expression).
    private func lineWithResult(at p: CGPoint) -> Int? {
        let used = layoutManager.usedRect(for: textContainer)
        guard p.y <= used.maxY + textContainerInset.top + 4,
              let pos = closestPosition(to: p) else { return nil }
        let ch = offset(from: beginningOfDocument, to: pos)
        for (idx, r) in lineRanges.enumerated() where ch <= r.location + r.length {
            return idx < results.count && results[idx].display != nil ? idx : nil
        }
        return nil
    }

    override func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        if g === tapGR {
            return resultSlot(at: g.location(in: self)) != nil
        }
        if g === holdGR {
            let p = g.location(in: self)
            // Hold on a result — always; hold on an expression — when not typing
            // (while typing, holding keeps moving the caret; the edit menu has "copy line").
            return resultSlot(at: p) != nil || (!isFirstResponder && lineWithResult(at: p) != nil)
        }
        return super.gestureRecognizerShouldBegin(g)
    }

    func gestureRecognizer(_ g: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
        // Our result gestures win over the text view's own taps (caret, selection).
        (g === tapGR || g === holdGR) && other !== tapGR && other !== holdGR
    }

    @objc private func onTap(_ g: UITapGestureRecognizer) {
        guard g.state == .ended, let s = resultSlot(at: g.location(in: self)) else { return }
        copyLine(s.line, full: false)
    }

    @objc private func onHold(_ g: UILongPressGestureRecognizer) {
        guard g.state == .began else { return }
        let p = g.location(in: self)
        if let s = resultSlot(at: p) { copyLine(s.line, full: true) }
        else if let line = lineWithResult(at: p) { copyLine(line, full: true) }
    }

    /// While typing: the edit menu (hold, or tap the caret) gets "Copy expression = result".
    @available(iOS 16.0, *)
    func textView(_ tv: UITextView, editMenuForTextIn range: NSRange, suggestedActions: [UIMenuElement]) -> UIMenu? {
        if selectedRows() != nil, model?.total != nil {
            let a = UIAction(title: tr("copyAsExpr"), image: UIImage(systemName: "sum")) { [weak self] _ in self?.model?.copyTotal() }
            return UIMenu(children: [a] + suggestedActions)
        }
        var line: Int?
        for (idx, r) in lineRanges.enumerated() where range.location <= r.location + r.length {
            line = idx
            break
        }
        guard let l = line, l < results.count, results[l].display != nil else { return nil }
        let action = UIAction(title: tr("copyExprResult"), image: UIImage(systemName: "equal.square")) { [weak self] _ in
            self?.copyLine(l, full: true)
        }
        return UIMenu(children: [action] + suggestedActions)
    }

    private func copyLine(_ idx: Int, full: Bool) {
        guard idx < results.count, let d = results[idx].display else { return }
        let ls = lines
        model?.copy(line: idx < ls.count ? ls[idx] : "", result: d, full: full)
        flash(idx)
    }

    func copyAll() {
        model?.copyAll(lines: lines, results: results)
    }

    // MARK: - Editing

    func textViewDidChange(_ tv: UITextView) {
        if isHighlighting { return }
        model?.textChanged(text)
        recalc()
    }

    private var insertingReturn = false

    func textView(_ tv: UITextView, shouldChangeTextIn range: NSRange, replacementText t: String) -> Bool {
        if insertingReturn { return true }
        if t == "\n" {
            smartReturn()
            return false
        }
        if t.count == 1, let c = t.first, Typing.finishesNumber(c), range.length == 0, fixLeadingZero() {
            insertingReturn = true
            insertText(t)
            insertingReturn = false
            afterExternalChange()
            return false
        }
        return true
    }

    /// "0123" + space/operator/Enter → "0.123" (separator from settings).
    @discardableResult
    func fixLeadingZero() -> Bool {
        let sel = selectedRange
        guard sel.length == 0, markedTextRange == nil else { return false }
        let ns = text as NSString
        let lineStart = ns.lineRange(for: NSRange(location: sel.location, length: 0)).location
        let before = ns.substring(with: NSRange(location: lineStart, length: sel.location - lineStart))
        guard let off = Typing.leadingZeroFix(before) else { return false }
        selectedRange = NSRange(location: lineStart + off, length: 0)
        insertingReturn = true
        insertText(model?.decimalSeparator == "," ? "," : ".")
        insertingReturn = false
        selectedRange = NSRange(location: sel.location + 1, length: 0)
        return true
    }

    /// Enter never splits a line: it moves to the empty last line of the sheet (adding one if needed).
    func smartReturn() {
        if fixLeadingZero() { afterExternalChange() }
        recordCurrentLine()
        let ns = text as NSString
        let lastStart = ns.range(of: "\n", options: .backwards).location
        let last = lastStart == NSNotFound ? text ?? "" : ns.substring(from: lastStart + 1)
        selectedRange = NSRange(location: ns.length, length: 0)
        if !last.trimmingCharacters(in: .whitespaces).isEmpty {
            insertingReturn = true
            insertText("\n")
            insertingReturn = false
            afterExternalChange()
        }
        scrollCaretWithAir(keepLast: true)
    }

    /// The line with the caret goes to history (on Enter).
    func recordCurrentLine() {
        let loc = selectedRange.location
        let ls = lines
        for (idx, r) in lineRanges.enumerated() where loc <= r.location + r.length {
            if idx < results.count, idx < ls.count {
                model?.record(line: ls[idx], result: results[idx])
                learnHints(line: ls[idx], result: results[idx])
            }
            return
        }
    }

    func textViewDidChangeSelection(_ tv: UITextView) {
        scheduleSuggestions()
        updateTotal()
        if let w = currentWarning() { model?.status = "⚠ " + w } else if model?.statusIsCopy == false { model?.status = "" }
    }

    private func currentWarning() -> String? {
        let loc = selectedRange.location
        for (idx, r) in lineRanges.enumerated() where loc <= r.location + r.length {
            guard idx < results.count else { return nil }
            return results[idx].warning ?? (results[idx].display == nil && r.length > 0 ? results[idx].error : nil)
        }
        return nil
    }

    /// Inserts a key's text without doubling spaces: "100 usd" + " in " + " btc" → "100 usd in btc".
    func insert(_ s: String) {
        if let c = s.first, Typing.finishesNumber(c) { fixLeadingZero() }
        var piece = s
        let ns = text as NSString
        let sel = selectedRange
        // Inch fraction key: after a number or at the start it is an amount ("2¾″"),
        // after a word it is the precision of the answer ("10 mm in in ¹⁄₁₆").
        let fracKey = s.trimmingCharacters(in: .whitespaces)
        if AltKeys.frac.all.contains(fracKey), !AltKeys.symbols.contains(fracKey) {
            let lineStart = ns.lineRange(for: NSRange(location: sel.location, length: 0)).location
            let left = ns.substring(with: NSRange(location: lineStart, length: sel.location - lineStart))
                .trimmingCharacters(in: .whitespaces)
            if let last = left.last, last.isLetter || last == "″" || last == "′" || last == ")" {} else { piece += "″" }
            // "2" + "¾" → "2¾".
            if sel.location > 0, ns.substring(with: NSRange(location: sel.location - 1, length: 1)).first?.isNumber == true { piece = piece.trimmingCharacters(in: .whitespaces) }
        }
        let before: Character? = sel.location > 0 ? Character(ns.substring(with: NSRange(location: sel.location - 1, length: 1))) : nil
        let afterLoc = sel.location + sel.length
        let after: Character? = afterLoc < ns.length ? Character(ns.substring(with: NSRange(location: afterLoc, length: 1))) : nil
        if piece != " " && piece != "\n" {
            // No leading space at line start, after a space, or right after "/", "^", "(".
            if before == nil || before == " " || before == "\n" || before == "/" || before == "^" || before == "(" {
                piece = String(piece.drop(while: { $0 == " " }))
            }
            if after == " " { while piece.hasSuffix(" ") { piece.removeLast() } }
        } else if piece == " " && (before == " " || after == " ") {
            return
        }
        if piece.isEmpty { return }
        insertText(piece)
        afterExternalChange()
    }

    func deleteOne() {
        // Empty pair "(|)": both go.
        let ns = text as NSString
        let sel = selectedRange
        if sel.length == 0, sel.location > 0, sel.location < ns.length,
           ns.substring(with: NSRange(location: sel.location - 1, length: 2)) == "()" {
            selectedRange = NSRange(location: sel.location - 1, length: 2)
        }
        deleteBackward()
        afterExternalChange()
    }

    /// One "( )" key that guesses which bracket is meant:
    /// selection → wrapped; before a number → "("; after a number → ")" (a step over a ")"
    /// already there; with nothing open, "(" goes to the start of the expression);
    /// anywhere else (line start, after an operator) → "()" with the caret inside.
    func smartParen() {
        let ns = text as NSString
        let sel = selectedRange
        if sel.length > 0 {
            let inner = ns.substring(with: sel)
            insertText("(" + inner + ")")
            afterExternalChange()
            return
        }
        let loc = sel.location
        let nl = ns.range(of: "\n", options: .backwards, range: NSRange(location: 0, length: loc))
        let start = nl.location == NSNotFound ? 0 : nl.location + 1
        let line = ns.substring(with: NSRange(location: start, length: loc - start))
        let open = line.filter { $0 == "(" }.count - line.filter { $0 == ")" }.count
        let prev = line.last
        let next: Character? = loc < ns.length ? Character(ns.substring(with: NSRange(location: loc, length: 1))) : nil
        let closable = prev.map { $0.isNumber || $0.isLetter || $0 == ")" || $0 == "%" || $0 == "." || $0 == "!" } ?? false

        if closable, open > 0, next == ")" {
            selectedRange = NSRange(location: loc + 1, length: 0)   // step over the auto-inserted ")"
            afterExternalChange()
            return
        }
        if let n = next, n.isNumber || n.isLetter || n == "(" || n == "$" || n == "€" || n == "₴" {
            insertText("(")
        } else if closable && open > 0 {
            insertText(")")
        } else if closable {
            // Nothing open: close here and open at the start of the expression ("88 + 6" → "(88 + 6)").
            let lineNS = line as NSString
            let eq = lineNS.range(of: "=", options: .backwards)
            var openAt = eq.location == NSNotFound ? 0 : eq.location + 1
            while openAt < lineNS.length, lineNS.character(at: openAt) == 32 { openAt += 1 }
            textStorage.beginEditing()
            insertText(")")
            selectedRange = NSRange(location: start + openAt, length: 0)
            insertText("(")
            textStorage.endEditing()
            selectedRange = NSRange(location: loc + 2, length: 0)
        } else {
            insertText("()")
            selectedRange = NSRange(location: selectedRange.location - 1, length: 0)
        }
        afterExternalChange()
    }

    // MARK: - Keyboard mode and undo

    /// Digits keypad (operators are on the key bar) or the full text keyboard.
    var numericKeyboard: Bool {
        get { UserDefaults.standard.object(forKey: "numericKeyboard") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "numericKeyboard") }
    }

    func toggleKeyboard() {
        numericKeyboard.toggle()
        // Our own keypad works with any keyboard (also third-party ones like SwiftKey).
        inputView = numericKeyboard ? NumPad(target: self) : nil
        (inputAccessoryView as? KeyBar)?.updateModeKey()
        reloadInputViews()
    }

    func undoStep() {
        guard let um = undoManager, um.canUndo else { UINotificationFeedbackGenerator().notificationOccurred(.warning); return }
        um.undo()
        afterExternalChange()
    }

    func redoStep() {
        guard let um = undoManager, um.canRedo else { UINotificationFeedbackGenerator().notificationOccurred(.warning); return }
        um.redo()
        afterExternalChange()
    }

    func afterExternalChange() {
        model?.textChanged(text)
        recalc()
        scrollCaretWithAir()
        // Undo/redo and key presses do not always report a selection change: refresh the warning line.
        textViewDidChangeSelection(self)
    }

    func appendText(_ s: String) {
        let t = text.hasSuffix("\n") || text.isEmpty ? String(s.drop(while: { $0 == "\n" })) : s
        text += (text.isEmpty || text.hasSuffix("\n") ? "" : "\n") + t
        model?.textChanged(text)
        recalc()
        selectedRange = NSRange(location: (text as NSString).length, length: 0)
        scrollCaretWithAir()
    }

    /// No keypad while the demo lesson types.
    override var canBecomeFirstResponder: Bool {
        model?.demoRunning == true ? false : super.canBecomeFirstResponder
    }

    /// Demo lesson: shows text without touching undo or the saved sheet.
    func setDemoText(_ s: String) {
        text = s
        recalc()
        scrollRangeToVisible(NSRange(location: (s as NSString).length, length: 0))
    }

    func replaceAll(_ s: String) {
        // Through the undo-aware path so shake/⌘Z can bring it back.
        let all = textRange(from: beginningOfDocument, to: endOfDocument)
        if let all = all { replace(all, withText: s) } else { text = s }
        model?.textChanged(text)
        recalc()
    }
}

final class ResultLayer: UIView {
    weak var owner: CalcTextView?
    override func draw(_ rect: CGRect) {
        owner?.drawResults(rect)
    }
}

/// Key colors follow the sheet's highlighting: conversion words like keywords,
/// currencies and units like units, "#" like a comment.
enum KeyKind {
    case plain, keyword, unit, comment

    static var units: Set<String> { AltKeys.units }

    static func of(_ k: String) -> KeyKind {
        let convWords: Set<String> = ["in", "в", "у", "en", "at", "при", "of", "от", "від", "de"]
        if convWords.contains(k) { return .keyword }
        if units.contains(k) { return .unit }
        if k == "#" { return .comment }
        return .plain
    }

    var foreground: UIColor {
        switch self {
        case .plain: return .white
        case .keyword: return Theme.keyword
        case .unit: return Theme.unit
        case .comment: return Theme.comment
        }
    }

    /// Background tint, nil = the key's usual gray.
    var tint: UIColor? {
        switch self {
        case .keyword: return Theme.keyword.withAlphaComponent(0.22)
        case .unit: return Theme.unit.withAlphaComponent(0.12)
        default: return nil
        }
    }
}

/// Screen facts for the keypad and the key bar.
enum InputLayout {
    static func screen(_ w: UIWindow?) -> CGRect {
        w?.windowScene?.screen.bounds ?? UIScreen.main.bounds
    }

    /// iPhone held sideways: little height for the sheet.
    static func landscapePhone(_ w: UIWindow?) -> Bool {
        let b = screen(w)
        return UIDevice.current.userInterfaceIdiom == .phone && b.width > b.height
    }
}

/// Row of keys above the keyboard: operators, conversion words, currencies.
final class KeyBar: UIInputView {
    private weak var target: CalcTextView?
    private var modeKey: UIButton!
    private var scroll: UIScrollView!
    private let hints = SuggestRow()
    private var current = Suggestions.none

    init(target: CalcTextView) {
        self.target = target
        super.init(frame: CGRect(x: 0, y: 0, width: 320, height: 46), inputViewStyle: .keyboard)
        allowsSelfSizing = true
        let scroll = UIScrollView()
        self.scroll = scroll
        scroll.showsHorizontalScrollIndicator = false
        scroll.translatesAutoresizingMaskIntoConstraints = false
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 5
        stack.translatesAutoresizingMaskIntoConstraints = false
        let conv = AltKeys.convWord
        // Colored groups first (conversion word, then currencies and units), plain signs after.
        // One key per group of units (hold for the rest), every sign once.
        let keys: [String] = [conv] + AltKeys.groups.map(\.main)
            + ["+", "−", "×", "÷", "^", "(", ")", "%", "=", ":", "#"]
        let sep = target.model?.decimalSeparator == "," ? "," : "."
        for title in keys {
            let b = makeKey(title) { [weak self] in self?.target?.insert(AltKeys.text(title)) }
            let alts = AltKeys.of(title, sep: sep, bar: true)
            AltKeyHandler.attach(to: b, host: self, options: alts, caption: AltKeys.caption(title, options: alts), small: true) { [weak self] k in
                self?.target?.insert(AltKeys.text(k))
            }
            stack.addArrangedSubview(b)
        }
        addSubview(scroll)
        scroll.addSubview(stack)
        hints.translatesAutoresizingMaskIntoConstraints = false
        hints.isHidden = true
        hints.onPick = { [weak self] it in
            guard let self = self else { return }
            self.target?.pickSuggestion(it, self.current)
        }
        addSubview(hints)
        let done = makeKey("⌄") { [weak self] in self?.target?.resignFirstResponder() }
        done.translatesAutoresizingMaskIntoConstraints = false
        addSubview(done)
        // Fixed on the left: keyboard mode, undo (hold = redo)
        let left = UIStackView()
        left.axis = .horizontal
        left.spacing = 6
        left.translatesAutoresizingMaskIntoConstraints = false
        modeKey = makeKey("abc") { [weak self] in self?.target?.toggleKeyboard() }
        left.addArrangedSubview(modeKey)
        left.addArrangedSubview(makeUndoKey())
        addSubview(left)
        updateModeKey()
        NSLayoutConstraint.activate([
            left.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 6),
            left.topAnchor.constraint(equalTo: topAnchor, constant: 5),
            left.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -5),
            scroll.leadingAnchor.constraint(equalTo: left.trailingAnchor, constant: 8),
            scroll.trailingAnchor.constraint(equalTo: done.leadingAnchor, constant: -6),
            scroll.topAnchor.constraint(equalTo: topAnchor, constant: 5),
            scroll.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -5),
            hints.leadingAnchor.constraint(equalTo: scroll.leadingAnchor),
            hints.trailingAnchor.constraint(equalTo: scroll.trailingAnchor),
            hints.topAnchor.constraint(equalTo: scroll.topAnchor),
            hints.bottomAnchor.constraint(equalTo: scroll.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            stack.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor),
            done.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -6),
            done.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
        doneHeight = done.heightAnchor.constraint(equalToConstant: 36)
        barHeight = heightAnchor.constraint(equalToConstant: 46)
        NSLayoutConstraint.activate([doneHeight, barHeight])
    }

    required init?(coder: NSCoder) { fatalError() }

    private var barHeight: NSLayoutConstraint!
    private var doneHeight: NSLayoutConstraint!

    /// Lower bar on an iPhone held sideways.
    override func layoutSubviews() {
        super.layoutSubviews()
        let compact = InputLayout.landscapePhone(window)
        let h: CGFloat = compact ? 38 : 46
        if barHeight.constant != h {
            barHeight.constant = h
            doneHeight.constant = compact ? 30 : 36
        }
    }

    /// "abc" switches to the text keyboard, "123" back to the digits keypad.
    func updateModeKey() {
        let numeric = target?.numericKeyboard ?? true
        modeKey?.configuration?.title = numeric ? "abc" : "123"
        modeKey?.configuration?.baseBackgroundColor = UIColor(white: 0.45, alpha: 1)
        // In "123" mode the keypad has all signs; the bar only scrolls extras over the text keyboard.
        // Hints, when there are any, take the place of the extras.
        let hinting = !current.items.isEmpty
        scroll?.isHidden = numeric || hinting
        hints.isHidden = !hinting
    }

    func showSuggestions(_ s: Suggestions) {
        current = s
        hints.show(s.items)
        updateModeKey()
    }

    private var redoFired = false

    /// Tap = undo, hold = redo; a small ↷ in the corner tells that holding does something.
    private func makeUndoKey() -> UIButton {
        var cfg = UIButton.Configuration.plain()
        cfg.image = UIImage(systemName: "arrow.uturn.backward", withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .semibold))
        cfg.baseForegroundColor = UIColor(white: 0.85, alpha: 1)
        cfg.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 8, bottom: 6, trailing: 8)
        let b = UIButton(configuration: cfg)
        b.accessibilityLabel = tr("undo")
        b.accessibilityHint = tr("redo")
        b.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            if self.redoFired { self.redoFired = false; return }
            UIDevice.current.playInputClick()
            self.target?.undoStep()
        }, for: .touchUpInside)
        let hold = UILongPressGestureRecognizer(target: self, action: #selector(undoHeld(_:)))
        hold.minimumPressDuration = 0.45
        hold.cancelsTouchesInView = false
        b.addGestureRecognizer(hold)
        let badge = UIImageView(image: UIImage(systemName: "arrow.uturn.forward", withConfiguration: UIImage.SymbolConfiguration(pointSize: 8, weight: .bold)))
        badge.tintColor = UIColor(white: 0.85, alpha: 0.55)
        badge.translatesAutoresizingMaskIntoConstraints = false
        badge.isUserInteractionEnabled = false
        b.addSubview(badge)
        NSLayoutConstraint.activate([
            b.widthAnchor.constraint(equalToConstant: 40),
            badge.topAnchor.constraint(equalTo: b.topAnchor, constant: 1),
            badge.trailingAnchor.constraint(equalTo: b.trailingAnchor, constant: -1),
        ])
        return b
    }

    @objc private func undoHeld(_ g: UILongPressGestureRecognizer) {
        guard g.state == .began else { return }
        redoFired = true
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        target?.redoStep()
    }

    private func makeKey(_ title: String, action: @escaping () -> Void) -> UIButton {
        let kind = KeyKind.of(title)
        var cfg = UIButton.Configuration.filled()
        cfg.title = title
        cfg.baseBackgroundColor = kind.tint ?? UIColor(white: 0.32, alpha: 1)
        cfg.baseForegroundColor = kind.foreground
        cfg.cornerStyle = .medium
        cfg.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 7, bottom: 6, trailing: 7)
        cfg.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { a in
            var a = a
            a.font = UIFont.monospacedSystemFont(ofSize: title.count > 4 ? 14 : 17, weight: .medium)
            return a
        }
        let b = UIButton(configuration: cfg, primaryAction: UIAction { _ in
            UIDevice.current.playInputClick()
            action()
        })
        b.widthAnchor.constraint(greaterThanOrEqualToConstant: 34).isActive = true
        return b
    }
}

extension KeyBar: UIInputViewAudioFeedback {
    var enableInputClicksWhenVisible: Bool { true }
}

/// Digits keypad shown instead of the system keyboard in "123" mode.
final class NumPad: UIInputView, UIGestureRecognizerDelegate {
    private weak var target: CalcTextView?
    private var repeatTimer: Timer?
    private let grid = UIStackView()
    private var page = 0
    private var heightConstraint: NSLayoutConstraint!
    /// Demo lesson copy: keys do nothing, it shows holds and page flips by itself.
    private let preview: Bool
    /// Two dots under the keys: which page is on; a tap flips.
    private let dots = UIStackView()

    private var compact: Bool { InputLayout.landscapePhone(window) }

    /// iPhone in landscape: about a third of the screen height (lower on small phones), so the sheet stays visible.
    private var keypadHeight: CGFloat {
        if UIDevice.current.userInterfaceIdiom == .pad { return 300 }
        if preview { return 256 }
        guard compact else { return 236 }
        return min(150, max(112, InputLayout.screen(window).height * 0.34))
    }

    init(target: CalcTextView?, preview: Bool = false) {
        self.target = target
        self.preview = preview
        let h: CGFloat = UIDevice.current.userInterfaceIdiom == .pad ? 300 : (preview ? 256 : 236)
        super.init(frame: CGRect(x: 0, y: 0, width: 320, height: h), inputViewStyle: .keyboard)
        allowsSelfSizing = true
        grid.axis = .vertical
        grid.spacing = 6
        grid.distribution = .fillEqually
        grid.translatesAutoresizingMaskIntoConstraints = false
        addSubview(grid)
        NSLayoutConstraint.activate([
            grid.leadingAnchor.constraint(equalTo: safeAreaLayoutGuide.leadingAnchor, constant: 6),
            grid.trailingAnchor.constraint(equalTo: safeAreaLayoutGuide.trailingAnchor, constant: -6),
            grid.topAnchor.constraint(equalTo: topAnchor, constant: 6),
            // The demo copy has no home indicator strip: room for the page dots under the keys.
            grid.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor, constant: preview ? -24 : -4),
        ])
        heightConstraint = heightAnchor.constraint(equalToConstant: h)
        heightConstraint.isActive = true
        clipsToBounds = true

        dots.axis = .horizontal
        dots.spacing = 8
        dots.translatesAutoresizingMaskIntoConstraints = false
        for _ in 0..<2 {
            let d = UIView()
            d.layer.cornerRadius = 3.5
            d.translatesAutoresizingMaskIntoConstraints = false
            d.widthAnchor.constraint(equalToConstant: 7).isActive = true
            d.heightAnchor.constraint(equalToConstant: 7).isActive = true
            dots.addArrangedSubview(d)
        }
        addSubview(dots)
        NSLayoutConstraint.activate([
            dots.centerXAnchor.constraint(equalTo: centerXAnchor),
            dots.topAnchor.constraint(equalTo: grid.bottomAnchor, constant: preview ? 8 : 9),
        ])
        let dotsTap = UIButton(type: .custom)
        dotsTap.translatesAutoresizingMaskIntoConstraints = false
        dotsTap.accessibilityLabel = "#+= / 123"
        dotsTap.addAction(UIAction { [weak self] _ in self?.flip(1) }, for: .touchUpInside)
        addSubview(dotsTap)
        NSLayoutConstraint.activate([
            dotsTap.centerXAnchor.constraint(equalTo: dots.centerXAnchor),
            dotsTap.centerYAnchor.constraint(equalTo: dots.centerYAnchor),
            dotsTap.widthAnchor.constraint(equalToConstant: 88),
            dotsTap.heightAnchor.constraint(equalToConstant: 30),
        ])

        // A sideways swipe over the keys turns the page; with two pages it goes round either way.
        let swipe = UIPanGestureRecognizer(target: self, action: #selector(pageSwipe(_:)))
        swipe.delegate = self
        addGestureRecognizer(swipe)
        build()
    }

    // MARK: Pages

    private func markDots() {
        for (i, d) in dots.arrangedSubviews.enumerated() {
            d.backgroundColor = UIColor(white: 1, alpha: i == page ? 0.85 : 0.3)
        }
        // Only where there is room under the keys (the home indicator strip).
        dots.isHidden = safeAreaInsets.bottom < 16 && !preview
    }

    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        markDots()
    }

    /// Turns the page with a slide: `dir` 1 = the new page comes from the right.
    func flip(_ dir: CGFloat) {
        let w = bounds.width
        let old = grid.snapshotView(afterScreenUpdates: false)
        old?.frame = grid.frame
        if let o = old { addSubview(o) }
        page = page == 0 ? 1 : 0
        build()
        UIDevice.current.playInputClick()
        UISelectionFeedbackGenerator().selectionChanged()
        grid.transform = CGAffineTransform(translationX: dir * w, y: 0)
        UIView.animate(withDuration: 0.28, delay: 0, options: [.curveEaseOut]) {
            self.grid.transform = .identity
            old?.transform = CGAffineTransform(translationX: -dir * w, y: 0)
        } completion: { _ in old?.removeFromSuperview() }
    }

    /// Starts only for a clearly sideways move, and not on the keys that drag the caret.
    override func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        guard let pan = g as? UIPanGestureRecognizer, pan.view === self else { return super.gestureRecognizerShouldBegin(g) }
        let v = pan.velocity(in: self)
        guard abs(v.x) > abs(v.y) * 1.5 else { return false }
        var hit = hitTest(pan.location(in: self), with: nil)
        while let h = hit, !(h is UIButton) { hit = h.superview }
        if let b = hit as? UIButton, let t = b.configuration?.title, t == "␣" || t == "0" { return false }
        return true
    }

    @objc private func pageSwipe(_ g: UIPanGestureRecognizer) {
        let dx = g.translation(in: self).x
        switch g.state {
        case .changed:
            grid.transform = CGAffineTransform(translationX: dx * 0.5, y: 0)
        case .ended:
            let vx = g.velocity(in: self).x
            if abs(dx) > bounds.width * 0.18 || abs(vx) > 700 {
                grid.transform = .identity
                flip(dx < 0 ? 1 : -1)
            } else { fallthrough }
        default:
            UIView.animate(withDuration: 0.2) { self.grid.transform = .identity }
        }
    }

    // MARK: Demo lesson

    private var showRun = 0
    private var touchDot: UIView?

    /// Plays a hold on "0", a swipe to page 2, a hold on "kg" and a swipe back; repeats while on screen.
    func playShowcase() {
        showRun += 1
        let run = showRun
        var t: Double = 0
        func at(_ dt: Double, _ f: @escaping () -> Void) {
            t += dt
            DispatchQueue.main.asyncAfter(deadline: .now() + t) { [weak self] in
                guard let self = self, self.showRun == run, self.window != nil else { return }
                f()
            }
        }
        func hold(_ k: String, picks: [Int]) {
            at(0.5) { self.showTouch(on: k) }
            at(0.45) { self.demoPopup = self.showPopup(on: k) }
            for i in picks { at(0.6) { self.demoPopup?.select(i) } }
            at(0.8) { self.demoPopup?.removeFromSuperview(); self.demoPopup = nil; self.hideTouch() }
        }
        func swipe(_ dir: CGFloat) {
            at(0.6) { self.showSwipe(dir) }
            at(0.3) { self.flip(dir) }
        }
        if page != 0 { page = 0; build() }
        hold("0", picks: [1])
        swipe(1)
        hold("kg", picks: [3, 4])
        swipe(-1)
        at(1.2) { self.playShowcase() }
    }

    private var demoPopup: AltPopup?

    func stopShowcase() {
        showRun += 1
        demoPopup?.removeFromSuperview()
        demoPopup = nil
    }

    override func willMove(toWindow w: UIWindow?) {
        super.willMove(toWindow: w)
        if w == nil && preview { stopShowcase() }
    }

    private func button(_ title: String) -> UIButton? {
        func find(_ v: UIView) -> UIButton? {
            if let b = v as? UIButton, b.configuration?.title == title { return b }
            for s in v.subviews { if let b = find(s) { return b } }
            return nil
        }
        return find(grid)
    }

    private func makeTouch() -> UIView {
        let d = UIView(frame: CGRect(x: 0, y: 0, width: 46, height: 46))
        d.backgroundColor = UIColor(white: 1, alpha: 0.35)
        d.layer.cornerRadius = 23
        d.layer.borderWidth = 2
        d.layer.borderColor = UIColor(white: 1, alpha: 0.6).cgColor
        d.isUserInteractionEnabled = false
        addSubview(d)
        return d
    }

    private func showTouch(on k: String) {
        guard let b = button(k) else { return }
        let d = touchDot ?? makeTouch()
        touchDot = d
        d.center = b.convert(CGPoint(x: b.bounds.midX, y: b.bounds.midY + 6), to: self)
        d.alpha = 0
        d.transform = CGAffineTransform(scaleX: 1.4, y: 1.4)
        UIView.animate(withDuration: 0.2) { d.alpha = 1; d.transform = .identity }
    }

    private func hideTouch() {
        guard let d = touchDot else { return }
        UIView.animate(withDuration: 0.2) { d.alpha = 0 }
    }

    private func showSwipe(_ dir: CGFloat) {
        let d = touchDot ?? makeTouch()
        touchDot = d
        let y = grid.frame.midY
        d.center = CGPoint(x: bounds.midX + dir * bounds.width * 0.3, y: y)
        d.alpha = 1
        UIView.animate(withDuration: 0.45, delay: 0, options: [.curveEaseIn]) {
            d.center = CGPoint(x: self.bounds.midX - dir * self.bounds.width * 0.3, y: y)
        } completion: { _ in UIView.animate(withDuration: 0.15) { d.alpha = 0 } }
    }

    private func showPopup(on k: String) -> AltPopup? {
        guard let b = button(k) else { return nil }
        let host: UIView = window ?? self
        let opts = AltKeys.of(k, sep: ".")
        let r = b.convert(b.bounds, to: host)
        let longest = opts.map(\.count).max() ?? 1
        let cellW = max(longest > 4 ? 76 : (longest > 2 ? 60 : 48), min(64, r.width))
        let p = AltPopup(options: opts, cellWidth: cellW, cellHeight: 42)
        p.frame.origin = CGPoint(x: max(4, min(host.bounds.width - p.bounds.width - 4, r.midX - cellW / 2 - 4)),
                                 y: r.minY - p.bounds.height - 6)
        host.addSubview(p)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        return p
    }

    private var builtCompact = false

    /// Follows rotation: checked on every layout pass (size classes alone miss some cases).
    override func layoutSubviews() {
        super.layoutSubviews()
        let h = keypadHeight
        if heightConstraint.constant != h { heightConstraint.constant = h }
        if compact != builtCompact {
            builtCompact = compact
            grid.spacing = compact ? 4 : 6
            build()
        }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        setNeedsLayout()
    }

    /// Page 1: digits. Page 2 ("#+="): powers, currencies, units, conversion word.
    private func build() {
        markDots()
        grid.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let sep = target?.model?.decimalSeparator == "," ? "," : "."
        let conv = AltKeys.convWord
        let rows: [[String]] = page == 0 ? [
            ["7", "8", "9", "÷", "%"],
            ["4", "5", "6", "×", "( )"],
            ["1", "2", "3", "−", "⌫"],
            ["#+=", "0", sep, "+", "⏎"],
        ] : [
            ["USD", "BTC", "mm", "kg", "^", "%"],
            ["l", "h", "km/h", "°C", "=", ":"],
            ["m²", "¹⁄₁₆", "l/100km", "#", "( )", "⌫"],
            ["123", conv, "␣", "⏎"],
        ]
        if compact && page == 0 {
            buildWide(center: rows, conv: conv)
            return
        }
        for row in rows {
            grid.addArrangedSubview(keyRow(row, spacing: compact ? 5 : 6))
        }
    }

    private func keyRow(_ keys: [String], spacing: CGFloat) -> UIStackView {
        let r = UIStackView()
        r.axis = .horizontal
        r.spacing = spacing
        r.distribution = .fillEqually
        guard keys.contains("␣") && keys.count < 5 else {
            for k in keys { r.addArrangedSubview(key(k)) }
            return r
        }
        // Wide space bar: two key widths, the rest one each.
        r.distribution = .fill
        var first: UIView?
        for k in keys {
            let b = key(k)
            r.addArrangedSubview(b)
            if let f = first {
                b.widthAnchor.constraint(equalTo: f.widthAnchor, multiplier: k == "␣" ? 2 : 1,
                                         constant: k == "␣" ? spacing : 0).isActive = true
            } else {
                first = b
            }
        }
        return r
    }

    /// iPhone held sideways: the digits stay a normal-width block in the middle,
    /// the free sides get the most used extras (units on the left, words and signs on the right).
    private func buildWide(center: [[String]], conv: String) {
        let left: [[String]] = [["USD", "BTC"], ["mm", "kg"], ["l", "h"], ["km/h", "°C"]]
        let right: [[String]] = [["m²", "¹⁄₁₆"], [conv, "l/100km"], ["=", ":"], ["␣", "#"]]
        for i in 0..<center.count {
            let l = keyRow(left[i], spacing: 5)
            let c = keyRow(center[i], spacing: 5)
            let r = keyRow(right[i], spacing: 5)
            let row = UIStackView(arrangedSubviews: [l, c, r])
            row.axis = .horizontal
            row.spacing = 14
            row.distribution = .fill
            // 2 + 5 + 2 keys of the same width.
            l.widthAnchor.constraint(equalTo: c.widthAnchor, multiplier: 2.0 / 5.0, constant: -3).isActive = true
            r.widthAnchor.constraint(equalTo: l.widthAnchor).isActive = true
            grid.addArrangedSubview(row)
        }
    }

    required init?(coder: NSCoder) { fatalError() }

    private func key(_ k: String) -> UIButton {
        let isDigit = (k.first?.isNumber == true && k != "123" && !AltKeys.units.contains(k)) || k == "." || k == ","
        let small = compact
        let kind = KeyKind.of(k)
        var cfg = UIButton.Configuration.filled()
        cfg.title = k
        cfg.cornerStyle = .medium
        cfg.baseForegroundColor = kind.foreground
        cfg.baseBackgroundColor = k == "⏎" ? Theme.result.withAlphaComponent(0.55)
            : (kind.tint ?? (isDigit ? UIColor(white: 0.36, alpha: 1) : UIColor(white: 0.24, alpha: 1)))
        cfg.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { a in
            var a = a
            a.font = UIFont.systemFont(ofSize: small ? (isDigit ? 20 : (k.count > 4 ? 12 : (k.count > 2 ? 15 : 17)))
                                       : (isDigit ? 26 : (k.count > 4 ? 15 : (k.count > 2 ? 18 : 22))), weight: isDigit ? .regular : .medium)
            return a
        }
        // "l/100km", "km/h": one line, shrunk to fit the key.
        cfg.titleLineBreakMode = .byClipping
        cfg.contentInsets.leading = 2
        cfg.contentInsets.trailing = 2
        let b = UIButton(configuration: cfg)
        b.titleLabel?.numberOfLines = 1
        b.titleLabel?.adjustsFontSizeToFitWidth = true
        b.titleLabel?.minimumScaleFactor = 0.5
        if k == "␣" || k == "0" {
            // Drag along the space bar (or "0" on the digits page): the caret follows the finger.
            // Holding still first still opens the key's extras.
            let pan = UIPanGestureRecognizer(target: self, action: #selector(spaceDrag(_:)))
            b.addGestureRecognizer(pan)
        }
        if k == "⌫" {
            b.addTarget(self, action: #selector(backDown), for: .touchDown)
            b.addTarget(self, action: #selector(backUp), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        } else {
            b.addAction(UIAction { [weak self] _ in
                UIDevice.current.playInputClick()
                self?.press(k)
            }, for: .touchUpInside)
            let sep = target?.model?.decimalSeparator == "," ? "," : "."
            let alts = AltKeys.of(k, sep: sep)
            AltKeyHandler.attach(to: b, host: self, options: alts, caption: AltKeys.caption(k, options: alts), small: small) { [weak self] alt in
                self?.target?.insert(AltKeys.text(alt))
            }
        }
        return b
    }

    private func press(_ k: String) {
        if preview {
            if k == "#+=" || k == "123" { flip(1) }
            return
        }
        guard let t = target else { return }
        let conv = AltKeys.convWord
        switch k {
        case "#+=", "123":
            flip(1)
        case "⏎": t.smartReturn()
        case "( )": t.smartParen()
        case conv: t.insert(" \(conv) ")
        default: t.insert(AltKeys.text(k))
        }
    }

    @objc private func backDown() {
        UIDevice.current.playInputClick()
        target?.deleteOne()
        repeatTimer?.invalidate()
        repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.45, repeats: false) { [weak self] _ in
            self?.repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
                self?.target?.deleteOne()
            }
        }
    }

    private var dragOrigin: CGPoint?
    private let dragTick = UISelectionFeedbackGenerator()

    @objc private func spaceDrag(_ g: UIPanGestureRecognizer) {
        guard let t = target else { return }
        switch g.state {
        case .began:
            guard let r = t.selectedTextRange else { return }
            let c = t.caretRect(for: r.end)
            dragOrigin = CGPoint(x: c.midX, y: c.midY)
            dragTick.prepare()
        case .changed:
            guard let o = dragOrigin else { return }
            let d = g.translation(in: self)
            let p = CGPoint(x: o.x + d.x, y: o.y + d.y * 0.6)
            guard let pos = t.closestPosition(to: p) else { return }
            if let cur = t.selectedTextRange, t.compare(cur.start, to: pos) == .orderedSame, cur.isEmpty { return }
            t.selectedTextRange = t.textRange(from: pos, to: pos)
            t.scrollCaretWithAir()
            dragTick.selectionChanged()
        default:
            dragOrigin = nil
        }
    }

    @objc private func backUp() {
        repeatTimer?.invalidate()
        repeatTimer = nil
    }
}

extension NumPad: UIInputViewAudioFeedback {
    var enableInputClicksWhenVisible: Bool { true }
}

/// SwiftUI wrapper for the editor.
struct CalcEditor: UIViewRepresentable {
    let model: CalcModel

    func makeUIView(context: Context) -> CalcTextView {
        let tv = CalcTextView(model: model)
        model.editor = tv
        return tv
    }

    func updateUIView(_ tv: CalcTextView, context: Context) {}
}
