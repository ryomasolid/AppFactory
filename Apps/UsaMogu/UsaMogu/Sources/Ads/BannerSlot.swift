import GoogleMobileAds
import SwiftUI
import UIKit

extension View {
    /// 画面の下にバナーを置く。読みこめるまでは高さ 0。
    func withBanner(_ consent: AdConsent) -> some View {
        modifier(BannerSlot(consent: consent))
    }
}

private struct BannerSlot: ViewModifier {
    let consent: AdConsent
    @State private var height: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .contentMargins(.bottom, height, for: .scrollContent)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if consent.state == .live {
                    GeometryReader { proxy in
                        BannerHost(unit: consent.bannerUnit, width: proxy.size.width) { h in
                            withAnimation(.easeInOut(duration: 0.2)) { height = h }
                        }
                    }
                    .frame(height: height)
                    // iOS 26 のタブバーとのすき間を、画面の地の色でうめる。
                    .background { if height > 0 { Tone.card.ignoresSafeArea(edges: .bottom) } }
                }
            }
    }
}

private struct BannerHost: UIViewRepresentable {
    let unit: String
    let width: CGFloat
    let reportHeight: (CGFloat) -> Void

    func makeCoordinator() -> Listener { Listener(reportHeight: reportHeight) }

    func makeUIView(context: Context) -> GADBannerView {
        let view = GADBannerView()
        view.adUnitID = unit
        view.delegate = context.coordinator
        return view
    }

    func updateUIView(_ view: GADBannerView, context: Context) {
        guard width > 0, width != context.coordinator.requestedWidth else { return }
        context.coordinator.requestedWidth = width
        if view.rootViewController == nil { view.rootViewController = AdConsent.presenter() }
        view.adSize = GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(width)
        view.load(GADRequest())
    }

    /// 高さ 0 を返すと SDK が読みなおしをくり返すので、バナーの大きさをそのまま返す。
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: GADBannerView, context: Context) -> CGSize? {
        let w = proposal.width ?? width
        return w > 0 ? GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(w).size : nil
    }

    final class Listener: NSObject, GADBannerViewDelegate {
        var requestedWidth: CGFloat = 0
        private var everShown = false
        private let reportHeight: (CGFloat) -> Void

        init(reportHeight: @escaping (CGFloat) -> Void) { self.reportHeight = reportHeight }

        func bannerViewDidReceiveAd(_ bannerView: GADBannerView) {
            everShown = true
            reportHeight(bannerView.adSize.size.height)
        }

        func bannerView(_ bannerView: GADBannerView, didFailToReceiveAdWithError error: any Error) {
            // 一度出ていれば、更新の失敗では消さない。
            if !everShown { reportHeight(0) }
        }
    }
}
