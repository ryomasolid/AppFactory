import AppTrackingTransparency
import GoogleMobileAds
import Observation
import UIKit
import UserMessagingPlatform

/// 広告の同意フローを管理する。
/// UMP（GDPR等の同意）→ ATT（トラッキング許可）→ AdMob 初期化、の順で1回だけ実行する。
@MainActor
@Observable
final class ConsentManager {
    static let shared = ConsentManager()
    private var started = false
    /// ATT の返事と AdMob の初期化が終わったら true。バナーはこれを待ってから読み込む
    /// （トラッキングの許可より前に広告リクエストを出さない）。
    private(set) var adsReady = false

    func start() {
        guard !started else { return }
        // 広告非表示（スクショ撮影）時は同意・ATT フローを一切走らせない。
        guard !Launch.hideAds else { return }
        started = true

        let parameters = UMPRequestParameters()
        parameters.tagForUnderAgeOfConsent = false

        // UMP / ATT のコールバックは非分離（任意のスレッド）で呼ばれるので、
        // MainActor に戻してから UI とこのクラスの状態に触る。
        UMPConsentInformation.sharedInstance.requestConsentInfoUpdate(with: parameters) { [weak self] error in
            let didFail = error != nil
            Task { @MainActor in
                // 同意フォームの表示に失敗しても、ATT と広告初期化は続ける
                // （同意が不要な地域では何も表示されずに返る）。
                if !didFail {
                    try? await UMPConsentForm.loadAndPresentIfRequired(from: Self.topViewController())
                }
                self?.requestATTThenStartAds()
            }
        }
    }

    private func requestATTThenStartAds() {
        Task { @MainActor in
            if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
                // アプリが active になる前や、ほかの画面が閉じきる前に呼ぶと
                // ダイアログが出ずに .notDetermined のまま返る。active を待ってから少しあける。
                for _ in 0..<20 where UIApplication.shared.applicationState != .active {
                    try? await Task.sleep(for: .milliseconds(500))
                }
                try? await Task.sleep(for: .seconds(1))
                _ = await ATTrackingManager.requestTrackingAuthorization()
            }
            _ = await GADMobileAds.sharedInstance().start()
            adsReady = true
        }
    }

    private static func topViewController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        var top = scene?.keyWindow?.rootViewController
        while let presented = top?.presentedViewController { top = presented }
        return top
    }
}
