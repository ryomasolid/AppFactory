import AppTrackingTransparency
import GoogleMobileAds
import StoreKit
import SwiftUI
import UserMessagingPlatform

/// ハンモック：タブの中身の下につるす、1枠のバナー広告。
struct Hammock: ViewModifier {
    @EnvironmentObject private var rope: HammockRope
    @State private var lying = false

    func body(content: Content) -> some View {
        VStack(spacing: 0) {
            content
            if let id = rope.adID {
                HammockCloth(adID: id, size: HammockRope.size) { withAnimation(.easeOut) { lying = true } }
                    .frame(height: lying ? HammockRope.size.size.height : 0, alignment: .top)
                    .clipped()
            }
        }
        .background(Ink.paper.ignoresSafeArea())
    }
}

/// 広告の部品は、SwiftUI に大きさを変えられると中身が引きのばされる。
/// 入れ物の中で、決めた大きさのまま上のはしにそろえておく。
private struct HammockCloth: UIViewRepresentable {
    let adID: String
    let size: GADAdSize
    let onAd: () -> Void

    func makeCoordinator() -> Guest { Guest(onAd) }

    func makeUIView(context: Context) -> Net {
        let cloth = GADBannerView(adSize: size)
        cloth.adUnitID = adID
        cloth.delegate = context.coordinator
        cloth.rootViewController = HammockRope.front
        let net = Net(cloth)
        cloth.load(GADRequest())
        return net
    }

    func updateUIView(_ net: Net, context: Context) {}

    final class Net: UIView {
        private let cloth: GADBannerView
        init(_ cloth: GADBannerView) {
            self.cloth = cloth
            super.init(frame: .zero)
            addSubview(cloth)
        }
        required init?(coder: NSCoder) { nil }
        override func layoutSubviews() {
            super.layoutSubviews()
            let s = cloth.adSize.size
            cloth.frame = CGRect(x: (bounds.width - s.width) / 2, y: 0, width: s.width, height: s.height)
        }
    }

    final class Guest: NSObject, GADBannerViewDelegate {
        private let onAd: () -> Void
        init(_ onAd: @escaping () -> Void) { self.onAd = onAd }
        func bannerViewDidReceiveAd(_ bannerView: GADBannerView) { onAd() }
    }
}

/// ハンモックを結ぶひも（広告の準備）。
@MainActor
final class HammockRope: ObservableObject {
    @Published private(set) var adID: String?
    private var tied = false

    static var size: GADAdSize { GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(UIScreen.main.bounds.width) }

    static var front: UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.first?.windows.first(where: \.isKeyWindow)?.rootViewController
    }

    /// 見本とテスト（-noAds）では結ばない。
    func tie() async {
        if tied || Showcase.on || ProcessInfo.processInfo.arguments.contains("-noAds") { return }
        tied = true

        // 1. 広告の同意（必要な地域だけ画面が出る）
        let form = UMPConsentInformation.sharedInstance
        do {
            try await form.requestConsentInfoUpdate(with: UMPRequestParameters())
            try await UMPConsentForm.loadAndPresentIfRequired(from: Self.front)
        } catch { print("同意の確認ができませんでした: \(error.localizedDescription)") }
        guard form.canRequestAds else { return }

        // 2. トラッキングの許可（アプリが前にいるときだけ窓が出る）
        if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
            repeat { try? await Task.sleep(for: .milliseconds(800)) } while UIApplication.shared.applicationState != .active
            _ = await ATTrackingManager.requestTrackingAuthorization()
        }

        // 3. 開始
        let own = await Self.boughtAtStore()
        _ = await GADMobileAds.sharedInstance().start()
        adID = own ? "ca-app-pub-6105029932689433/1542163719" : "ca-app-pub-3940256099942544/2435281174"
    }

    /// App Store で入れた版だけ本番の広告。それ以外と、確かめられないときは Google のテスト用。
    private static func boughtAtStore() async -> Bool {
        #if DEBUG || targetEnvironment(simulator)
        return false
        #else
        do {
            guard case .verified(let paper) = try await AppTransaction.shared else { return false }
            return paper.environment == .production
        } catch { return false }
        #endif
    }
}
