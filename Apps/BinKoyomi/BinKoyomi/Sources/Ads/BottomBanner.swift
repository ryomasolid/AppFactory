import GoogleMobileAds
import SwiftUI
import UIKit

extension View {
    /// 画面の下にバナーを足す。届くまでは高さ 0。
    func bottomBanner(_ readiness: AdReadiness) -> some View {
        modifier(BottomBanner(readiness: readiness))
    }
}

private struct BottomBanner: ViewModifier {
    let readiness: AdReadiness
    @State private var bannerHeight: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .contentMargins(.bottom, bannerHeight, for: .scrollContent)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if readiness.status == .ready {
                    GeometryReader { geo in
                        BannerBridge(unit: readiness.unit, width: geo.size.width) { h in
                            withAnimation(.easeOut(duration: 0.2)) { bannerHeight = h }
                        }
                    }
                    .frame(height: bannerHeight)
                    // iOS 26 の浮いたタブバーとのすき間をうめる。
                    .background { if bannerHeight > 0 { Palette.sheet.ignoresSafeArea(edges: .bottom) } }
                }
            }
    }
}

private struct BannerBridge: UIViewRepresentable {
    let unit: String
    let width: CGFloat
    let onHeight: (CGFloat) -> Void

    func makeCoordinator() -> Relay { Relay(onHeight: onHeight) }

    func makeUIView(context: Context) -> GADBannerView {
        let b = GADBannerView()
        b.adUnitID = unit
        b.delegate = context.coordinator
        return b
    }

    func updateUIView(_ b: GADBannerView, context: Context) {
        guard width > 0, context.coordinator.width != width else { return }
        context.coordinator.width = width
        if b.rootViewController == nil { b.rootViewController = AdReadiness.frontController() }
        b.adSize = GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(width)
        b.load(GADRequest())
    }

    /// 0 を返すと SDK が読みなおしをくり返すので、バナーそのものの大きさを返す。
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: GADBannerView, context: Context) -> CGSize? {
        let w = proposal.width ?? width
        guard w > 0 else { return nil }
        return GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(w).size
    }

    final class Relay: NSObject, GADBannerViewDelegate {
        var width: CGFloat = 0
        private var gotOne = false
        private let onHeight: (CGFloat) -> Void

        init(onHeight: @escaping (CGFloat) -> Void) { self.onHeight = onHeight }

        func bannerViewDidReceiveAd(_ bannerView: GADBannerView) {
            gotOne = true
            onHeight(bannerView.adSize.size.height)
        }

        func bannerView(_ bannerView: GADBannerView, didFailToReceiveAdWithError error: any Error) {
            // 一度出たら、更新に失敗しても前の広告のまま。
            if !gotOne { onHeight(0) }
        }
    }
}
