import GoogleMobileAds
import SwiftUI
import UIKit

extension View {
    /// 下にバナーを出す（読みこめるまでは場所をとらない）。
    func adFooter(_ ads: AdSwitch) -> some View {
        modifier(AdFooter(ads: ads))
    }
}

private struct AdFooter: ViewModifier {
    let ads: AdSwitch
    @State private var h: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .contentMargins(.bottom, h, for: .scrollContent)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if ads.mode == .on {
                    GeometryReader { g in
                        BannerCell(id: ads.bannerID, width: g.size.width) { new in
                            withAnimation(.easeOut(duration: 0.2)) { h = new }
                        }
                    }
                    .frame(height: h)
                    // iOS 26 のタブバーとのあいだを地の色でうめる。
                    .background { if h > 0 { Look.card.ignoresSafeArea(edges: .bottom) } }
                }
            }
    }
}

private struct BannerCell: UIViewRepresentable {
    let id: String
    let width: CGFloat
    let heightChanged: (CGFloat) -> Void

    func makeCoordinator() -> Hook { Hook(heightChanged) }

    func makeUIView(context: Context) -> GADBannerView {
        let v = GADBannerView()
        v.adUnitID = id
        v.delegate = context.coordinator
        return v
    }

    func updateUIView(_ v: GADBannerView, context: Context) {
        guard width > 0, width != context.coordinator.lastWidth else { return }
        context.coordinator.lastWidth = width
        if v.rootViewController == nil { v.rootViewController = AdSwitch.topVC() }
        v.adSize = GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(width)
        v.load(GADRequest())
    }

    /// 高さ 0 を返すと SDK が読みこみをくり返すため、バナーの大きさを返す。
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: GADBannerView, context: Context) -> CGSize? {
        let w = proposal.width ?? width
        return w > 0 ? GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(w).size : nil
    }

    final class Hook: NSObject, GADBannerViewDelegate {
        var lastWidth: CGFloat = 0
        private var hasShown = false
        private let heightChanged: (CGFloat) -> Void

        init(_ f: @escaping (CGFloat) -> Void) { heightChanged = f }

        func bannerViewDidReceiveAd(_ bannerView: GADBannerView) {
            hasShown = true
            heightChanged(bannerView.adSize.size.height)
        }

        func bannerView(_ bannerView: GADBannerView, didFailToReceiveAdWithError error: any Error) {
            // 一度表示できていれば、更新の失敗では消さない。
            if !hasShown { heightChanged(0) }
        }
    }
}
