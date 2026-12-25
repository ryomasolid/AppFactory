import SwiftData
import SwiftUI
import UserNotifications

@main
struct EraFusaApp: App {
    private let container: ModelContainer

    init() {
        // 見本（-demo）は保存しない。
        let config = ModelConfiguration(isStoredInMemoryOnly: Demo.on)
        do {
            container = try ModelContainer(for: Schema(Schema1.models), configurations: [config])
        } catch {
            fatalError("記録を開けませんでした: \(error)")
        }
        if Demo.on { Demo.load(container.mainContext) }
    }

    var body: some Scene {
        WindowGroup {
            Shell().tint(Tone.pond)
        }
        .modelContainer(container)
    }
}

struct Shell: View {
    @Environment(\.scenePhase) private var phase
    @Query(sort: \Upa.position) private var all: [Upa]
    @State private var tab = Demo.firstTab
    @State private var ads = PondAds()
    var tick = Tick()

    var body: some View {
        let _ = tick.value
        Group {
            if all.isEmpty {
                Hello()
            } else {
                // バナーはタブごとに付ける（TabView の外に置くと iOS 26 のタブバーに重なる）。
                TabView(selection: $tab) {
                    HomeView().pondBanner(ads)
                        .tabItem { Label("きょう", systemImage: "sun.max") }.tag(0)
                    TempView().pondBanner(ads)
                        .tabItem { Label("水温", systemImage: "thermometer.snowflake") }.tag(1)
                    FoodView().pondBanner(ads)
                        .tabItem { Label("ごはん", systemImage: "fork.knife") }.tag(2)
                    BodyView().pondBanner(ads)
                        .tabItem { Label("エラ・体", systemImage: "waveform.path.ecg") }.tag(3)
                    PrefsView().pondBanner(ads)
                        .tabItem { Label("設定", systemImage: "slider.horizontal.3") }.tag(4)
                }
                .task { await ads.begin() }
            }
        }
        .onChange(of: phase) { _, p in if p != .active { Task { await FeedAlarm.plan(all) } } }
        .onChange(of: tick.value) { _, _ in Task { await FeedAlarm.plan(all) } }
    }
}

/// いま見ている1匹（UserDefaults に uid の文字列）。
enum Pick {
    static let key = "pick.upa"

    static func of(_ all: [Upa], _ id: String) -> Upa? {
        all.first { $0.uid.uuidString == id } ?? all.first
    }
}

/// 子の記録が増えた・減ったときに描き直すための合図。
struct Tick: DynamicProperty {
    @Query private var a: [Reading]
    @Query private var b: [Feeding]
    @Query private var c: [Refill]
    @Query private var d: [Scoop]
    @Query private var e: [GillCheck]
    @Query private var f: [Measure]
    @Query private var g: [Upa]

    var value: [Int] { [a.count, b.count, c.count, d.count, e.count, f.count, g.count] }
}

/// ごはんの日のお知らせ：1匹ずつ、次のごはんの日の決めた時刻に1回。
enum FeedAlarm {
    static let onKey = "alarm.on"
    static let minuteKey = "alarm.minute"
    static let standard = 19 * 60
    private static let prefix = "erafusa.feed."

    static var minute: Int {
        (UserDefaults.standard.object(forKey: minuteKey) as? Int) ?? standard
    }

    @MainActor
    static func plan(_ all: [Upa], now: Date = Date()) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        guard !Demo.on, UserDefaults.standard.bool(forKey: onKey) else { return }
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }
        let m = minute
        func at(_ d: Date) -> Date { Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: d)! }
        for u in all {
            var fire = at(Meals.next(u.feedPoints, stage: u.stage, now: now))
            if fire <= now { fire = at(Day.shift(1, Day.top(now))) }
            let content = UNMutableNotificationContent()
            content.title = "\(u.name)のごはんの日です"
            content.body = "\(u.stage.label)（\(Show.cm(u.length))）は\(u.stage.every == 1 ? "毎日" : "\(u.stage.every)日に1回")が目安。食べ残しはスポイトで取ってあげて。"
            content.sound = .default
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let req = UNNotificationRequest(identifier: prefix + u.uid.uuidString, content: content,
                                            trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
            try? await center.add(req)
        }
    }

    static func allow() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }
}
