import SwiftData
import SwiftUI
import UserNotifications

@main
struct MoruVitaApp: App {
    private let container: ModelContainer

    init() {
        // 見本（-demo）はメモリの中だけ。
        let config = ModelConfiguration(isStoredInMemoryOnly: Sample.active)
        do {
            container = try ModelContainer(for: Schema(StoreV1.models), configurations: [config])
        } catch {
            fatalError("記録を開けませんでした: \(error)")
        }
        if Sample.active { Sample.load(into: container.mainContext) }
    }

    var body: some Scene {
        WindowGroup {
            Root().tint(Tone.leaf)
        }
        .modelContainer(container)
    }
}

struct Root: View {
    @Environment(\.scenePhase) private var phase
    @Query(sort: \Cavy.order) private var herd: [Cavy]
    @State private var tab = Sample.firstTab
    @State private var adUnit: AdUnit?
    var pulse = Pulse()

    var body: some View {
        let _ = pulse.counts
        Group {
            if herd.isEmpty {
                FirstRun()
            } else {
                TabView(selection: $tab) {
                    TodayView().adShelf()
                        .tabItem { Label("きょう", systemImage: "sun.max") }.tag(0)
                    VitaminView().adShelf()
                        .tabItem { Label("ビタミンC", systemImage: "leaf") }.tag(1)
                    WeighView().adShelf()
                        .tabItem { Label("体重", systemImage: "scalemass") }.tag(2)
                    LookView().adShelf()
                        .tabItem { Label("ようす", systemImage: "pawprint") }.tag(3)
                    SettingsView().adShelf()
                        .tabItem { Label("設定", systemImage: "gearshape") }.tag(4)
                }
                .environment(\.adUnit, adUnit)
                .task { if let unit = await AdGate.open() { adUnit = unit } }
            }
        }
        .onChange(of: phase) { _, p in if p != .active { Task { await VitaBell.schedule(herd) } } }
        .onChange(of: pulse.counts) { _, _ in Task { await VitaBell.schedule(herd) } }
    }
}

/// いま見ている1匹（UserDefaults に ident の文字列）。
enum Focus {
    static let key = "focus.cavy"

    static func pick(_ herd: [Cavy], _ id: String) -> Cavy? {
        herd.first { $0.ident.uuidString == id } ?? herd.first
    }
}

/// ペレットの袋（家で1つ）：100g あたりのビタミンC と開けた日。
enum Pellet {
    static let mgKey = "pellet.mgPer100g"
    static let openedKey = "pellet.opened"

    static var mgPer100g: Double { UserDefaults.standard.double(forKey: mgKey) }

    static var opened: Date? {
        let t = UserDefaults.standard.double(forKey: openedKey)
        return t > 0 ? Date(timeIntervalSince1970: t) : nil
    }
}

/// 子の記録が増えたり減ったりしたら描き直すための合図。
struct Pulse: DynamicProperty {
    @Query private var a: [BodyCheck]
    @Query private var b: [Serving]
    @Query private var c: [Climate]
    @Query private var d: [Daily]
    @Query private var e: [Cavy]

    var counts: [Int] { [a.count, b.count, c.count, d.count, e.count] }
}

/// ビタミンCのお知らせ：その日まだ誰かにあげていなければ、決めた時刻に1回。
enum VitaBell {
    static let onKey = "vitabell.on"
    static let minuteKey = "vitabell.minute"
    static let standard = 19 * 60
    private static let id = "moruvita.vitamin"

    static var minute: Int { (UserDefaults.standard.object(forKey: minuteKey) as? Int) ?? standard }

    @MainActor
    static func schedule(_ herd: [Cavy], now: Date = Date()) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        guard !Sample.active, !herd.isEmpty, UserDefaults.standard.bool(forKey: onKey) else { return }
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }
        let m = minute
        let doneToday = herd.allSatisfy { c in c.doses.contains { Day.same($0.at, now) } }
        var fire = Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: now)!
        if doneToday || fire <= now { fire = Day.shift(1, fire) }
        let content = UNMutableNotificationContent()
        content.title = "きょうのビタミンC"
        content.body = herd.count == 1 ? "\(herd[0].name)の野菜はもうあげましたか？" : "みんなの野菜はもうあげましたか？"
        content.sound = .default
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
        try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
    }

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }
}
