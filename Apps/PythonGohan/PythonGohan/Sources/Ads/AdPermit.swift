import AppTrackingTransparency
import GoogleMobileAds
import Observation
import StoreKit
import UIKit
import UserMessagingPlatform

/// 広告を読んでよいかの見張り。起動ごとに 同意フォーム（UMP）→ トラッキングの許可 → SDK の開始 の順で1回だけ進める。
@MainActor
@Observable
final class AdPermit {
    private(set) var isOpen = false
    /// 広告ユニット。`isOpen` になる前に決まる。
    private(set) var unit = AdPermit.testUnit
    private var begun = false

    private static let testUnit = "ca-app-pub-3940256099942544/2435281174"
    /// AdMob「PythonGohan Banner」（2026-12-25 作成）。
    private static let liveUnit = "ca-app-pub-6105029932689433/7095030844"

    /// 見本（-demo）と、単体テスト・録画（-noAds）では動かさない。
    private static var muted: Bool {
        Demo.isOn || ProcessInfo.processInfo.arguments.contains("-noAds")
    }

    func begin() async {
        guard !begun, !Self.muted else { return }
        begun = true
        guard await agreed() else { return }
        await askTracking()
        unit = await Self.pickUnit()
        _ = await GADMobileAds.sharedInstance().start()
        isOpen = true
    }

    private func agreed() async -> Bool {
        let info = UMPConsentInformation.sharedInstance
        let fresh: Bool = await withCheckedContinuation { reply in
            info.requestConsentInfoUpdate(with: UMPRequestParameters()) { error in reply.resume(returning: error == nil) }
        }
        if fresh { try? await UMPConsentForm.loadAndPresentIfRequired(from: Self.topController()) }
        return info.canRequestAds
    }

    /// 画面が前に出きる前に頼むと、ダイアログが出ないまま終わる。
    private func askTracking() async {
        guard ATTrackingManager.trackingAuthorizationStatus == .notDetermined else { return }
        for _ in 0..<20 where UIApplication.shared.applicationState != .active {
            try? await Task.sleep(for: .milliseconds(500))
        }
        try? await Task.sleep(for: .seconds(1))
        _ = await ATTrackingManager.requestTrackingAuthorization()
    }

    /// 本番の広告は App Store 版だけ。開発中・TestFlight・審査は Google のテスト用を使う
    /// （自分や審査の人が本番の広告を押すと、無効なトラフィックになる）。
    private static func pickUnit() async -> String {
        #if DEBUG || targetEnvironment(simulator)
        return testUnit
        #else
        if case .verified(let app)? = try? await AppTransaction.shared {
            return app.environment == .production ? liveUnit : testUnit
        }
        return Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt" ? testUnit : liveUnit
        #endif
    }

    static func topController() -> UIViewController? {
        let windows = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }
        var top = windows.first?.rootViewController
        while let next = top?.presentedViewController { top = next }
        return top
    }
}
