import AppTrackingTransparency
import GoogleMobileAds
import StoreKit
import SwiftUI
import UserMessagingPlatform

/// 小石：ケージのすみに置く1枠のバナー広告。タブの中身の下に入る。
private struct PebbleUnitKey: EnvironmentKey { static let defaultValue: String? = nil }

extension EnvironmentValues {
    /// 小石の広告ユニット。TabView の外から配る。
    var pebble: String? {
        get { self[PebbleUnitKey.self] }
        set { self[PebbleUnitKey.self] = newValue }
    }
}

struct Pebble: View {
    @Environment(\.pebble) private var unit
    @State private var tall: CGFloat = 0

    var body: some View {
        if let unit {
            Stone(unit: unit, width: UIScreen.main.bounds.width) { h in withAnimation(.easeInOut(duration: 0.3)) { tall = h } }
                .frame(height: tall, alignment: .top).clipped()
        }
    }
}

private final class StoneView: UIView, GADBannerViewDelegate {
    private var ad: GADBannerView?
    var landed: (CGFloat) -> Void = { _ in }

    func drop(unit: String, width: CGFloat) {
        guard ad == nil else { return }
        let a = GADBannerView(adSize: GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(width))
        a.adUnitID = unit; a.delegate = self
        addSubview(a); ad = a
    }

    /// 窓に乗ってから読みこむ（それまで rootViewController がわからない）。
    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard let window, let ad, ad.rootViewController == nil else { return }
        ad.rootViewController = window.rootViewController
        ad.load(GADRequest())
    }

    func bannerViewDidReceiveAd(_ bannerView: GADBannerView) { landed(bannerView.adSize.size.height) }
}

private struct Stone: UIViewRepresentable {
    var unit: String, width: CGFloat, landed: (CGFloat) -> Void
    func makeUIView(context: Context) -> StoneView { let v = StoneView(); v.landed = landed; v.drop(unit: unit, width: width); return v }
    func updateUIView(_ v: StoneView, context: Context) {}
}

/// 小石をひろってくる手順：同意 → 追跡の許可 → SDK の開始。
actor PebbleHunt {
    static let shared = PebbleHunt()
    private var found: String?
    private var went = false

    /// 2回目からは、前に決めたユニットを返す。
    func go() async -> String? {
        if went { return found }
        went = true
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-showcase") || args.contains("-noAds") { return nil }
        guard await Self.mayAsk() else { return nil }
        let real = await Self.isPublished()
        _ = await GADMobileAds.sharedInstance().start()
        found = real ? "ca-app-pub-6105029932689433/2444181844" : "ca-app-pub-3940256099942544/2435281174"
        return found
    }

    @MainActor private static func mayAsk() async -> Bool {
        let info = UMPConsentInformation.sharedInstance
        let root = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first?.rootViewController
        do {
            try await info.requestConsentInfoUpdate(with: UMPRequestParameters())
            try await UMPConsentForm.loadAndPresentIfRequired(from: root)
        } catch {}
        guard info.canRequestAds else { return false }
        if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
            // アプリが前に出て、ひと呼吸おいてから
            var wait = 2
            while wait > 0 { try? await Task.sleep(for: .milliseconds(600)); if UIApplication.shared.applicationState == .active { wait -= 1 } }
            _ = await ATTrackingManager.requestTrackingAuthorization()
        }
        return true
    }

    /// 本番の広告は App Store で配られた版だけ。ほかは Google のテスト広告。
    private static func isPublished() async -> Bool {
        #if DEBUG || targetEnvironment(simulator)
        return false
        #else
        guard let r = try? await AppTransaction.shared else { return false }
        if case .verified(let t) = r { return t.environment == .production }
        return false
        #endif
    }
}
