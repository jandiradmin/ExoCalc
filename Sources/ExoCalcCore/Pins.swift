import Foundation

/// What a line took from the outside world the first time it was calculated:
/// exchange rates, the current time and random numbers. While the line's text stays
/// the same these are reused, so old results don't drift; editing the line starts fresh.
public final class LinePin: Codable {
    /// Time of the first calculation (seconds since 1970), if the line used now/today.
    var t: Double?
    /// Exchange rates used (units per 1 USD).
    var r: [String: Double]?
    /// Random numbers in [0, 1), in the order the line asked for them.
    var n: [Double]?

    var isEmpty: Bool { t == nil && (r?.isEmpty ?? true) && (n?.isEmpty ?? true) }

    init() {}
}

/// Pins for the lines of one sheet, keyed by line text (and its occurrence number,
/// so two identical lines keep their own random numbers).
public final class PinStore {
    private var pins: [String: LinePin] = [:]
    /// Set when pins were added, changed or dropped since the last save.
    public private(set) var changed = false
    private let url: URL?

    public init(url: URL? = nil) {
        self.url = url
        if let url = url, let data = try? Data(contentsOf: url),
           let p = try? JSONDecoder().decode([String: LinePin].self, from: data) {
            pins = p
        }
    }

    public var count: Int { pins.count }

    /// Writes the pins to disk if they changed.
    public func save() {
        guard changed, let url = url else { return }
        if let data = try? JSONEncoder().encode(pins) {
            try? data.write(to: url, options: .atomic)
        }
        changed = false
    }

    /// Forgets all pinned rates (e.g. the rate source was switched); random numbers and times stay.
    public func clearRates() {
        for p in pins.values where p.r != nil {
            p.r = nil
            changed = true
        }
        pins = pins.filter { !$0.value.isEmpty }
    }

    public func clear() {
        if !pins.isEmpty { changed = true }
        pins = [:]
    }

    static func key(_ line: String, _ nth: Int) -> String {
        "\(nth)\u{1}" + line.trimmingCharacters(in: .whitespaces)
    }

    func pin(for key: String) -> LinePin {
        pins[key] ?? LinePin()
    }

    /// Replaces the pins with those of the lines just calculated.
    func replace(with fresh: [String: LinePin], dirty: Bool) {
        if dirty || fresh.count != pins.count || fresh.keys.contains(where: { pins[$0] == nil }) {
            changed = true
        }
        pins = fresh
    }
}
