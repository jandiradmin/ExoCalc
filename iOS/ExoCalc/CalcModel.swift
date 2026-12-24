import SwiftUI
import UIKit
import ExoCalcCore

/// Sheet, engine, rates and settings of the iPhone/iPad app.
final class CalcModel: ObservableObject {
    let rates: RateStore
    let engine: Engine
    /// Rates, time and random numbers each line got when it was first calculated.
    let pins = PinStore(url: CalcModel.dir.appendingPathComponent("pins.json"))
    /// "expression = result" lines: added on Enter, on copy and when the sheet is cleared.
    let history = History(url: CalcModel.dir.appendingPathComponent("history.json"))
    private let d = UserDefaults.standard
    /// iCloud sync (set up at the end of init).
    private(set) var sync: CloudSync!
    /// True while a change from another device is being applied: it must not count as a local edit.
    private var applyingRemote = false

    @Published var status = ""
    @Published var statusIsCopy = false
    /// Sum of the column, or of the selected rows; shown at the right of the status line.
    @Published var total: ColumnTotal?
    /// The last line with a result, for the share button.
    @Published var lastAnswer: LastAnswer?
    @Published var ratesStatus = ""
    /// Demo lesson step on screen, nil when no demo runs.
    @Published var demoStep: Int?
    /// Nothing saved yet: the first launch starts with the demo.
    var pendingDemo = false
    private var demoSaved = ""
    private var demoShown = ""
    private var demoTimer: Timer?
    var demoRunning: Bool { demoStep != nil }

    @Published var decimalSeparator: String { didSet { d.set(decimalSeparator, forKey: "decimalSeparator"); fixGrouping(); settingsChanged(); editor?.rebuildKeys() } }
    @Published var groupingSeparator: String { didSet { d.set(groupingSeparator, forKey: "groupingSeparator"); fixGrouping(); settingsChanged() } }
    @Published var decimals: Int { didSet { d.set(decimals, forKey: "decimals"); settingsChanged() } }
    @Published var trimZeros: Bool { didSet { d.set(trimZeros, forKey: "trimZeros"); settingsChanged() } }
    @Published var dateFormat: String { didSet { d.set(dateFormat, forKey: "dateFormat"); settingsChanged() } }
    @Published var useNBU: Bool { didSet { d.set(useNBU, forKey: "useNBU"); if rates.useNBU != useNBU { rates.useNBU = useNBU; pins.clearRates() }; settingsChanged() } }
    /// Show only the last 20 lines when coming back; older ones are above, scroll up to see them.
    @Published var lastLinesOnly: Bool { didSet { d.set(lastLinesOnly, forKey: "lastLinesOnly"); editor?.updateAir() } }
    /// Confirmation before "Clear Sheet"; "don't ask again" in the dialog turns it off.
    @Published var askBeforeClear: Bool { didSet { d.set(askBeforeClear, forKey: "askBeforeClear") } }
    @Published var fontSize: Double { didSet { d.set(fontSize, forKey: "fontSize"); editor?.applyFont() } }
    @Published var language: String {
        didSet {
            d.set(language, forKey: "language")
            let was = L10n.lang
            L10n.lang = L10n.resolve(language)
            if L10n.lang != was { retranslateExamples() }
            settingsChanged(); editor?.rebuildKeys()
        }
    }

    /// The editor registers itself here.
    weak var editor: CalcTextView?
    private(set) var text: String
    private var statusUntil = Date.distantPast
    private var saveWork: DispatchWorkItem?

    static let dir: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let u = base.appendingPathComponent("ExoCalc", isDirectory: true)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }()
    private static var sheetURL: URL { dir.appendingPathComponent("sheet.txt") }

    init() {
        let d = UserDefaults.standard
        d.register(defaults: [
            "decimalSeparator": ".", "groupingSeparator": ",", "decimals": 2, "trimZeros": true,
            "dateFormat": "dmy", "useNBU": true, "language": "", "fontSize": 15.0,
        ])
        decimalSeparator = d.string(forKey: "decimalSeparator") ?? "."
        groupingSeparator = d.string(forKey: "groupingSeparator") ?? ","
        decimals = d.integer(forKey: "decimals")
        trimZeros = d.bool(forKey: "trimZeros")
        dateFormat = d.string(forKey: "dateFormat") ?? "dmy"
        useNBU = d.bool(forKey: "useNBU")
        fontSize = d.double(forKey: "fontSize")
        lastLinesOnly = d.bool(forKey: "lastLinesOnly")
        askBeforeClear = d.object(forKey: "askBeforeClear") as? Bool ?? true
        let lang = d.string(forKey: "language") ?? ""
        language = lang
        L10n.lang = L10n.resolve(lang)

        let rs = RateStore(cacheURL: CalcModel.dir.appendingPathComponent("rates.json"))
        rs.useNBU = d.bool(forKey: "useNBU")
        rates = rs
        engine = Engine(rates: rs)
        text = ""
        engine.settings = calcSettings
        if let saved = try? String(contentsOf: CalcModel.sheetURL, encoding: .utf8) {
            text = saved
        } else {
            pendingDemo = true
        }
        // After an update to a new version the demo shows once more (what is new is in it).
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        if d.string(forKey: "demoVersion") != version { pendingDemo = true }
        rates.onChange = { [weak self] in
            self?.editor?.recalc()
            self?.updateRatesStatus()
        }
        updateRatesStatus()
        refreshRatesIfNeeded()

        let sync = CloudSync(model: self)
        sync.prepare(sheetURL: CalcModel.sheetURL)
        self.sync = sync
        history.onChange = { [weak sync] in sync?.pushHistorySoon() }
        sync.start()
    }

    /// Sync switched on in Settings: send/receive everything now.
    var icloudSync: Bool {
        get { d.bool(forKey: "icloudSync") }
        set { objectWillChange.send(); d.set(newValue, forKey: "icloudSync"); if newValue { sync.start() } }
    }

    var calcSettings: CalcSettings {
        var s = CalcSettings()
        s.decimalSeparator = decimalSeparator == "," ? "," : "."
        s.groupingSeparator = groupingSeparator
        s.decimals = max(0, min(10, decimals))
        s.trimZeros = trimZeros
        s.dateFormat = dateFormat
        return s
    }

    private func fixGrouping() {
        if groupingSeparator == decimalSeparator {
            groupingSeparator = decimalSeparator == "," ? " " : ","
        }
    }

    private func settingsChanged() {
        engine.settings = calcSettings
        editor?.recalc()
        updateRatesStatus()
        if !applyingRemote { sync?.settingsEditedLocally() }
    }

    func applyRemoteSettings(_ s: [String: Any]) {
        applyingRemote = true
        defer { applyingRemote = false }
        if let v = s["decimalSeparator"] as? String, v != decimalSeparator { decimalSeparator = v }
        if let v = s["groupingSeparator"] as? String, v != groupingSeparator { groupingSeparator = v }
        if let v = s["decimals"] as? Int, v != decimals { decimals = v }
        if let v = s["trimZeros"] as? Bool, v != trimZeros { trimZeros = v }
        if let v = s["dateFormat"] as? String, v != dateFormat { dateFormat = v }
        if let v = s["useNBU"] as? Bool, v != useNBU { useNBU = v }
        if let v = s["language"] as? String, v != language { language = v }
    }

    // MARK: - Sheet

    func textChanged(_ s: String) {
        // The demo types on a borrowed sheet: nothing of it is saved or synced.
        if demoRunning { return }
        if s != text && !applyingRemote { sync?.sheetEditedLocally() }
        text = s
        scheduleSave()
    }

    /// Another device's sheet replaces this one (undo brings the old text back).
    func applyRemoteSheet(_ s: String) {
        applyingRemote = true
        defer { applyingRemote = false }
        if let ed = editor { ed.replaceAll(s) } else { text = s }
        try? text.write(to: CalcModel.sheetURL, atomically: true, encoding: .utf8)
        flash(tr("sheetFromCloud"))
    }

    /// Lines of a sheet that lost a sync conflict: those with a result go to history.
    func recordLines(_ sheet: String, note: String) {
        let lines = sheet.components(separatedBy: "\n")
        for (line, r) in zip(lines, engine.evaluate(lines: lines)) {
            let t = line.trimmingCharacters(in: .whitespaces)
            guard let v = r.display, !t.isEmpty, !t.hasPrefix("#") else { continue }
            history.add(line: line, result: v, note: note)
        }
    }

    private func scheduleSave() {
        saveWork?.cancel()
        let w = DispatchWorkItem { [weak self] in self?.save() }
        saveWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: w)
    }

    func save() {
        if demoRunning { return }
        pins.save()
        try? text.write(to: CalcModel.sheetURL, atomically: true, encoding: .utf8)
        sync?.pushSheet()
    }

    func evaluate(_ lines: [String]) -> [LineResult] {
        let res = engine.evaluate(lines: lines, pins: pins)
        if pins.changed { scheduleSave() }
        return res
    }

    // MARK: - Demo lesson

    /// Types example lines step by step on an empty sheet; the user's sheet comes back at the end.
    func startDemo() {
        guard !demoRunning, let ed = editor else { return }
        demoSaved = text
        demoShown = ""
        d.set(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "", forKey: "demoVersion")
        ed.resignFirstResponder()
        ed.isEditable = false
        ed.contentInset.bottom = 200   // room under the demo card
        ed.setDemoText("")
        demoStep = 0
        typeDemoStep()
    }

    func nextDemoStep() {
        guard let step = demoStep else { return }
        if step + 1 >= Examples.demoSteps().count { endDemo(); return }
        finishTyping()
        demoStep = step + 1
        typeDemoStep()
    }

    func endDemo() {
        demoTimer?.invalidate()
        demoTimer = nil
        demoStep = nil
        editor?.isEditable = true
        editor?.contentInset.bottom = 0
        editor?.setDemoText(demoSaved)
        text = demoSaved
        flash(tr("demoDone"))
    }

    private var demoTarget = ""

    private func typeDemoStep() {
        guard let step = demoStep else { return }
        let lines = Examples.demoSteps()[step].lines
        guard !lines.isEmpty else { return }
        demoTarget = demoShown + (demoShown.isEmpty ? "" : "\n\n") + lines.joined(separator: "\n")
        demoTimer?.invalidate()
        demoTimer = Timer.scheduledTimer(withTimeInterval: 0.04, repeats: true) { [weak self] t in
            guard let self = self else { t.invalidate(); return }
            guard self.demoShown.count < self.demoTarget.count else { t.invalidate(); return }
            self.demoShown = String(self.demoTarget.prefix(self.demoShown.count + 1))
            self.editor?.setDemoText(self.demoShown)
        }
    }

    /// "Next" pressed while typing: show the whole step at once.
    private func finishTyping() {
        demoTimer?.invalidate()
        if demoShown.count < demoTarget.count {
            demoShown = demoTarget
            editor?.setDemoText(demoShown)
        }
    }

    /// The examples block, if nobody edited it, follows the new language.
    private func retranslateExamples() {
        guard !demoRunning,
              let t = Examples.retranslated(text, newBlock: Examples.welcomeLines(hotkey: nil).joined(separator: "\n"))
        else { return }
        if let ed = editor { ed.replaceAll(t) } else { text = t; save() }
    }

    func insertExamples() {
        editor?.appendText("\n" + Examples.welcomeLines(hotkey: nil).joined(separator: "\n"))
    }

    func insertLine(_ s: String) {
        editor?.appendText(s)
    }

    func clearSheet() {
        if let ed = editor {
            for (line, r) in zip(ed.lines, ed.results) { record(line: line, result: r) }
        }
        editor?.replaceAll("")
        flash(tr("clearedTouch"))
    }

    /// Saves a line to history if it calculated to something (comments and errors are skipped).
    func record(line: String, result r: LineResult) {
        let t = line.trimmingCharacters(in: .whitespaces)
        guard let d = r.display, !t.isEmpty, !t.hasPrefix("#") else { return }
        history.add(line: line, result: d)
    }

    // MARK: - Copy

    func copy(line: String, result: String, full: Bool) {
        let s = full ? "\(Examples.expression(ofLine: line)) = \(result)" : result
        history.add(line: line, result: result)
        UIPasteboard.general.string = s
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        flash(tr("copied", s))
    }

    /// Σ: the total, or with rows selected the rows as one expression.
    func copyTotal() {
        guard let s = editor.flatMap({ $0.hasRowSelection ? $0.selectionExpression() : total?.number }) else {
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            return
        }
        UIPasteboard.general.string = s
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        flash(tr("copied", s))
    }

    func copyAll(lines: [String], results: [LineResult]) {
        let out = zip(lines, results).map { line, r -> String in
            let t = line.trimmingCharacters(in: .whitespaces)
            guard let d = r.display, !t.isEmpty, !t.hasPrefix("#") else { return line }
            return "\(Examples.expression(ofLine: line)) = \(d)"
        }
        UIPasteboard.general.string = out.joined(separator: "\n")
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        flash(tr("copiedAll"))
    }

    func flash(_ s: String) {
        status = s
        statusIsCopy = true
        statusUntil = Date().addingTimeInterval(2.5)
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { [weak self] in
            guard let self = self, Date() >= self.statusUntil else { return }
            self.statusIsCopy = false
            self.status = ""
        }
    }

    // MARK: - Rates

    func refreshRatesIfNeeded() {
        if rates.isStale { refreshRates() }
    }

    func refreshRates() {
        rates.refresh { [weak self] _ in self?.updateRatesStatus() }
    }

    func updateRatesStatus() {
        var s: String
        if let u = rates.updated {
            let f = DateFormatter()
            f.dateStyle = .short
            f.timeStyle = .short
            s = tr("ratesUpdated", f.string(from: u))
        } else {
            s = tr("ratesNotLoaded")
        }
        if useNBU, let nd = rates.nbuDate { s += " · " + tr("nbuOn", nd) }
        ratesStatus = s
    }
}
