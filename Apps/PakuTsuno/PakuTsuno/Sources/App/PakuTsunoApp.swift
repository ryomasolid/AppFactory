import SwiftData
import SwiftUI
import UserNotifications

@main
struct PakuTsunoApp: App {
    private let container: ModelContainer

    init() {
        // 見本（-demo）は保存しない。
        let config = ModelConfiguration(isStoredInMemoryOnly: Sampler.on)
        do {
            container = try ModelContainer(for: Schema(Catalog.types), configurations: [config])
        } catch {
            fatalError("記録を開けませんでした: \(error)")
        }
        if Sampler.on { Sampler.seed(container.mainContext) }
    }

    var body: some Scene {
        WindowGroup {
            Main().tint(Swatch.leaf)
        }
        .modelContainer(container)
    }
}

struct Main: View {
    @Environment(\.scenePhase) private var phase
    @Query(sort: \Frog.slot) private var frogs: [Frog]
    @State private var tab = Sampler.tab
    @State private var ads = AdKeeper()
    var watch = Watch()

    var body: some View {
        let _ = watch.counts
        Group {
            if frogs.isEmpty {
                Intro()
            } else {
                // バナーはタブごとに付ける（TabView の外に置くと iOS 26 のタブバーに重なる）。
                TabView(selection: $tab) {
                    TodayScreen().lilyPadAd(ads)
                        .tabItem { Label("きょう", systemImage: "calendar.day.timeline.left") }.tag(0)
                    WeightScreen().lilyPadAd(ads)
                        .tabItem { Label("体重", systemImage: "scalemass") }.tag(1)
                    MealScreen().lilyPadAd(ads)
                        .tabItem { Label("ごはん", systemImage: "fork.knife.circle") }.tag(2)
                    HomeScreen().lilyPadAd(ads)
                        .tabItem { Label("床・温度", systemImage: "thermometer.sun") }.tag(3)
                    OptionsScreen().lilyPadAd(ads)
                        .tabItem { Label("設定", systemImage: "gearshape") }.tag(4)
                }
                .task { await ads.begin() }
            }
        }
        .onChange(of: phase) { _, p in if p != .active { Task { await MealBell.plan(frogs) } } }
        .onChange(of: watch.counts) { _, _ in Task { await MealBell.plan(frogs) } }
    }
}

/// いま見ている1匹（UserDefaults に tag の文字列）。
enum Focus {
    static let key = "focus.frog"

    static func of(_ all: [Frog], _ id: String) -> Frog? {
        all.first { $0.tag.uuidString == id } ?? all.first
    }
}

/// 子の記録が変わったときに描き直すための合図。
struct Watch: DynamicProperty {
    @Query private var a: [MealRec]
    @Query private var b: [WeighRec]
    @Query private var c: [WetRec]
    @Query private var d: [HeatRec]
    @Query private var e: [ShedRec]
    @Query private var f: [NapRec]
    @Query private var g: [Frog]

    var counts: [Int] { [a.count, b.count, c.count, d.count, e.count, f.count, g.count, f.filter { $0.to != nil }.count] }
}

/// ごはんの日のお知らせ：1匹ずつ、次のごはんの日の決めた時刻に1回（休眠中は送らない）。
enum MealBell {
    static let onKey = "mealbell.on"
    static let minuteKey = "mealbell.minute"
    static let fallback = 21 * 60
    private static let prefix = "pakutsuno.meal."

    static var minute: Int { (UserDefaults.standard.object(forKey: minuteKey) as? Int) ?? fallback }

    @MainActor
    static func plan(_ frogs: [Frog], now: Date = Date()) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        guard !Sampler.on, UserDefaults.standard.bool(forKey: onKey) else { return }
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }
        let m = minute
        for f in frogs where f.openNap == nil {
            let day = Feeding.next(f.bites, phase: f.phase, now: now)
            var fire = Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: day)!
            if fire <= now { fire = Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: Cal.move(1, Cal.dawn(now)))! }
            let content = UNMutableNotificationContent()
            content.title = "\(f.name)のごはんの日です"
            content.body = "\(f.phase.label)は\(f.phase.every)日に1回が目安。温度が 25℃ 前後あるかも見てあげて。"
            content.sound = .default
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            try? await center.add(UNNotificationRequest(identifier: prefix + f.tag.uuidString, content: content,
                                                        trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
        }
    }

    static func request() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }
}
