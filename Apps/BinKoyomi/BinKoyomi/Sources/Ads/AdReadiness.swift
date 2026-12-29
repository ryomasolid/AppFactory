import AppTrackingTransparency
import GoogleMobileAds
import Observation
import StoreKit
import UIKit
import UserMessagingPlatform

/// 広告を出せるかどうか。起動ごとに：同意（UMP）→ ATT → SDK 開始。
@MainActor
@Observable
final class AdReadiness {
    enum Status { case notYet, working, ready, blocked }

    private(set) var status: Status
    /// 購入記録が App Store のものだったか。取れなければ false のまま＝テスト用。
    private var boughtInStore = false

    init() {
        let a = ProcessInfo.processInfo.arguments
        // テスト・審査用の録画（-noAds）とスクショ（-sample）では出さない。
        status = a.contains("-noAds") || a.contains("-sample") ? .blocked : .notYet
    }

    func begin() async {
        guard status == .notYet else { return }
        status = .working

        let consent = UMPConsentInformation.sharedInstance
        let ok = await withCheckedContinuation { (c: CheckedContinuation<Bool, Never>) in
            consent.requestConsentInfoUpdate(with: UMPRequestParameters()) { err in c.resume(returning: err == nil) }
        }
        if ok { try? await UMPConsentForm.loadAndPresentIfRequired(from: Self.frontController()) }
        guard consent.canRequestAds else {
            status = .blocked
            return
        }
        if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
            // 起動直後は ATT の画面が出ないことがあるので、ひと呼吸おく。
            try? await Task.sleep(for: .seconds(1))
            _ = await ATTrackingManager.requestTrackingAuthorization()
        }
        if case .verified(let t)? = try? await AppTransaction.shared { boughtInStore = t.environment == .production }
        _ = await GADMobileAds.sharedInstance().start()
        status = .ready
    }

    /// 本物は App Store 版だけ。ほかは Google のテスト用ユニット。
    var unit: String {
        #if DEBUG
        return Self.sampleUnit
        #else
        return boughtInStore ? Self.realUnit : Self.sampleUnit
        #endif
    }

    private static let sampleUnit = "ca-app-pub-3940256099942544/2435281174"
    /// AdMob「BinKoyomi Banner」（2026-11-20 作成）。
    private static let realUnit = "ca-app-pub-6105029932689433/6905661913"

    static func frontController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        var top = scenes.flatMap(\.windows).first(where: \.isKeyWindow)?.rootViewController
        while let next = top?.presentedViewController { top = next }
        return top
    }
}
