import AppTrackingTransparency
import GoogleMobileAds
import StoreKit
import SwiftUI
import UserMessagingPlatform

/// 掲示板：各ページの下に1枠だけ出すバナー広告。
/// 「きょう」はページの中で文字を打つので、キーボードが出ているあいだは広告をたたむ。
struct Noticeboard<Page: View>: View {
    @ObservedObject var pin: Pin
    let page: Page
    @State private var posted = false
    @State private var typing = false

    init(_ pin: Pin, @ViewBuilder page: () -> Page) { self.pin = pin; self.page = page() }

    var body: some View {
        VStack(spacing: 0) {
            page
            if let unit = pin.unit {
                Poster(unit: unit, size: pin.size, posted: $posted)
                    .frame(width: pin.size.size.width, height: pin.size.size.height)
                    .frame(height: posted && !typing ? pin.size.size.height : 0, alignment: .top)
                    .clipped()
                    .allowsHitTesting(posted && !typing)
            }
        }
        .background(Wood.paper.ignoresSafeArea())
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in typing = true }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in typing = false }
    }
}

private struct Poster: UIViewRepresentable {
    var unit: String
    var size: GADAdSize
    @Binding var posted: Bool

    final class Eye: NSObject, GADBannerViewDelegate {
        var seen: () -> Void = {}
        func bannerViewDidReceiveAd(_ bannerView: GADBannerView) { seen() }
    }

    func makeCoordinator() -> Eye { Eye() }

    func makeUIView(context: Context) -> UIView {
        let board = UIView()
        let ad = GADBannerView(adSize: size)
        ad.adUnitID = unit
        ad.rootViewController = Pin.window?.rootViewController
        ad.delegate = context.coordinator
        context.coordinator.seen = { posted = true }
        board.addSubview(ad)
        ad.load(GADRequest())
        return board
    }

    func updateUIView(_ board: UIView, context: Context) {}
}

/// 広告の準備。デグーを登録して、ページが出てから1度だけ。
@MainActor
final class Pin: ObservableObject {
    @Published private(set) var unit: String?
    let size = GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(UIScreen.main.bounds.width)
    private var stuck = Demo.on || CommandLine.arguments.contains("-noAds")

    static var window: UIWindow? {
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes { if let w = scene.keyWindow { return w } }
        return nil
    }

    func stick() async {
        guard !stuck else { return }
        stuck = true
        let rule = UMPConsentInformation.sharedInstance
        _ = try? await rule.requestConsentInfoUpdate(with: UMPRequestParameters())
        _ = try? await UMPConsentForm.loadAndPresentIfRequired(from: Self.window?.rootViewController)
        guard rule.canRequestAds else { return }

        // 許可の窓は、アプリが前にいないと出ない。
        while ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
            try? await Task.sleep(for: .seconds(1))
            guard UIApplication.shared.applicationState == .active else { continue }
            if await ATTrackingManager.requestTrackingAuthorization() == .notDetermined { break }
        }

        let genuine = await Self.genuine
        _ = await GADMobileAds.sharedInstance().start()
        unit = genuine ? "ca-app-pub-6105029932689433/5261916876" : "ca-app-pub-3940256099942544/2435281174"
    }

    /// App Store から入れた版か。開発・TestFlight・審査や、わからないときは false（Google のテスト広告）。
    private static var genuine: Bool {
        get async {
            #if DEBUG || targetEnvironment(simulator)
            return false
            #else
            let result = try? await AppTransaction.shared
            guard case .verified(let t) = result else { return false }
            return t.environment == .production
            #endif
        }
    }
}
