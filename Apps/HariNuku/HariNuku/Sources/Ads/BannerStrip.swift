import GoogleMobileAds
import SwiftUI
import UIKit

extension View {
    /// タブの下にバナーを置く。広告が届くまでは高さ 0。
    func bannerStrip(_ gate: BannerGate) -> some View {
        modifier(BannerStrip(gate: gate))
    }
}

private struct BannerStrip: ViewModifier {
    let gate: BannerGate
    @State private var height: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .contentMargins(.bottom, height, for: .scrollContent)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if gate.phase == .ready {
                    GeometryReader { geo in
                        AdBox(unit: gate.unitID, width: geo.size.width) { h in
                            withAnimation(.easeInOut(duration: 0.25)) { height = h }
                        }
                    }
                    .frame(height: height)
                    // iOS 26 の浮いたタブバーとのすき間を埋める。
                    .background { if height > 0 { Palette.panel.ignoresSafeArea(edges: .bottom) } }
                }
            }
    }
}

private struct AdBox: UIViewRepresentable {
    let unit: String
    let width: CGFloat
    let onHeight: (CGFloat) -> Void

    func makeCoordinator() -> Listener { Listener(onHeight: onHeight) }

    func makeUIView(context: Context) -> GADBannerView {
        let banner = GADBannerView()
        banner.adUnitID = unit
        banner.delegate = context.coordinator
        return banner
    }

    func updateUIView(_ banner: GADBannerView, context: Context) {
        let c = context.coordinator
        guard width > 0, width != c.loadedWidth else { return }
        c.loadedWidth = width
        if banner.rootViewController == nil { banner.rootViewController = BannerGate.presenter() }
        banner.adSize = GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(width)
        banner.load(GADRequest())
    }

    // 0 を返すと SDK が読みこみ直しを続けるので、広告の大きさを返しておく。
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: GADBannerView, context: Context) -> CGSize? {
        let w = proposal.width ?? width
        guard w > 0 else { return nil }
        return GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(w).size
    }

    final class Listener: NSObject, GADBannerViewDelegate {
        var loadedWidth: CGFloat = 0
        private var gotOne = false
        private let onHeight: (CGFloat) -> Void

        init(onHeight: @escaping (CGFloat) -> Void) { self.onHeight = onHeight }

        func bannerViewDidReceiveAd(_ bannerView: GADBannerView) {
            gotOne = true
            onHeight(bannerView.adSize.size.height)
        }

        func bannerView(_ bannerView: GADBannerView, didFailToReceiveAdWithError error: any Error) {
            // 一度出たあとの更新失敗では消さない。
            guard !gotOne else { return }
            onHeight(0)
        }
    }
}
