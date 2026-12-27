import AppTrackingTransparency
import GoogleMobileAds
import StoreKit
import SwiftUI
import UserMessagingPlatform

/// 広告の枝。`unit` があるときだけ、各ページの下に1枠出す。
@MainActor @Observable final class AdBranch {
    private(set) var unit: String?
    @ObservationIgnored private var tried = false

    func grow() async {
        if tried || Stage.name != nil || Stage.args.contains("-quiet") { return }
        tried = true
        guard await agree() else { return }
        await askTracking()
        let id = await Self.pick()
        _ = await GADMobileAds.sharedInstance().start()
        unit = id
    }

    private func agree() async -> Bool {
        let u = UMPConsentInformation.sharedInstance
        do {
            try await u.requestConsentInfoUpdate(with: .init())
            if let w = (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.keyWindow { try await UMPConsentForm.loadAndPresentIfRequired(from: w.rootViewController) }
        } catch { /* 通信できないときは、前の同意のまま */ }
        return u.canRequestAds
    }

    /// 画面が前にいないと たずねる窓が出ないので、待ってから。
    private func askTracking() async {
        guard ATTrackingManager.trackingAuthorizationStatus == .notDetermined else { return }
        repeat { try? await Task.sleep(for: .seconds(1)) } while UIApplication.shared.applicationState != .active
        _ = await ATTrackingManager.requestTrackingAuthorization()
    }

    /// 本番の広告は、App Store から入れた版だけ。それ以外は Google の練習用。
    private static func pick() async -> String {
        let rehearsal = "ca-app-pub-3940256099942544/2435281174"
        #if DEBUG || targetEnvironment(simulator)
        return rehearsal
        #else
        guard case .verified(let receipt)? = try? await AppTransaction.shared, receipt.environment == .production else { return rehearsal }
        return "ca-app-pub-6105029932689433/2503878284"
        #endif
    }
}

struct BranchBanner: View {
    @Environment(AdBranch.self) private var ads
    @State private var here = false
    var body: some View {
        let size = GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(UIScreen.main.bounds.width)
        Slot(unit: ads.unit ?? "", size: size, here: $here).frame(width: size.size.width, height: size.size.height).frame(height: here ? size.size.height : 0, alignment: .top).clipped()
    }

    private struct Slot: UIViewRepresentable {
        var unit: String, size: GADAdSize
        @Binding var here: Bool
        func makeCoordinator() -> Ear { Ear { here = true } }
        func makeUIView(context: Context) -> GADBannerView {
            let b = GADBannerView(adSize: size)
            b.adUnitID = unit
            b.rootViewController = (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.keyWindow?.rootViewController
            b.delegate = context.coordinator
            b.load(GADRequest())
            return b
        }
        func updateUIView(_ v: GADBannerView, context: Context) {}
    }

    final class Ear: NSObject, GADBannerViewDelegate {
        let heard: () -> Void
        init(_ heard: @escaping () -> Void) { self.heard = heard }
        func bannerViewDidReceiveAd(_ bannerView: GADBannerView) { heard() }
    }
}
