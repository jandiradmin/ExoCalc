import Foundation
import ExoCalcCore

/// Calculation history: "expression = result", newest first.
/// Same JSON format as the Mac app (history.json); `note` is an extra optional field the Mac ignores.
final class History: ObservableObject {
    struct Entry: Codable, Identifiable, Hashable {
        var id = UUID()
        var date: Date
        var expr: String
        var result: String
        /// Where the entry came from when it is not a plain local calculation, e.g. "from iPad, 05.12 14:30".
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
    private let url: URL
    private let d = UserDefaults.standard

    init(url: URL) {
        self.url = url
        if let data = try? Data(contentsOf: url),
           let e = try? JSONDecoder().decode([Entry].self, from: data) {
            entries = e
        }
        deleted = Set((d.stringArray(forKey: "historyDeleted") ?? []).compactMap(UUID.init))
        let c = d.double(forKey: "historyClearedAt")
        if c > 0 { clearedAt = Date(timeIntervalSince1970: c) }
    }

    /// Adds a sheet line if it has a result; the same "expression = result" only moves to the top.
    func add(line: String, result: String, note: String? = nil, date: Date = Date()) {
        let ex = Examples.expression(ofLine: line).trimmingCharacters(in: .whitespaces)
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
    /// the same "expression = result" is kept once (the newest). Returns true if anything changed here.
    @discardableResult
    func merge(remote: [Entry], remoteDeleted: Set<UUID>, remoteClearedAt: Date) -> Bool {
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
        return !same
    }

    private func changed() {
        persist()
        onChange?()
    }

    private func persist() {
        // Tombstones: only the newest ones matter; keep the list small.
        if deleted.count > 1000 { deleted = Set(deleted.shuffled().prefix(1000)) }
        d.set(deleted.map(\.uuidString), forKey: "historyDeleted")
        d.set(clearedAt == .distantPast ? 0 : clearedAt.timeIntervalSince1970, forKey: "historyClearedAt")
        if let data = try? JSONEncoder().encode(entries) {
            try? data.write(to: url, options: .atomic)
        }
    }
}
