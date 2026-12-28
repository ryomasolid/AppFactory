import AppTrackingTransparency
import GoogleMobileAds
import StoreKit
import SwiftUI
import UserMessagingPlatform

/// 小屋の立て札：各タブの下に出す1枠のバナー広告。
@MainActor @Observable final class Signpost {
    enum Copy: String {
        case practice = "ca-app-pub-3940256099942544/2435281174"
        case shop = "ca-app-pub-6105029932689433/9939528484"
    }

    private(set) var copy: Copy?
    @ObservationIgnored private var job: Task<Void, Never>?

    /// 何度よんでも、準備は起動ごとに1回。
    func stand() {
        let a = ProcessInfo.processInfo.arguments
        guard job == nil, !a.contains("-mihonGoya"), !a.contains("-noAds") else { return }
        job = Task {
            guard await askConsent() else { return }
            await askTracking()
            let c = await which()
            _ = await GADMobileAds.sharedInstance().start()
            copy = c
        }
    }

    private func askConsent() async -> Bool {
        let c = UMPConsentInformation.sharedInstance
        if (try? await c.requestConsentInfoUpdate(with: UMPRequestParameters())) != nil, let top = Self.top { _ = try? await UMPConsentForm.loadAndPresentIfRequired(from: top) }
        return c.canRequestAds
    }

    private func askTracking() async {
        guard case .notDetermined = ATTrackingManager.trackingAuthorizationStatus else { return }
        // 登録の画面が閉じきり、アプリが前にいるときにたずねる。
        repeat { try? await Task.sleep(for: .seconds(1)) } while UIApplication.shared.applicationState != .active || Self.top?.presentedViewController != nil
        _ = await ATTrackingManager.requestTrackingAuthorization()
    }

    /// App Store から入れた版だけ .shop。開発・TestFlight・審査や、判定できないときは練習用。
    private func which() async -> Copy {
        #if DEBUG || targetEnvironment(simulator)
        return .practice
        #else
        if case .verified(let x)? = try? await AppTransaction.shared, x.environment == .production { return .shop }
        return .practice
        #endif
    }

    static var top: UIViewController? { (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.keyWindow?.rootViewController }
}

/// 部屋と、その下の立て札。
struct WithSign<R: View>: View {
    @Environment(Signpost.self) private var post
    @ViewBuilder var room: () -> R
    @State private var up = false

    var body: some View {
        let size = GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(UIScreen.main.bounds.width)
        VStack(spacing: 0) {
            room()
            if let copy = post.copy {
                Color.clear.frame(height: up ? size.size.height : 0)
                    .overlay(alignment: .top) { Plate(copy: copy, size: size, up: $up).frame(width: size.size.width, height: size.size.height).opacity(up ? 1 : 0) }
                    .clipped()
            }
        }
        .background(Straw.mist.ignoresSafeArea())
    }
}

private struct Plate: UIViewRepresentable {
    var copy: Signpost.Copy, size: GADAdSize
    @Binding var up: Bool
    func makeCoordinator() -> Quail { Quail(self) }
    func makeUIView(context: Context) -> GADBannerView {
        let b = GADBannerView(adSize: size)
        b.adUnitID = copy.rawValue
        b.rootViewController = Signpost.top
        b.delegate = context.coordinator
        b.load(GADRequest())
        return b
    }
    func updateUIView(_ b: GADBannerView, context: Context) {}
    final class Quail: NSObject, GADBannerViewDelegate {
        private let plate: Plate
        init(_ plate: Plate) { self.plate = plate }
        func bannerViewDidReceiveAd(_ bannerView: GADBannerView) { plate.up = true }
    }
}
