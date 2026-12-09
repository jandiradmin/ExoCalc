import StoreKit
import SwiftUI
import ExoCalcCore

/// Donations on iPhone/iPad go through In-App Purchase (App Review rule 3.1.1: no outside payment link).
/// The section stays hidden until the products exist in App Store Connect (consumables with these ids).
@MainActor
final class TipStore: ObservableObject {
    static let ids = ["com.jandiradmin.exocalc.tip.small", "com.jandiradmin.exocalc.tip.medium", "com.jandiradmin.exocalc.tip.large"]
    @Published private(set) var products: [Product] = []
    @Published private(set) var thanks = false
    @Published private(set) var busy = false

    func load() async {
        guard products.isEmpty, let p = try? await Product.products(for: Self.ids) else { return }
        products = p.sorted { $0.price < $1.price }
    }

    func buy(_ p: Product) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        guard case .success(.verified(let t))? = try? await p.purchase() else { return }
        await t.finish()
        thanks = true
    }

    /// Purchases approved later (Ask to Buy) or interrupted: nothing to unlock, just close them.
    nonisolated static func finishPending() async {
        for await r in StoreKit.Transaction.updates {
            if case .verified(let t) = r { await t.finish() }
        }
    }
}

struct TipSection: View {
    @StateObject private var store = TipStore()

    var body: some View {
        Section {
            if store.thanks {
                Text(tr("donateThanks"))
            } else {
                ForEach(store.products) { p in
                    Button { Task { await store.buy(p) } } label: {
                        HStack { Text(tr("donate")); Spacer(); Text(p.displayPrice).foregroundColor(.secondary) }
                    }
                    .disabled(store.busy)
                }
            }
        } footer: {
            if !store.products.isEmpty { Text(tr("donateNote")) }
        }
        .task { await store.load() }
    }
}
