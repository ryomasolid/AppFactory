import AppTrackingTransparency
import GoogleMobileAds
import Observation
import StoreKit
import UIKit
import UserMessagingPlatform

/// 広告のスイッチ。起動ごとに 同意（UMP）→ トラッキングの許可（ATT）→ SDK 開始 の順に進む。
@MainActor
@Observable
final class AdSwitch {
    enum Mode { case pending, preparing, on, off }

    private(set) var mode: Mode
    /// App Store 版の確認がとれたか。とれるまではテスト用のバナーにしておく。
    private var verifiedStore = false

    init() {
        let args = ProcessInfo.processInfo.arguments
        // -noAds（テスト・録画）と -sample（スクショ）は広告なし。
        mode = args.contains("-noAds") || args.contains("-sample") ? .off : .pending
    }

    func prepare() async {
        guard mode == .pending else { return }
        mode = .preparing

        let info = UMPConsentInformation.sharedInstance
        let fresh = await withCheckedContinuation { (k: CheckedContinuation<Bool, Never>) in
            info.requestConsentInfoUpdate(with: UMPRequestParameters()) { k.resume(returning: $0 == nil) }
        }
        if fresh { try? await UMPConsentForm.loadAndPresentIfRequired(from: Self.topVC()) }
        guard info.canRequestAds else {
            mode = .off
            return
        }
        if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
            // 起動の直後だと ATT のダイアログが出ないことがある。
            try? await Task.sleep(for: .milliseconds(1100))
            _ = await ATTrackingManager.requestTrackingAuthorization()
        }
        if let r = try? await AppTransaction.shared, case .verified(let tx) = r {
            verifiedStore = tx.environment == .production
        }
        _ = await GADMobileAds.sharedInstance().start()
        mode = .on
    }

    /// Debug・TestFlight・審査・確認がとれないときはテスト用のバナー。
    var bannerID: String {
        #if DEBUG
        return Self.demoBanner
        #else
        return verifiedStore ? Self.liveBanner : Self.demoBanner
        #endif
    }

    private static let demoBanner = "ca-app-pub-3940256099942544/2435281174"
    /// AdMob「NekoChikko Banner」（2026-11-20 作成）。
    private static let liveBanner = "ca-app-pub-6105029932689433/4658325412"

    static func topVC() -> UIViewController? {
        let key = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.windows.first(where: \.isKeyWindow) }
            .first
        var vc = key?.rootViewController
        while let p = vc?.presentedViewController { vc = p }
        return vc
    }
}
