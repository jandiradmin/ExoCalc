import Foundation
import Combine

enum Storage {
    static let dir: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let d = base.appendingPathComponent("ExoCalc", isDirectory: true)
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }()

    static var sheetURL: URL { dir.appendingPathComponent("sheet.json") }
    static var historyURL: URL { dir.appendingPathComponent("history.json") }
    static var ratesURL: URL { dir.appendingPathComponent("rates.json") }
    static var pinsURL: URL { dir.appendingPathComponent("pins.json") }

    struct Sheet: Codable {
        var text: String
        var selection: Int
        var scrollY: Double
    }

    static func loadSheet() -> Sheet? {
        guard let data = try? Data(contentsOf: sheetURL) else { return nil }
        return try? JSONDecoder().decode(Sheet.self, from: data)
    }

    static func saveSheet(_ s: Sheet) {
        if let data = try? JSONEncoder().encode(s) {
            try? data.write(to: sheetURL, options: .atomic)
        }
    }
}

/// Calculation history, newest first. Same JSON as the iPhone/iPad app (history.json and iCloud).
final class History: ObservableObject {
    struct Entry: Codable, Identifiable, Hashable {
        var id = UUID()
        var date: Date
        var expr: String
        var result: String
        /// Where the entry came from when it is not a plain local calculation, e.g. "from iPhone, 05.12 14:30".
        var note: String?
        var line: String { "\(expr) = \(result)" }
    }

    @Published private(set) var entries: [Entry] = []
    /// Deleted entries and the time of the last "Clear All": sync must not bring them back.
    private(set) var deleted: Set<UUID> = []
    private(set) var clearedAt: Date = .distantPast
    /// Called after every local change (for iCloud).
    var onChange: (() -> Void)?

    static let limit = 2000
    private let d = UserDefaults.standard

    init() {
        if let data = try? Data(contentsOf: Storage.historyURL),
           let e = try? JSONDecoder().decode([Entry].self, from: data) {
            entries = e
        }
        deleted = Set((d.stringArray(forKey: "historyDeleted") ?? []).compactMap(UUID.init))
        let c = d.double(forKey: "historyClearedAt")
        if c > 0 { clearedAt = Date(timeIntervalSince1970: c) }
    }

    func add(expr: String, result: String, note: String? = nil, date: Date = Date()) {
        let ex = expr.trimmingCharacters(in: .whitespaces)
        guard !ex.isEmpty else { return }
        if note == nil, let first = entries.first, first.expr == ex, first.result == result { return }
        entries.removeAll { $0.expr == ex && $0.result == result }
        entries.append(Entry(date: date, expr: ex, result: result, note: note))
        entries.sort { $0.date > $1.date }
        if entries.count > History.limit { entries.removeLast(entries.count - History.limit) }
        changed()
    }

    func remove(ids: Set<UUID>) {
        entries.removeAll { ids.contains($0.id) }
        deleted.formUnion(ids)
        changed()
    }

    func clear() {
        entries = []
        deleted = []
        clearedAt = Date()
        changed()
    }

    /// Joins entries from another device: union by id, deleted and cleared ones stay away,
    /// the same "expression = result" is kept once (the newest).
    func merge(remote: [Entry], remoteDeleted: Set<UUID>, remoteClearedAt: Date) {
        let cleared = max(clearedAt, remoteClearedAt)
        let gone = deleted.union(remoteDeleted)
        var byId: [UUID: Entry] = [:]
        for e in entries + remote where e.date > cleared && !gone.contains(e.id) {
            if let old = byId[e.id], old.date >= e.date { continue }
            byId[e.id] = e
        }
        var seen = Set<String>()
        var out: [Entry] = []
        for e in byId.values.sorted(by: { $0.date > $1.date }) where seen.insert(e.line).inserted {
            out.append(e)
        }
        if out.count > History.limit { out.removeLast(out.count - History.limit) }
        let same = out == entries && cleared == clearedAt && gone == deleted
        entries = out
        clearedAt = cleared
        deleted = gone
        if !same { persist() }
    }

    private func changed() {
        persist()
        onChange?()
    }

    private func persist() {
        if deleted.count > 1000 { deleted = Set(deleted.shuffled().prefix(1000)) }
        d.set(deleted.map(\.uuidString), forKey: "historyDeleted")
        d.set(clearedAt == .distantPast ? 0 : clearedAt.timeIntervalSince1970, forKey: "historyClearedAt")
        if let data = try? JSONEncoder().encode(entries) {
            try? data.write(to: Storage.historyURL, options: .atomic)
        }
    }
}
