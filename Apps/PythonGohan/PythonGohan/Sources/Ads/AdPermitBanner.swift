import GoogleMobileAds
import SwiftUI
import UIKit

extension View {
    /// タブの中身の下にバナーを置く。広告が届くまでは場所をとらない。
    func adLedge(_ ads: AdPermit) -> some View { modifier(AdPermitDock(ads: ads)) }
}

private struct AdPermitDock: ViewModifier {
    let ads: AdPermit
    @State private var height: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .contentMargins(.bottom, height, for: .scrollContent)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if ads.isOpen {
                    GeometryReader { box in
                        AdPermitBanner(unit: ads.unit, width: box.size.width) { new in
                            withAnimation(.easeInOut(duration: 0.2)) { height = new }
                        }
                    }
                    .frame(height: height)
                    // iOS 26 の浮いたタブバーとのすき間に、中身が透けないようにする。
                    .background { if height > 0 { Theme.card.ignoresSafeArea(edges: .bottom) } }
                }
            }
    }
}

private struct AdPermitBanner: UIViewRepresentable {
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
        banner.rootViewController = banner.rootViewController ?? AdPermit.topController()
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
