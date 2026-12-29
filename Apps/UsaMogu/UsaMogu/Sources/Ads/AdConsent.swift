import AppTrackingTransparency
import GoogleMobileAds
import Observation
import StoreKit
import UIKit
import UserMessagingPlatform

/// 広告の準備。起動ごとに1回：同意フォーム（UMP）→ ATT → SDK の開始。
@MainActor
@Observable
final class AdConsent {
    enum State { case idle, running, live, disabled }

    private(set) var state: State
    /// 本番の広告にしてよいと確かめられたか（App Store の版のときだけ）。
    private var mayShowReal = false

    init() {
        let args = ProcessInfo.processInfo.arguments
        // テスト・録画（-noAds）とスクショの見本（-sample）では出さない。
        state = (args.contains("-noAds") || args.contains("-sample")) ? .disabled : .idle
    }

    func start() async {
        guard state == .idle else { return }
        state = .running

        let info = UMPConsentInformation.sharedInstance
        let refreshed: Bool = await withCheckedContinuation { cont in
            info.requestConsentInfoUpdate(with: UMPRequestParameters()) { error in cont.resume(returning: error == nil) }
        }
        if refreshed {
            try? await UMPConsentForm.loadAndPresentIfRequired(from: Self.presenter())
        }
        guard info.canRequestAds else {
            state = .disabled
            return
        }
        if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
            // 起動した直後は ATT のダイアログが出ないことがあるため、すこし待つ。
            try? await Task.sleep(for: .milliseconds(900))
            _ = await ATTrackingManager.requestTrackingAuthorization()
        }
        if let result = try? await AppTransaction.shared, case .verified(let transaction) = result {
            mayShowReal = transaction.environment == .production
        }
        _ = await GADMobileAds.sharedInstance().start()
        state = .live
    }

    /// Debug・TestFlight・審査や、確かめられなかったときは Google のテスト用バナーを出す。
    var bannerUnit: String {
        #if DEBUG
        return Self.googleTestBanner
        #else
        return mayShowReal ? Self.productionBanner : Self.googleTestBanner
        #endif
    }

    private static let googleTestBanner = "ca-app-pub-3940256099942544/2435281174"
    /// AdMob「UsaMogu Banner」（2026-11-20 作成）。
    private static let productionBanner = "ca-app-pub-6105029932689433/4405375674"

    static func presenter() -> UIViewController? {
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
        var vc = window?.rootViewController
        while let shown = vc?.presentedViewController { vc = shown }
        return vc
    }
}
