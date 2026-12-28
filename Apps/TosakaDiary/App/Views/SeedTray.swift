import AppTrackingTransparency
import GoogleMobileAds
import StoreKit
import SwiftUI
import UserMessagingPlatform

/// えさ皿：ケージの底に1枚だけ置くバナー広告。タブごとに中身の下へ入る。
struct SeedTray: View {
    let seed: Seed
    @State private var filled = false

    var body: some View {
        if case .ready(let unit) = seed {
            let size = GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(UIScreen.main.bounds.width)
            Bowl(unit: unit, size: size, filled: $filled)
                .frame(width: size.size.width, height: size.size.height)
                .frame(height: filled ? size.size.height : 0, alignment: .bottom)
                .clipped()
        }
    }

    private struct Bowl: UIViewControllerRepresentable {
        let unit: String
        let size: GADAdSize
        @Binding var filled: Bool

        func makeCoordinator() -> Beak { Beak { filled = true } }

        func makeUIViewController(context: Context) -> UIViewController {
            let host = UIViewController()
            let ad = GADBannerView(adSize: size)
            ad.adUnitID = unit
            ad.rootViewController = host
            ad.delegate = context.coordinator
            host.view = ad
            ad.load(GADRequest())
            return host
        }

        func updateUIViewController(_ host: UIViewController, context: Context) {}
    }

    private final class Beak: NSObject, GADBannerViewDelegate {
        let peck: () -> Void
        init(peck: @escaping () -> Void) { self.peck = peck }
        func bannerViewDidReceiveAd(_ bannerView: GADBannerView) { peck() }
    }
}

/// 広告の準備のぐあい。
enum Seed: Equatable {
    case none
    case ready(String)

    /// 見本（-sample）と、テスト・録画（-noAds）では広告を出さない。
    @MainActor
    static func sow() async -> Seed {
        guard !Sample.on, !ProcessInfo.processInfo.arguments.contains("-noAds"), await agreed() else { return .none }
        if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
            await untilActive()
            await ATTrackingManager.requestTrackingAuthorization()
        }
        let unit = await unitForThisCopy()
        await GADMobileAds.sharedInstance().start()
        return .ready(unit)
    }

    @MainActor
    private static func agreed() async -> Bool {
        let paper = UMPConsentInformation.sharedInstance
        let window = (UIApplication.shared.connectedScenes.first { $0 is UIWindowScene } as? UIWindowScene)?.keyWindow
        try? await paper.requestConsentInfoUpdate(with: UMPRequestParameters())
        if paper.formStatus == .available { try? await UMPConsentForm.loadAndPresentIfRequired(from: window?.rootViewController) }
        return paper.canRequestAds
    }

    /// 前に出てすぐは許可の窓が出ないことがあるので、少し待つ。
    @MainActor
    private static func untilActive() async {
        var calm = 0
        while calm < 3 {
            try? await Task.sleep(for: .milliseconds(400))
            calm = UIApplication.shared.applicationState == .active ? calm + 1 : 0
        }
    }

    /// 本番の広告は App Store の版だけ。自分や審査の人の端末では、Google のテスト広告にする。
    private static func unitForThisCopy() async -> String {
        let trial = "ca-app-pub-3940256099942544/2435281174"
        #if DEBUG || targetEnvironment(simulator)
        return trial
        #else
        guard let copy = try? await AppTransaction.shared.payloadValue else { return trial }
        return copy.environment == .production ? "ca-app-pub-6105029932689433/3593611983" : trial
        #endif
    }
}
