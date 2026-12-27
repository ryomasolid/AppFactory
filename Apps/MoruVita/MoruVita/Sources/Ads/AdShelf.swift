import GoogleMobileAds
import SwiftUI
import UIKit

private struct AdUnitKey: EnvironmentKey {
    static let defaultValue: AdUnit? = nil
}

extension EnvironmentValues {
    /// 出してよい広告。まだのときは nil。
    var adUnit: AdUnit? {
        get { self[AdUnitKey.self] }
        set { self[AdUnitKey.self] = newValue }
    }
}

extension View {
    /// 画面の下に広告の棚を足す。届いていないあいだは高さ 0。
    func adShelf() -> some View { modifier(AdShelf()) }
}

private struct AdShelf: ViewModifier {
    @Environment(\.adUnit) private var unit
    @State private var loaded: CGSize = .zero

    func body(content: Content) -> some View {
        content
            .contentMargins(.bottom, loaded.height, for: .scrollContent)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if let unit {
                    AdBanner(unit: unit) { size in withAnimation { loaded = size } }
                        .frame(maxWidth: .infinity)
                        .frame(height: loaded.height, alignment: .top)
                        .clipped()
                        .background {
                            if loaded.height > 0 { Tone.straw.ignoresSafeArea(edges: .bottom) }
                        }
                }
            }
    }
}

private struct AdBanner: UIViewControllerRepresentable {
    let unit: AdUnit
    let onLoad: (CGSize) -> Void

    func makeUIViewController(context: Context) -> Host { Host(unit: unit, onLoad: onLoad) }
    func updateUIViewController(_ host: Host, context: Context) {}

    /// 画面の幅が決まってから、その幅に合う広告を1回読む。
    final class Host: UIViewController, GADBannerViewDelegate {
        private let banner = GADBannerView()
        private let onLoad: (CGSize) -> Void

        init(unit: AdUnit, onLoad: @escaping (CGSize) -> Void) {
            self.onLoad = onLoad
            super.init(nibName: nil, bundle: nil)
            banner.adUnitID = unit.rawValue
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError() }

        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .clear
            banner.rootViewController = self
            banner.delegate = self
            view.addSubview(banner)
        }

        override func viewDidLayoutSubviews() {
            super.viewDidLayoutSubviews()
            let width = view.bounds.width
            guard width > 0, banner.adSize.size.width != width else { return }
            banner.adSize = GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(width)
            banner.frame = CGRect(origin: .zero, size: banner.adSize.size)
            banner.load(GADRequest())
        }

        /// 失敗の知らせは受けない：最初の失敗は高さ 0 のまま、更新の失敗は前の広告が残る。
        func bannerViewDidReceiveAd(_ bannerView: GADBannerView) { onLoad(bannerView.adSize.size) }
    }
}
