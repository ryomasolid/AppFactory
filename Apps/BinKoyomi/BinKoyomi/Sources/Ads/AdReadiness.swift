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
    private var testFlight = false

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
        if case .verified(let t)? = try? await AppTransaction.shared { testFlight = t.environment == .sandbox }
        _ = await GADMobileAds.sharedInstance().start()
        status = .ready
    }

    /// Debug と TestFlight では Google のテスト用ユニット。
    var unit: String {
        #if DEBUG
        return Self.sampleUnit
        #else
        return testFlight ? Self.sampleUnit : Self.realUnit
        #endif
    }

    private static let sampleUnit = "ca-app-pub-3940256099942544/2435281174"
    // TODO: AdMob に「BinKoyomi Banner」を作ったら本番のユニットへ。
    private static let realUnit = "ca-app-pub-3940256099942544/2435281174"

    static func frontController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        var top = scenes.flatMap(\.windows).first(where: \.isKeyWindow)?.rootViewController
        while let next = top?.presentedViewController { top = next }
        return top
    }
}
