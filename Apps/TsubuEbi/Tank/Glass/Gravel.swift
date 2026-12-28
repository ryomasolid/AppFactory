import AppTrackingTransparency
import Combine
import GoogleMobileAds
import StoreKit
import SwiftUI
import UserMessagingPlatform

/// 底砂：水そうの底、タブの中身の下に敷く1枠のバナー広告。
@MainActor final class Gravel: ObservableObject {
    @Published private(set) var unit: String?
    private var poured = false

    func pour() {
        let a = ProcessInfo.processInfo.arguments
        if poured || a.contains("-aquarium") || a.contains("-noAds") { return }
        poured = true
        let info = UMPConsentInformation.sharedInstance
        info.requestConsentInfoUpdate(with: UMPRequestParameters()) { [weak self] _ in
            Task { @MainActor in
                // 必要な地域でだけ、同意の画面が出る。
                try? await UMPConsentForm.loadAndPresentIfRequired(from: Self.host)
                if info.canRequestAds { await self?.settle() }
            }
        }
    }

    /// 許可をたずねて、広告を始める。
    private func settle() async {
        if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
            try? await Task.sleep(for: .seconds(1.5))
            while UIApplication.shared.applicationState != .active { try? await Task.sleep(for: .seconds(0.5)) }
            _ = await ATTrackingManager.requestTrackingAuthorization()
        }
        let sold = await Self.sold()
        await GADMobileAds.sharedInstance().start()
        // 本番は App Store の版だけ。それ以外は Google のテスト広告。
        unit = sold ? "ca-app-pub-6105029932689433/7121793457" : "ca-app-pub-3940256099942544/2435281174"
    }

    private static func sold() async -> Bool {
        #if DEBUG || targetEnvironment(simulator)
        return false
        #else
        guard let s = try? await AppTransaction.shared, case let .verified(v) = s else { return false }
        return v.environment == .production
        #endif
    }

    static var host: UIViewController? { UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }.first }
}

extension View {
    func gravel(_ bed: Gravel) -> some View { modifier(GravelBed(bed: bed)) }
}

private struct GravelBed: ViewModifier {
    @ObservedObject var bed: Gravel
    @StateObject private var layer = GravelLayer()

    func body(content: Content) -> some View {
        VStack(spacing: 0) {
            content
            if let b = layer.banner {
                Sand(banner: b).frame(width: b.adSize.size.width, height: b.adSize.size.height).frame(height: layer.depth, alignment: .top).clipped()
            }
        }
        .background(Glass.deep.ignoresSafeArea())
        // 開いたタブから順に読みこむ。
        .onAppear { layer.fill(bed.unit) }
        .onChange(of: bed.unit) { _, u in layer.fill(u) }
    }

    private struct Sand: UIViewRepresentable {
        let banner: GADBannerView
        func makeUIView(context: Context) -> GADBannerView { banner }
        func updateUIView(_ v: GADBannerView, context: Context) {}
    }
}

/// タブ1つぶんのバナー。
@MainActor private final class GravelLayer: NSObject, ObservableObject, GADBannerViewDelegate {
    @Published var banner: GADBannerView?
    @Published var depth: CGFloat = 0

    func fill(_ unit: String?) {
        guard banner == nil, let unit else { return }
        let b = GADBannerView(adSize: GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(UIScreen.main.bounds.width))
        b.adUnitID = unit; b.rootViewController = Gravel.host; b.delegate = self
        banner = b
        b.load(GADRequest())
    }

    nonisolated func bannerViewDidReceiveAd(_ bannerView: GADBannerView) {
        MainActor.assumeIsolated { depth = bannerView.adSize.size.height }
    }
}
