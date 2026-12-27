import AppTrackingTransparency
import Combine
import GoogleMobileAds
import StoreKit
import SwiftUI
import UserMessagingPlatform

/// 地上の看板（バナー広告）。画面の一番下に1枚だけ。バナーの本体は1つを使い回す。
@MainActor final class Signboard: NSObject, ObservableObject, GADBannerViewDelegate {
    @Published private(set) var unit: String?
    @Published private(set) var height: CGFloat = 0
    private(set) var banner: GADBannerView?
    private var busy = false

    func raise() async {
        guard !busy, Show.kind == nil, !CommandLine.arguments.contains("-plain") else { return }
        busy = true
        let form = UMPConsentInformation.sharedInstance
        _ = try? await form.requestConsentInfoUpdate(with: UMPRequestParameters())
        if let vc = Self.window?.rootViewController { _ = try? await UMPConsentForm.loadAndPresentIfRequired(from: vc) }
        guard form.canRequestAds else { busy = false; return }
        if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
            while UIApplication.shared.applicationState != .active || Self.window?.rootViewController?.presentedViewController != nil { try? await Task.sleep(for: .seconds(1)) }
            try? await Task.sleep(for: .seconds(1))
            _ = await ATTrackingManager.requestTrackingAuthorization()
        }
        let id = await Self.bought() ? "ca-app-pub-6105029932689433/1166388069" : "ca-app-pub-3940256099942544/2435281174"
        _ = await GADMobileAds.sharedInstance().start()
        let b = GADBannerView(adSize: GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(Self.window?.bounds.width ?? 390))
        b.adUnitID = id; b.rootViewController = Self.window?.rootViewController; b.delegate = self
        banner = b; unit = id
        b.load(GADRequest())
    }

    nonisolated func bannerViewDidReceiveAd(_ bannerView: GADBannerView) { Task { @MainActor in height = bannerView.adSize.size.height } }

    private static var window: UIWindow? { UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first }

    /// ストアで入れた本物の版か。開発中・TestFlight・審査中・わからないときは false（練習用の広告）。
    private static func bought() async -> Bool {
        #if DEBUG || targetEnvironment(simulator)
        return false
        #else
        guard let r = try? await AppTransaction.shared, case .verified(let t) = r else { return false }
        return t.environment == .production
        #endif
    }
}

struct SignView: View {
    @ObservedObject var post: Signboard
    var body: some View { if let b = post.banner { Holder(b: b).frame(height: post.height).background(Soil.deep) } }
    private struct Holder: UIViewRepresentable {
        var b: GADBannerView
        func makeUIView(context: Context) -> UIView {
            let v = UIView(); v.clipsToBounds = true; b.translatesAutoresizingMaskIntoConstraints = false; v.addSubview(b)
            NSLayoutConstraint.activate([b.topAnchor.constraint(equalTo: v.topAnchor), b.centerXAnchor.constraint(equalTo: v.centerXAnchor)])
            return v
        }
        func updateUIView(_ v: UIView, context: Context) {}
    }
}
