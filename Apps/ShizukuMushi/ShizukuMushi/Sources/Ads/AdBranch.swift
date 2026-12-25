import AppTrackingTransparency
import GoogleMobileAds
import Observation
import StoreKit
import SwiftUI
import UIKit
import UserMessagingPlatform

extension View {
    /// タブの中身の下にバナーを置く。広告が届くまでは場所をとらない。
    func adTwig(_ ads: AdBranch) -> some View { modifier(AdBranchDock(ads: ads)) }
}

private struct AdBranchDock: ViewModifier {
    let ads: AdBranch
    @State private var height: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .contentMargins(.bottom, height, for: .scrollContent)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if ads.isOpen {
                    GeometryReader { box in
                        AdBranchBanner(unit: ads.unit, width: box.size.width) { new in
                            withAnimation(.easeInOut(duration: 0.2)) { height = new }
                        }
                    }
                    .frame(height: height)
                    // iOS 26 の浮いたタブバーとのすき間に、中身が透けないようにする。
                    .background { if height > 0 { Leaf.panel.ignoresSafeArea(edges: .bottom) } }
                }
            }
    }
}

private struct AdBranchBanner: UIViewRepresentable {
    let unit: String
    let width: CGFloat
    let resized: (CGFloat) -> Void

    func makeCoordinator() -> Ear { Ear(resized: resized) }

    func makeUIView(context: Context) -> GADBannerView {
        let banner = GADBannerView()
        banner.adUnitID = unit
        banner.delegate = context.coordinator
        return banner
    }

    func updateUIView(_ banner: GADBannerView, context: Context) {
        let ear = context.coordinator
        guard width > 0, ear.askedWidth != width else { return }
        ear.askedWidth = width
        banner.rootViewController = banner.rootViewController ?? AdBranch.topController()
        banner.adSize = GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(width)
        banner.load(GADRequest())
    }

    /// 高さ 0 にすると SDK が読みこみをくり返すので、いつも広告の大きさで返す。
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: GADBannerView, context: Context) -> CGSize? {
        let w = proposal.width ?? width
        return w > 0 ? GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(w).size : nil
    }

    final class Ear: NSObject, GADBannerViewDelegate {
        var askedWidth: CGFloat = 0
        private var shown = false
        private let resized: (CGFloat) -> Void

        init(resized: @escaping (CGFloat) -> Void) { self.resized = resized }

        func bannerViewDidReceiveAd(_ bannerView: GADBannerView) {
            shown = true
            resized(bannerView.adSize.size.height)
        }

        func bannerView(_ bannerView: GADBannerView, didFailToReceiveAdWithError error: any Error) {
            // 一度出たあとの更新の失敗では、出ている広告を残す。
            if !shown { resized(0) }
        }
    }
}

/// 広告を読んでよいかの見張り。起動ごとに 同意フォーム（UMP）→ トラッキングの許可 → SDK の開始 の順で1回だけ進める。
@MainActor
@Observable
final class AdBranch {
    private(set) var isOpen = false
    /// 広告ユニット。`isOpen` になる前に決まる。
    private(set) var unit = AdBranch.testUnit
    private var begun = false

    private static let testUnit = "ca-app-pub-3940256099942544/2435281174"
    /// AdMob「ShizukuMushi Banner」（2026-12-25 作成）。
    private static let liveUnit = "ca-app-pub-6105029932689433/8454370666"

    /// 見本（-demo）と、単体テスト・録画（-noAds）では動かさない。
    private static var muted: Bool {
        Showcase.active || ProcessInfo.processInfo.arguments.contains("-noAds")
    }

    func begin() async {
        guard !begun, !Self.muted else { return }
        begun = true
        guard await agreed() else { return }
        await askTracking()
        unit = await Self.pickUnit()
        _ = await GADMobileAds.sharedInstance().start()
        isOpen = true
    }

    private func agreed() async -> Bool {
        let info = UMPConsentInformation.sharedInstance
        let fresh: Bool = await withCheckedContinuation { reply in
            info.requestConsentInfoUpdate(with: UMPRequestParameters()) { error in reply.resume(returning: error == nil) }
        }
        if fresh { try? await UMPConsentForm.loadAndPresentIfRequired(from: Self.topController()) }
        return info.canRequestAds
    }

    /// 画面が前に出きる前に頼むと、ダイアログが出ないまま終わる。
    private func askTracking() async {
        guard ATTrackingManager.trackingAuthorizationStatus == .notDetermined else { return }
        for _ in 0..<20 where UIApplication.shared.applicationState != .active {
            try? await Task.sleep(for: .milliseconds(500))
        }
        try? await Task.sleep(for: .seconds(1))
        _ = await ATTrackingManager.requestTrackingAuthorization()
    }

    /// 本番の広告は App Store 版だけ。開発中・TestFlight・審査は Google のテスト用を使う
    /// （自分や審査の人が本番の広告を押すと、無効なトラフィックになる）。
    private static func pickUnit() async -> String {
        #if DEBUG || targetEnvironment(simulator)
        return testUnit
        #else
        if case .verified(let app)? = try? await AppTransaction.shared {
            return app.environment == .production ? liveUnit : testUnit
        }
        return Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt" ? testUnit : liveUnit
        #endif
    }

    static func topController() -> UIViewController? {
        let windows = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }
        var top = windows.first?.rootViewController
        while let next = top?.presentedViewController { top = next }
        return top
    }
}
