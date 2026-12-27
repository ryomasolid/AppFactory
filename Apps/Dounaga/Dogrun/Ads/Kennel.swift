import AppTrackingTransparency
import GoogleMobileAds
import StoreKit
import SwiftUI
import UserMessagingPlatform

/// 画面の一番下に置く、ただ1枠のバナー。タブの下に固定するので、記録の操作とは重ならない。
struct Kennel: View {
    @State private var unit: String?
    @State private var shown = false
    private let off = Studio.on || Studio.args.contains("-noAds")

    var body: some View {
        GeometryReader { g in
            if let unit, g.size.width > 0 { Board(unit: unit, size: GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(g.size.width), shown: $shown) }
        }
        .frame(height: shown ? GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(UIScreen.main.bounds.width).size.height : 0)
        .clipped()
        .task { if !off, unit == nil { unit = await Self.start() } }
    }

    /// 同意 → 追跡の許可 → 開始。使うユニットを返す。
    @MainActor private static func start() async -> String? {
        let info = UMPConsentInformation.sharedInstance
        let top = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }.first
        if (try? await info.requestConsentInfoUpdate(with: UMPRequestParameters())) != nil { try? await UMPConsentForm.loadAndPresentIfRequired(from: top) }
        guard info.canRequestAds else { return nil }
        for _ in 0..<40 where UIApplication.shared.applicationState != .active { try? await Task.sleep(for: .milliseconds(300)) }
        try? await Task.sleep(for: .milliseconds(900))
        if ATTrackingManager.trackingAuthorizationStatus == .notDetermined { _ = await ATTrackingManager.requestTrackingAuthorization() }
        let live = await fromStore()
        _ = await GADMobileAds.sharedInstance().start()
        return live ? "ca-app-pub-6105029932689433/6957770799" : "ca-app-pub-3940256099942544/2435281174"
    }

    /// App Store から入れた版だけ本番。開発・TestFlight・審査・確かめられないときは Google のテスト広告。
    private static func fromStore() async -> Bool {
        #if DEBUG || targetEnvironment(simulator)
        return false
        #else
        if case .verified(let t)? = try? await AppTransaction.shared { return t.environment == .production }
        return false
        #endif
    }
}

private struct Board: UIViewControllerRepresentable {
    var unit: String
    var size: GADAdSize
    @Binding var shown: Bool

    func makeUIViewController(context: Context) -> Host { Host(unit: unit, size: size) { withAnimation { shown = true } } }
    func updateUIViewController(_ vc: Host, context: Context) {}

    final class Host: UIViewController, GADBannerViewDelegate {
        private let banner: GADBannerView
        private let ready: () -> Void
        init(unit: String, size: GADAdSize, ready: @escaping () -> Void) {
            banner = GADBannerView(adSize: size); self.ready = ready
            super.init(nibName: nil, bundle: nil)
            banner.adUnitID = unit
        }
        required init?(coder: NSCoder) { nil }
        override func viewDidLoad() {
            super.viewDidLoad()
            banner.rootViewController = self; banner.delegate = self
            view.addSubview(banner)
            banner.load(GADRequest())
        }
        func bannerViewDidReceiveAd(_ bannerView: GADBannerView) { ready() }
    }
}
