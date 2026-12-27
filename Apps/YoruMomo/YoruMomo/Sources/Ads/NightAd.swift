import AppTrackingTransparency
import GoogleMobileAds
import StoreKit
import SwiftUI
import UIKit
import UserMessagingPlatform

/// 広告の段取り。`unit` が入ったら、各タブの下にバナーを出してよい。
@MainActor
@Observable
final class NightAd {
    private(set) var unit: String?
    private var started = false

    /// 見本（-demo）と、テスト・録画（-noAds）では何もしない。
    static var silent: Bool { Mock.on || ProcessInfo.processInfo.arguments.contains("-noAds") }

    /// 同意（UMP）→ トラッキングの許可 → SDK の開始。起動ごとに1回。
    func prepare() async {
        guard !started, !Self.silent else { return }
        started = true

        let consent = UMPConsentInformation.sharedInstance
        do {
            try await consent.requestConsentInfoUpdate(with: UMPRequestParameters())
            try await UMPConsentForm.loadAndPresentIfRequired(from: Self.front)
        } catch {
            // 圏外など。前に同意がすんでいれば、このまま進める。
        }
        guard consent.canRequestAds else { return }

        if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
            // 画面が前に出てから頼まないと、ダイアログが出ないまま終わる。
            while UIApplication.shared.applicationState != .active {
                try? await Task.sleep(for: .seconds(0.5))
            }
            try? await Task.sleep(for: .seconds(1))
            _ = await ATTrackingManager.requestTrackingAuthorization()
        }

        let chosen = await Slot.current()
        _ = await GADMobileAds.sharedInstance().start()
        unit = chosen
    }

    static var front: UIViewController? {
        var vc = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }.first
        while let over = vc?.presentedViewController { vc = over }
        return vc
    }

    /// 本番のユニットは App Store から入れた版だけ。開発・TestFlight・審査では Google のテスト用
    /// （本人や審査の人が本番の広告を押すと、無効なトラフィックになる）。
    private enum Slot {
        static let practice = "ca-app-pub-3940256099942544/2435281174"
        static let store = "ca-app-pub-6105029932689433/7017480545"

        static func current() async -> String {
            #if DEBUG || targetEnvironment(simulator)
            return practice
            #else
            guard let result = try? await AppTransaction.shared, case .verified(let app) = result else {
                return practice
            }
            return app.environment == .production ? store : practice
            #endif
        }
    }
}

/// タブの中身と、その下のバナー。広告が届くまで場所はとらない。
struct WithNightAd<Page: View>: View {
    let ad: NightAd
    @ViewBuilder var page: () -> Page
    @State private var tall: CGFloat = 0

    var body: some View {
        page()
            .contentMargins(.bottom, tall, for: .scrollContent)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if let unit = ad.unit {
                    GeometryReader { g in
                        Strip(unit: unit, width: g.size.width, tall: $tall)
                    }
                    .frame(height: tall)
                    // 浮いたタブバーとのすき間に、中身を透かさない。
                    .background { if tall > 0 { Ink.dusk.ignoresSafeArea(edges: .bottom) } }
                }
            }
    }
}

private struct Strip: UIViewRepresentable {
    let unit: String
    let width: CGFloat
    @Binding var tall: CGFloat

    func makeCoordinator() -> Listener { Listener($tall) }

    func makeUIView(context: Context) -> GADBannerView {
        let v = GADBannerView()
        v.adUnitID = unit
        v.delegate = context.coordinator
        return v
    }

    func updateUIView(_ v: GADBannerView, context: Context) {
        guard width > 0, v.adSize.size.width != width else { return }
        v.rootViewController = NightAd.front
        v.adSize = GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(width)
        v.load(GADRequest())
    }

    /// 高さ 0 のままだと SDK が読みこみをくり返すので、広告の大きさを返す。
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: GADBannerView, context: Context) -> CGSize? {
        width > 0 ? GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(width).size : nil
    }

    final class Listener: NSObject, GADBannerViewDelegate {
        private let tall: Binding<CGFloat>
        init(_ tall: Binding<CGFloat>) { self.tall = tall }

        /// 届いたら広げる。あとの更新に失敗しても、出ている広告は残す。
        func bannerViewDidReceiveAd(_ v: GADBannerView) {
            withAnimation(.easeOut(duration: 0.25)) { tall.wrappedValue = v.adSize.size.height }
        }
    }
}
