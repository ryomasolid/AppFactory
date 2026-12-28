import AppTrackingTransparency
import GoogleMobileAds
import StoreKit
import SwiftUI
import UserMessagingPlatform

/// 街でもらうポケットティッシュの広告のように、各タブの下に1枚だけはさむバナー。
/// 症状や薬の記録は、広告のリクエストに一切わたさない。
@MainActor
@Observable
final class PocketTissue {
    /// 使う広告ユニット。nil のあいだは何も出さない。
    private(set) var unit: String?
    @ObservationIgnored private var opened = false

    private enum Unit {
        static let test = "ca-app-pub-3940256099942544/2435281174"
        static let real = "ca-app-pub-6105029932689433/7177633774"
    }

    /// 見本（-demo）と、広告なしのテスト・録画（-noAds）では開かない。
    private var closed: Bool { opened || Demo.on || ProcessInfo.processInfo.arguments.contains("-noAds") }

    func open() async {
        guard !closed else { return }
        opened = true
        guard await consent() else { return }
        await tracking()
        let next = await storeVersion() ? Unit.real : Unit.test
        _ = await GADMobileAds.sharedInstance().start()
        unit = next
    }

    private func consent() async -> Bool {
        let info = UMPConsentInformation.sharedInstance
        do {
            try await info.requestConsentInfoUpdate(with: UMPRequestParameters())
            try await UMPConsentForm.loadAndPresentIfRequired(from: Self.root)
        } catch {
            // 圏外など。前の同意が残っていれば進める。
        }
        return info.canRequestAds
    }

    /// アプリが前に出ていないと許可の窓が出ずに終わるので、待ってからたずねる。
    private func tracking() async {
        guard ATTrackingManager.trackingAuthorizationStatus == .notDetermined else { return }
        while UIApplication.shared.applicationState != .active { try? await Task.sleep(for: .milliseconds(500)) }
        try? await Task.sleep(for: .seconds(1))
        _ = await ATTrackingManager.requestTrackingAuthorization()
    }

    /// 本番の広告は App Store から入れた版だけ。開発・TestFlight・審査・判定できないときはテスト広告。
    private func storeVersion() async -> Bool {
        #if DEBUG || targetEnvironment(simulator)
        return false
        #else
        guard case .verified(let app)? = try? await AppTransaction.shared else { return false }
        return app.environment == .production
        #endif
    }

    static var root: UIViewController? {
        UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first?.rootViewController
    }
}

extension View {
    /// 画面の下にバナーをはさむ。
    func tissue(_ unit: String?) -> some View {
        VStack(spacing: 0) {
            self
            if let unit { TissueSlip(unit: unit) }
        }
        .background(Hue.paper.ignoresSafeArea())
    }
}

private struct TissueSlip: View {
    let unit: String
    @State private var arrived = false
    private let size = GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(UIScreen.main.bounds.width)

    var body: some View {
        // 読みこみ中も本来の大きさで持ち、見える高さだけを 0 にしておく。
        Paper(unit: unit, size: size, arrived: $arrived)
            .frame(width: size.size.width, height: size.size.height)
            .frame(height: arrived ? size.size.height : 0, alignment: .top)
            .clipped()
    }

    struct Paper: UIViewRepresentable {
        let unit: String
        let size: GADAdSize
        @Binding var arrived: Bool

        func makeCoordinator() -> Watcher { Watcher(arrived: $arrived) }
        func makeUIView(context: Context) -> GADBannerView {
            let view = GADBannerView(adSize: size)
            view.adUnitID = unit
            view.rootViewController = PocketTissue.root
            view.delegate = context.coordinator
            view.load(GADRequest())
            return view
        }
        func updateUIView(_ view: GADBannerView, context: Context) {}
    }

    final class Watcher: NSObject, GADBannerViewDelegate {
        private var arrived: Binding<Bool>
        init(arrived: Binding<Bool>) { self.arrived = arrived }
        func bannerViewDidReceiveAd(_ bannerView: GADBannerView) { arrived.wrappedValue = true }
    }
}
