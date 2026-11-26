import GoogleMobileAds
import SwiftUI
import UIKit

/// AdMob アダプティブ・アンカー・バナー（画面幅に最適化）。
/// 開発中（DEBUG）・TestFlight・審査は Google のテストユニット、App Store 版は本番ユニットを使う。
struct BannerAdView: View {
    private static var unitID: String {
        #if DEBUG
        return "ca-app-pub-3940256099942544/2934735716"
        #else
        // TestFlight と審査（サンドボックス）もテストユニット。本番の広告を自分や審査員が押すと無効なトラフィックになる。
        return Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
            ? "ca-app-pub-3940256099942544/2934735716"
            : "ca-app-pub-6105029932689433/4385640516"
        #endif
    }

    private var adSize: GADAdSize {
        GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(UIScreen.main.bounds.width)
    }

    var body: some View {
        Representable(adSize: adSize, unitID: Self.unitID)
            .frame(height: adSize.size.height)
    }

    private struct Representable: UIViewRepresentable {
        let adSize: GADAdSize
        let unitID: String

        func makeUIView(context: Context) -> GADBannerView {
            let banner = GADBannerView(adSize: adSize)
            banner.adUnitID = unitID
            banner.rootViewController = Self.rootViewController()
            banner.load(GADRequest())
            return banner
        }

        func updateUIView(_ uiView: GADBannerView, context: Context) {}

        private static func rootViewController() -> UIViewController? {
            let scene = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .first { $0.activationState == .foregroundActive }
                ?? UIApplication.shared.connectedScenes.first as? UIWindowScene
            return scene?.keyWindow?.rootViewController
        }
    }
}
