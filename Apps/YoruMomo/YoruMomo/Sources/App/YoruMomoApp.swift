import SwiftData
import SwiftUI
import UserNotifications

@main
struct YoruMomoApp: App {
    private let container: ModelContainer

    init() {
        // 見本（-demo）は保存しない。
        let config = ModelConfiguration(isStoredInMemoryOnly: Mock.on)
        do {
            container = try ModelContainer(for: Schema(Schema1.models), configurations: [config])
        } catch {
            fatalError("記録を開けませんでした: \(error)")
        }
        if Mock.on { Mock.fill(container.mainContext) }
    }

    var body: some Scene {
        WindowGroup {
            Home().tint(Ink.moon)
        }
        .modelContainer(container)
    }
}

struct Home: View {
    @Environment(\.scenePhase) private var phase
    @Query(sort: \Glider.order) private var all: [Glider]
    @State private var tab = Mock.tab
    @State private var ad = NightAd()
    var beat = Beat()

    var body: some View {
        let _ = beat.marks
        Group {
            if all.isEmpty {
                Welcome()
            } else {
                // バナーはタブごと（TabView の外に置くと、iOS 26 のタブバーに重なる）。
                TabView(selection: $tab) {
                    WithNightAd(ad: ad) { TonightView() }
                        .tabItem { Label("こんや", systemImage: "moon.stars") }.tag(0)
                    WithNightAd(ad: ad) { WeightView() }
                        .tabItem { Label("体重", systemImage: "scalemass") }.tag(1)
                    WithNightAd(ad: ad) { DietView() }
                        .tabItem { Label("ごはん", systemImage: "carrot") }.tag(2)
                    WithNightAd(ad: ad) { NightView() }
                        .tabItem { Label("ようす", systemImage: "pawprint") }.tag(3)
                    WithNightAd(ad: ad) { SettingsView() }
                        .tabItem { Label("設定", systemImage: "gearshape") }.tag(4)
                }
                .task { await ad.prepare() }
            }
        }
        .onChange(of: phase) { _, p in if p != .active { Task { await SupperBell.plan(all) } } }
        .onChange(of: beat.marks) { _, _ in Task { await SupperBell.plan(all) } }
    }
}

/// いま見ている1匹（UserDefaults に ident の文字列）。
enum Chosen {
    static let key = "chosen.glider"

    static func of(_ all: [Glider], _ id: String) -> Glider? {
        all.first { $0.ident.uuidString == id } ?? all.first
    }
}

/// 子の記録の増減で描き直すための合図。
struct Beat: DynamicProperty {
    @Query private var a: [WeighIn]
    @Query private var b: [Plate]
    @Query private var c: [RoomTemp]
    @Query private var d: [NightLog]
    @Query private var e: [Cuddle]
    @Query private var f: [Glider]

    var marks: [Int] { [a.count, b.count, c.count, d.count, e.count, f.count] }
}

/// 夜ごはんのお知らせ：その日まだごはんを記録していなければ、決めた時刻に1回。
enum SupperBell {
    static let onKey = "supper.on"
    static let minuteKey = "supper.minute"
    static let fallback = 20 * 60 + 30
    private static let id = "yorumomo.supper"

    static var minute: Int { (UserDefaults.standard.object(forKey: minuteKey) as? Int) ?? fallback }

    @MainActor
    static func plan(_ all: [Glider], now: Date = Date()) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        guard !Mock.on, !all.isEmpty, UserDefaults.standard.bool(forKey: onKey) else { return }
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }
        let m = minute
        let fedToday = all.allSatisfy { g in g.dishes.contains { When.same($0.at, now) } }
        var fire = Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: now)!
        if fedToday || fire <= now { fire = When.add(1, fire) }
        let content = UNMutableNotificationContent()
        content.title = "夜ごはんの時間です"
        content.body = all.count == 1 ? "\(all[0].name)が起きてくるころ。カルシウムもひとふり。" : "みんなが起きてくるころ。カルシウムもひとふり。"
        content.sound = .default
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
        try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
    }

    static func ask() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }
}
