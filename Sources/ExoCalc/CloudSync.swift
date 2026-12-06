import AppKit
import ExoCalcCore

/// iCloud sync with iPhone/iPad and other Macs on the same Apple ID (iCloud key-value store, up to 1 MB).
/// Same keys and rules as the iOS app: the most recently edited sheet wins (the other one's lines go
/// to history, marked "from <device>"), history is a union, settings follow the latest change
/// (font, hotkey and window options stay per device). Exchange rates are not synced.
/// Works only in the Developer ID build signed with the iCloud entitlement; elsewhere the store stays empty.
final class CloudSync {
    private let kv = NSUbiquitousKeyValueStore.default
    private let d = UserDefaults.standard
    private weak var calc: CalcWindowController?
    private let history: History
    private var observer: NSObjectProtocol?
    private var historyWork: DispatchWorkItem?
    /// Set while remote settings are written, so they are not sent straight back.
    private(set) var applyingRemote = false

    static let settingKeys = ["decimalSeparator", "groupingSeparator", "decimals", "trimZeros", "dateFormat", "useNBU", "language"]
    private static let cloudHistoryLimit = 1500

    var enabled: Bool { d.bool(forKey: "icloudSync") }
    static var device: String { Host.current().localizedName ?? "Mac" }

    init(calc: CalcWindowController, history: History) {
        self.calc = calc
        self.history = history
        d.register(defaults: ["icloudSync": true])
        observer = NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: kv, queue: .main
        ) { [weak self] _ in self?.pull() }
        history.onChange = { [weak self] in self?.pushHistorySoon() }
    }

    deinit { if let o = observer { NotificationCenter.default.removeObserver(o) } }

    func start() {
        guard enabled else { return }
        kv.synchronize()
        pull()
    }

    // MARK: - Local edits

    private var sheetEdited: Double {
        get { d.double(forKey: "sync.sheetEdited") }
        set { d.set(newValue, forKey: "sync.sheetEdited") }
    }
    private var sheetBase: Double {
        get { d.double(forKey: "sync.sheetBase") }
        set { d.set(newValue, forKey: "sync.sheetBase") }
    }
    private var settingsEdited: Double {
        get { d.double(forKey: "sync.settingsEdited") }
        set { d.set(newValue, forKey: "sync.settingsEdited") }
    }

    /// First run with sync: an existing sheet counts as edited when its file was last written.
    func prepare() {
        guard d.object(forKey: "sync.sheetEdited") == nil else { return }
        let m = (try? FileManager.default.attributesOfItem(atPath: Storage.sheetURL.path)[.modificationDate]) as? Date
        sheetEdited = m?.timeIntervalSince1970 ?? 0
    }

    func sheetEditedLocally() { sheetEdited = Date().timeIntervalSince1970 }

    /// Settings changed here; only the shared ones count.
    private var lastSettings: [String: String] = [:]
    func settingsMaybeChanged() {
        guard !applyingRemote else { return }
        let now = currentSettings().mapValues { "\($0)" }
        if lastSettings.isEmpty { lastSettings = now; return }
        guard now != lastSettings else { return }
        lastSettings = now
        settingsEdited = Date().timeIntervalSince1970
        pushSettings()
    }

    private func currentSettings() -> [String: Any] {
        var s: [String: Any] = [:]
        for k in CloudSync.settingKeys { if let v = d.object(forKey: k) { s[k] = v } }
        return s
    }

    // MARK: - Push

    func pushSheet() {
        guard enabled, let c = calc, !c.demo.running else { return }
        let text = c.textView.string
        if kv.string(forKey: "sheet.text") == text { sheetBase = max(sheetBase, sheetEdited); return }
        if kv.double(forKey: "sheet.date") > sheetBase { pullSheet(); return }
        let date = max(sheetEdited, 1)
        kv.set(text, forKey: "sheet.text")
        kv.set(date, forKey: "sheet.date")
        kv.set(CloudSync.device, forKey: "sheet.device")
        sheetBase = date
    }

    func pushHistorySoon() {
        guard enabled else { return }
        historyWork?.cancel()
        let w = DispatchWorkItem { [weak self] in self?.pushHistory() }
        historyWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: w)
    }

    private func pushHistory() {
        guard enabled else { return }
        let list = Array(history.entries.prefix(CloudSync.cloudHistoryLimit))
        guard let data = try? JSONEncoder().encode(list) else { return }
        if kv.data(forKey: "history") != data { kv.set(data, forKey: "history") }
        kv.set(history.deleted.map(\.uuidString), forKey: "history.deleted")
        kv.set(history.clearedAt == .distantPast ? 0 : history.clearedAt.timeIntervalSince1970, forKey: "history.clearedAt")
    }

    private func pushSettings() {
        guard enabled else { return }
        kv.set(currentSettings(), forKey: "settings")
        kv.set(settingsEdited, forKey: "settings.date")
    }

    // MARK: - Pull

    func pull() {
        guard enabled, calc?.demo.running != true else { return }
        pullSheet()
        pullHistory()
        pullSettings()
    }

    private func pullSheet() {
        guard let c = calc else { return }
        let text = c.textView.string
        guard let rText = kv.string(forKey: "sheet.text") else { pushSheet(); return }
        let rDate = kv.double(forKey: "sheet.date")
        if rText == text { sheetBase = max(sheetBase, rDate, sheetEdited); return }
        let localDirty = sheetEdited > sheetBase
        if rDate <= sheetBase {
            if localDirty { pushSheet() }
            return
        }
        let rDevice = kv.string(forKey: "sheet.device") ?? "?"
        if !localDirty {
            c.applyRemoteSheet(rText)
            sheetBase = rDate
            return
        }
        // Both changed since the last sync: the newer sheet wins, the other one's lines go to history.
        if rDate > sheetEdited {
            c.recordLines(text, note: tr("fromDevice", CloudSync.device, stamp(sheetEdited)))
            c.applyRemoteSheet(rText)
            sheetBase = rDate
        } else {
            c.recordLines(rText, note: tr("fromDevice", rDevice, stamp(rDate)))
            sheetBase = rDate
            pushSheet()
        }
    }

    private func pullHistory() {
        let remote = kv.data(forKey: "history").flatMap { try? JSONDecoder().decode([History.Entry].self, from: $0) } ?? []
        let rDeleted = Set((kv.array(forKey: "history.deleted") as? [String] ?? []).compactMap(UUID.init))
        let rc = kv.double(forKey: "history.clearedAt")
        history.merge(remote: remote, remoteDeleted: rDeleted, remoteClearedAt: rc > 0 ? Date(timeIntervalSince1970: rc) : .distantPast)
        let mine = Array(history.entries.prefix(CloudSync.cloudHistoryLimit))
        if mine.map(\.id) != remote.prefix(CloudSync.cloudHistoryLimit).map(\.id) { pushHistorySoon() }
    }

    private func pullSettings() {
        let rDate = kv.double(forKey: "settings.date")
        if rDate > settingsEdited, let s = kv.dictionary(forKey: "settings") {
            applyingRemote = true
            let a = AppSettings.shared
            if let v = s["decimalSeparator"] as? String, v != a.decimalSeparator { a.decimalSeparator = v }
            if let v = s["groupingSeparator"] as? String, v != a.groupingSeparator { a.groupingSeparator = v }
            if let v = s["decimals"] as? Int, v != a.decimals { a.decimals = v }
            if let v = s["trimZeros"] as? Bool, v != a.trimZeros { a.trimZeros = v }
            if let v = s["dateFormat"] as? String, v != a.dateFormat { a.dateFormat = v }
            if let v = s["useNBU"] as? Bool, v != a.useNBU { a.useNBU = v }
            if let v = s["language"] as? String, v != a.language { a.language = v }
            settingsEdited = rDate
            lastSettings = currentSettings().mapValues { "\($0)" }
            // AppSettings reports changes asynchronously; keep the guard until they are applied.
            DispatchQueue.main.async { self.applyingRemote = false }
        } else if settingsEdited > rDate {
            pushSettings()
        }
    }

    private func stamp(_ t: Double) -> String {
        let f = DateFormatter()
        f.dateStyle = .short
        f.timeStyle = .short
        return f.string(from: Date(timeIntervalSince1970: t))
    }
}
