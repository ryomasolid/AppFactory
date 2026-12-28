import AppTrackingTransparency
import GoogleMobileAds
import StoreKit
import SwiftUI
import UserMessagingPlatform

/// カップの下のコースター。タブの中身の下に敷く、ただ1枠のバナー広告。
/// 飲んだ量や体のようすは、広告のリクエストに入れない。
struct OnCoaster<Cup: View>: View {
    var unit: String?
    @ViewBuilder var cup: Cup

    var body: some View {
        VStack(spacing: 0) {
            cup.frame(maxHeight: .infinity)
            if let unit { Coaster(unit: unit) }
        }
        .background(Bean.cream.ignoresSafeArea())
    }
}

private struct Coaster: View {
    var unit: String
    @State private var height: CGFloat = 0

    var body: some View {
        Mat(unit: unit) { height = $0 }
            .frame(maxWidth: .infinity)
            .frame(height: height, alignment: .top)
            .clipped()
    }
}

/// バナーを持つ画面。幅が決まってから1度だけ読みこむ。
private struct Mat: UIViewControllerRepresentable {
    var unit: String
    var served: (CGFloat) -> Void

    func makeUIViewController(context: Context) -> Tray { Tray(unit: unit, served: served) }
    func updateUIViewController(_ tray: Tray, context: Context) {}

    final class Tray: UIViewController, GADBannerViewDelegate {
        private let banner = GADBannerView()
        private let served: (CGFloat) -> Void
        private var ordered = false

        init(unit: String, served: @escaping (CGFloat) -> Void) {
            self.served = served
            super.init(nibName: nil, bundle: nil)
            banner.adUnitID = unit
            banner.delegate = self
        }

        @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

        override func viewDidLayoutSubviews() {
            super.viewDidLayoutSubviews()
            let width = view.bounds.width
            guard !ordered, width > 0 else { return }
            ordered = true
            banner.rootViewController = self
            banner.adSize = GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(width)
            banner.frame = CGRect(origin: .zero, size: banner.adSize.size)
            view.addSubview(banner)
            banner.load(GADRequest())
        }

        func bannerViewDidReceiveAd(_ bannerView: GADBannerView) { served(bannerView.adSize.size.height) }
    }
}

/// 広告を出すまでの段取り。
enum Barista {
    /// 同意 → トラッキングの許可 → SDK の開始。使うユニットを返す（出さないときは nil）。
    @MainActor static func prepare() async -> String? {
        if Tasting.on || CommandLine.arguments.contains("-noAds") { return nil }

        let consent = UMPConsentInformation.sharedInstance
        if (try? await consent.requestConsentInfoUpdate(with: UMPRequestParameters())) != nil {
            let window = UIApplication.shared.connectedScenes.lazy.compactMap { $0 as? UIWindowScene }.first?.keyWindow
            try? await UMPConsentForm.loadAndPresentIfRequired(from: window?.rootViewController)
        }
        guard consent.canRequestAds else { return nil }

        if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
            // 画面が前に出るまで待たないと、許可の窓が出ない。
            repeat { try? await Task.sleep(for: .seconds(1)) } while UIApplication.shared.applicationState != .active
            _ = await ATTrackingManager.requestTrackingAuthorization()
        }

        let fromStore = await isStoreCopy()
        _ = await GADMobileAds.sharedInstance().start()
        return fromStore ? "ca-app-pub-6105029932689433/6794490399" : "ca-app-pub-3940256099942544/2435281174"
    }

    /// App Store から入れたものだけ true。開発・TestFlight・審査と、わからないときは Google のテスト広告にする。
    private static func isStoreCopy() async -> Bool {
        #if DEBUG || targetEnvironment(simulator)
        false
        #else
        switch try? await AppTransaction.shared {
        case .verified(let copy): copy.environment == .production
        default: false
        }
        #endif
    }
}
