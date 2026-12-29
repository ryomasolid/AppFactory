import AppTrackingTransparency
import GoogleMobileAds
import Observation
import StoreKit
import UIKit
import UserMessagingPlatform

/// 広告を出してよいかを決める。起動のたびに UMP の同意 → ATT → SDK の開始。
@MainActor
@Observable
final class BannerGate {
    enum Phase { case idle, working, ready, closed }

    private(set) var phase: Phase
    /// App Store で配られた版か。はっきりしないときはサンプルの広告のまま。
    private var distributed = false

    init(arguments: [String] = ProcessInfo.processInfo.arguments) {
        // テスト・録画（-noAds）とスクショの見本（-sample）では出さない。
        phase = arguments.contains("-noAds") || arguments.contains("-sample") ? .closed : .idle
    }

    func start() async {
        guard phase == .idle else { return }
        phase = .working

        let consent = UMPConsentInformation.sharedInstance
        let updated: Bool = await withCheckedContinuation { done in
            consent.requestConsentInfoUpdate(with: UMPRequestParameters()) { err in done.resume(returning: err == nil) }
        }
        if updated {
            try? await UMPConsentForm.loadAndPresentIfRequired(from: Self.presenter())
        }
        guard consent.canRequestAds else {
            phase = .closed
            return
        }
        if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
            // 画面が出きる前に頼むとダイアログが出ないので少し待つ。
            try? await Task.sleep(for: .seconds(1.2))
            _ = await ATTrackingManager.requestTrackingAuthorization()
        }
        if case .verified(let t)? = try? await AppTransaction.shared {
            distributed = t.environment == .production
        }
        _ = await GADMobileAds.sharedInstance().start()
        phase = .ready
    }

    /// App Store 版のほかは Google のテスト用ユニットを使う。
    var unitID: String {
        #if DEBUG
        Self.sampleUnit
        #else
        distributed ? Self.productionUnit : Self.sampleUnit
        #endif
    }

    private static let sampleUnit = "ca-app-pub-3940256099942544/2435281174"
    /// AdMob「HariNuku Banner」（2026-11-23 作成）。
    private static let productionUnit = "ca-app-pub-6105029932689433/2535096083"

    static func presenter() -> UIViewController? {
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }
        var top = window?.rootViewController
        while let next = top?.presentedViewController { top = next }
        return top
    }
}
