import Foundation
import ExoCalcCore

/// Calculation history: "expression = result", newest first.
/// Same JSON format as the Mac app (history.json), so both can be merged by iCloud sync later.
final class History: ObservableObject {
    struct Entry: Codable, Identifiable, Hashable {
        var id = UUID()
        var date: Date
        var expr: String
        var result: String
        var line: String { "\(expr) = \(result)" }
    }

    @Published private(set) var entries: [Entry] = []
    private let url: URL

    init(url: URL) {
        self.url = url
        if let data = try? Data(contentsOf: url),
           let e = try? JSONDecoder().decode([Entry].self, from: data) {
            entries = e
        }
    }

    /// Adds a sheet line if it has a result; the same "expression = result" only moves to the top.
    func add(line: String, result: String) {
        let ex = Examples.expression(ofLine: line).trimmingCharacters(in: .whitespaces)
        guard !ex.isEmpty else { return }
        if let first = entries.first, first.expr == ex, first.result == result { return }
        entries.removeAll { $0.expr == ex && $0.result == result }
        entries.insert(Entry(date: Date(), expr: ex, result: result), at: 0)
        if entries.count > 2000 { entries.removeLast(entries.count - 2000) }
        save()
    }

    func remove(ids: Set<UUID>) {
        entries.removeAll { ids.contains($0.id) }
        save()
    }

    func clear() {
        entries = []
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(entries) {
            try? data.write(to: url, options: .atomic)
        }
    }
}
