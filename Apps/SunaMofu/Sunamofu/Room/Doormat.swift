import AppTrackingTransparency
import GoogleMobileAds
import StoreKit
import SwiftUI
import UserMessagingPlatform

/// 玄関マット：下のならび（dock）のさらに下、画面のいちばん下に敷く1枠のバナー広告。
/// どのページでも同じ1枚を出しつづける。
struct Doormat: View {
    @State private var mat = Mat()

    var body: some View {
        // 空のままだと .task が動かないので、広告が届くまでは高さ 0 の透明な板を置いておく。
        Color.clear
            .frame(height: mat.height)
            .overlay { if let banner = mat.banner { Rug(banner: banner) } }
            .clipped()
            .task { await mat.lay() }
    }

    /// 広告の部品をじかに置くと、高さ 0 のあいだに大きさを (0, 0) にされて読みこみに失敗する。入れ物に包んで、上から本来の大きさで置く。
    private struct Rug: UIViewRepresentable {
        let banner: GADBannerView

        func makeUIView(context: Context) -> UIView {
            let floor = UIView()
            banner.translatesAutoresizingMaskIntoConstraints = false
            floor.addSubview(banner)
            NSLayoutConstraint.activate([
                banner.topAnchor.constraint(equalTo: floor.topAnchor),
                banner.centerXAnchor.constraint(equalTo: floor.centerXAnchor),
                banner.widthAnchor.constraint(equalToConstant: banner.adSize.size.width),
                banner.heightAnchor.constraint(equalToConstant: banner.adSize.size.height),
            ])
            return floor
        }

        func updateUIView(_ uiView: UIView, context: Context) {}
    }
}

@MainActor @Observable
private final class Mat: NSObject, GADBannerViewDelegate {
    var banner: GADBannerView?
    var height: CGFloat = 0
    @ObservationIgnored private var laid = false

    func lay() async {
        // 見本（-mihon）とテスト・録画（-noAds）では敷かない。
        guard !laid, !Mihon.on, !Mihon.args.contains("-noAds") else { return }
        laid = true
        guard let window = UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first else { laid = false; return }

        let consent = UMPConsentInformation.sharedInstance
        do {
            try await consent.requestConsentInfoUpdate(with: UMPRequestParameters())
            try await UMPConsentForm.loadAndPresentIfRequired(from: window.rootViewController)
        } catch { /* つながらないときは、前の答えのまま */ }
        guard consent.canRequestAds else { return }

        if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
            for await _ in Self.ticks where UIApplication.shared.applicationState == .active { break }
            _ = await ATTrackingManager.requestTrackingAuthorization()
        }

        let unit = await Self.unit()
        _ = await GADMobileAds.sharedInstance().start()
        let b = GADBannerView(adSize: GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(window.bounds.width))
        b.adUnitID = unit
        b.rootViewController = window.rootViewController
        b.delegate = self
        banner = b
        b.load(GADRequest())
    }

    func bannerViewDidReceiveAd(_ bannerView: GADBannerView) {
        withAnimation(.snappy) { height = bannerView.adSize.size.height }
    }

    func bannerView(_ bannerView: GADBannerView, didFailToReceiveAdWithError error: any Error) {
        print("玄関マットの広告が届きませんでした: \(error.localizedDescription)")
    }

    /// 1秒ごとの合図。画面が前に出るのを待つのに使う。
    private static var ticks: AsyncStream<Void> {
        AsyncStream { try? await Task.sleep(for: .seconds(1)) }
    }

    /// 本番は App Store から入れた版だけ。開発・TestFlight・審査・不明のときは Google のテスト用。
    private static func unit() async -> String {
        #if !DEBUG && !targetEnvironment(simulator)
        if let t = try? await AppTransaction.shared, case .verified(let app) = t, app.environment == .production {
            return "ca-app-pub-6105029932689433/1897386939"
        }
        #endif
        return "ca-app-pub-3940256099942544/2435281174"
    }
}
