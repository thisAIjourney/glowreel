import StoreKit
import WebKit

/// The one-time unlock, sold through Apple's in-app purchase.
@MainActor
final class Shop: NSObject, WKScriptMessageHandlerWithReply {
    static let productID = "com.thisaijourney.glowreel.unlock"
    var onChange: ((Bool) -> Void)?
    private var updates: Task<Void, Never>?

    override init() {
        super.init()
        // Covers purchases approved later (Ask to Buy), made on another device, or refunded.
        updates = Task { [weak self] in
            for await r in Transaction.updates {
                if case .verified(let t) = r { await t.finish() }
                guard let self else { return }
                self.onChange?(await self.owned())
            }
        }
    }

    deinit { updates?.cancel() }

    private func owned() async -> Bool {
        for await r in Transaction.currentEntitlements {
            if case .verified(let t) = r, t.productID == Self.productID, t.revocationDate == nil { return true }
        }
        return false
    }

    func userContentController(_ c: WKUserContentController, didReceive message: WKScriptMessage) async -> (Any?, String?) {
        guard let op = message.body as? String else { return (nil, "bad request") }
        do {
            switch op {
            case "status":
                let has = await owned()
                let price = has ? "" : (try? await Product.products(for: [Self.productID]).first?.displayPrice) ?? ""
                return (["owned": has, "price": price] as [String: Any], nil)
            case "buy":
                guard let p = try await Product.products(for: [Self.productID]).first else { return ("unavailable", nil) }
                switch try await p.purchase() {
                case .success(.verified(let t)): await t.finish(); return ("owned", nil)
                case .pending: return ("pending", nil)
                case .userCancelled: return ("cancelled", nil)
                default: return ("failed", nil)
                }
            case "restore":
                if await owned() { return ("owned", nil) }
                try await AppStore.sync()
                return (await owned() ? "owned" : "none", nil)
            default: return (nil, "unknown request")
            }
        } catch StoreKitError.userCancelled { return ("cancelled", nil) } catch { return ("failed", nil) }
    }
}
