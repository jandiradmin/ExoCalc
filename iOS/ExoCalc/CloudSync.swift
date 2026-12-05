import Foundation
import UIKit
import ExoCalcCore

/// iCloud sync between devices on the same Apple ID (iCloud key-value store, up to 1 MB).
/// Sheet: the most recently edited one wins; if both devices changed it, the lines of the other one
/// go to history marked "from <device>". History: union. Settings: most recently changed (font size stays per device).
/// Exchange rates are not synced.
final class CloudSync {
    private let kv = NSUbiquitousKeyValueStore.default
    private let d = UserDefaults.standard
    private weak var model: CalcModel?
    private var observer: NSObjectProtocol?
    private var historyWork: DispatchWorkItem?

    static let settingKeys = ["decimalSeparator", "groupingSeparator", "decimals", "trimZeros", "dateFormat", "useNBU", "language"]
    /// History entries sent to iCloud (each ~150 bytes in JSON; the store holds 1 MB).
    private static let cloudHistoryLimit = 1500

    var enabled: Bool { d.bool(forKey: "icloudSync") }
    static var device: String { UIDevice.current.model }

    init(model: CalcModel) {
        self.model = model
        d.register(defaults: ["icloudSync": true])
        observer = NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: kv, queue: .main
        ) { [weak self] _ in self?.pull() }
    }

    deinit { if let o = observer { NotificationCenter.default.removeObserver(o) } }

    func start() {
        guard enabled else { return }
        kv.synchronize()
        pull()
    }

    // MARK: - Local edits

    /// Time of the last local sheet edit and of the iCloud version this device last matched.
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

    /// First run with sync: an existing sheet counts as edited when its file was last written,
    /// so it is not silently replaced by another device's sheet.
    func prepare(sheetURL: URL) {
        guard d.object(forKey: "sync.sheetEdited") == nil else { return }
        let m = (try? FileManager.default.attributesOfItem(atPath: sheetURL.path)[.modificationDate]) as? Date
        sheetEdited = m?.timeIntervalSince1970 ?? 0
    }

    func sheetEditedLocally() { sheetEdited = Date().timeIntervalSince1970 }
    func settingsEditedLocally() {
        settingsEdited = Date().timeIntervalSince1970
        pushSettings()
    }

    // MARK: - Push

    func pushSheet() {
        guard enabled, let m = model else { return }
        if kv.string(forKey: "sheet.text") == m.text { sheetBase = max(sheetBase, sheetEdited); return }
        // Someone else's newer sheet arrived but was not applied yet: merge first.
        if kv.double(forKey: "sheet.date") > sheetBase { pullSheet(); return }
        let date = max(sheetEdited, 1)
        kv.set(m.text, forKey: "sheet.text")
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
        guard enabled, let h = model?.history else { return }
        let list = Array(h.entries.prefix(CloudSync.cloudHistoryLimit))
        guard let data = try? JSONEncoder().encode(list) else { return }
        if kv.data(forKey: "history") != data { kv.set(data, forKey: "history") }
        kv.set(h.deleted.map(\.uuidString), forKey: "history.deleted")
        kv.set(h.clearedAt == .distantPast ? 0 : h.clearedAt.timeIntervalSince1970, forKey: "history.clearedAt")
    }

    private func pushSettings() {
        guard enabled else { return }
        var s: [String: Any] = [:]
        for k in CloudSync.settingKeys { if let v = d.object(forKey: k) { s[k] = v } }
        kv.set(s, forKey: "settings")
        kv.set(settingsEdited, forKey: "settings.date")
    }

    // MARK: - Pull

    func pull() {
        guard enabled else { return }
        pullSheet()
        pullHistory()
        pullSettings()
    }

    private func pullSheet() {
        guard let m = model else { return }
        guard let rText = kv.string(forKey: "sheet.text") else { pushSheet(); return }
        let rDate = kv.double(forKey: "sheet.date")
        if rText == m.text { sheetBase = max(sheetBase, rDate, sheetEdited); return }
        let localDirty = sheetEdited > sheetBase
        if rDate <= sheetBase {
            // Nothing new in iCloud; our own unsent edits go up.
            if localDirty { pushSheet() }
            return
        }
        let rDevice = kv.string(forKey: "sheet.device") ?? "?"
        if !localDirty {
            m.applyRemoteSheet(rText)
            sheetBase = rDate
            return
        }
        // Both changed since the last sync: the newer sheet wins, the other one's lines go to history.
        if rDate > sheetEdited {
            m.recordLines(m.text, note: tr("fromDevice", CloudSync.device, stamp(sheetEdited)))
            m.applyRemoteSheet(rText)
            sheetBase = rDate
        } else {
            m.recordLines(rText, note: tr("fromDevice", rDevice, stamp(rDate)))
            sheetBase = rDate
            pushSheet()
        }
    }

    private func pullHistory() {
        guard let h = model?.history else { return }
        let remote = kv.data(forKey: "history").flatMap { try? JSONDecoder().decode([History.Entry].self, from: $0) } ?? []
        let rDeleted = Set((kv.array(forKey: "history.deleted") as? [String] ?? []).compactMap(UUID.init))
        let rc = kv.double(forKey: "history.clearedAt")
        h.merge(remote: remote, remoteDeleted: rDeleted, remoteClearedAt: rc > 0 ? Date(timeIntervalSince1970: rc) : .distantPast)
        // Send the union back if iCloud lacks something we have.
        let mine = Array(h.entries.prefix(CloudSync.cloudHistoryLimit))
        if mine.map(\.id) != remote.prefix(CloudSync.cloudHistoryLimit).map(\.id) { pushHistorySoon() }
    }

    private func pullSettings() {
        guard let m = model else { return }
        let rDate = kv.double(forKey: "settings.date")
        if rDate > settingsEdited, let s = kv.dictionary(forKey: "settings") {
            m.applyRemoteSettings(s)
            settingsEdited = rDate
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
