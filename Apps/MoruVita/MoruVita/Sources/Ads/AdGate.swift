import AppTrackingTransparency
import GoogleMobileAds
import StoreKit
import UIKit
import UserMessagingPlatform

/// どの広告ユニットを使うか。本番は App Store 版だけにする。
/// 開発中・TestFlight・審査で本番の広告が押されると、無効なトラフィックと見なされる。
enum AdUnit: String {
    case trial = "ca-app-pub-3940256099942544/2435281174"
    case live = "ca-app-pub-6105029932689433/6223273622"

    static func resolve() async -> AdUnit {
        #if DEBUG || targetEnvironment(simulator)
        .trial
        #else
        switch try? await AppTransaction.shared {
        case .verified(let info): info.environment == .production ? .live : .trial
        default: .trial
        }
        #endif
    }
}

/// 広告を出すまでの手順。すべて通ったときだけユニットを返す。
@MainActor
enum AdGate {
    private static var opened = false

    static func open() async -> AdUnit? {
        // 見本（-demo）と、テスト・録画（-noAds）では通さない。
        if opened || Sample.active || CommandLine.arguments.contains("-noAds") { return nil }
        opened = true
        guard await consented() else { return nil }
        await askToTrack()
        let unit = await AdUnit.resolve()
        await withCheckedContinuation { done in
            GADMobileAds.sharedInstance().start { _ in done.resume() }
        }
        return unit
    }

    /// 地域によって同意の画面（UMP）を出す。
    private static func consented() async -> Bool {
        let info = UMPConsentInformation.sharedInstance
        if (try? await info.requestConsentInfoUpdate(with: nil)) != nil {
            try? await UMPConsentForm.loadAndPresentIfRequired(from: presenter())
        }
        return info.canRequestAds
    }

    /// アプリが前面になって落ち着いてから頼む（早すぎるとダイアログが出ない）。
    private static func askToTrack() async {
        guard ATTrackingManager.trackingAuthorizationStatus == .notDetermined else { return }
        repeat { try? await Task.sleep(for: .seconds(1)) } while UIApplication.shared.applicationState != .active
        _ = await ATTrackingManager.requestTrackingAuthorization()
    }

    static func presenter() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes.first { $0.activationState == .foregroundActive } as? UIWindowScene
        return scene?.keyWindow.flatMap { window in
            sequence(first: window.rootViewController) { $0?.presentedViewController }.prefix { $0 != nil }.reversed().first ?? nil
        }
    }
}
