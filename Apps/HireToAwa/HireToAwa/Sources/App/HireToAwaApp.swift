import SwiftData
import SwiftUI
import UserNotifications

@main
struct HireToAwaApp: App {
    private let container: ModelContainer

    init() {
        // 見本（-demo）は保存しない。
        let config = ModelConfiguration(isStoredInMemoryOnly: Sample.on)
        do {
            container = try ModelContainer(for: Schema(Store.models), configurations: [config])
        } catch {
            fatalError("記録を開けませんでした: \(error)")
        }
        if Sample.on { Sample.fill(container.mainContext) }
    }

    var body: some Scene {
        WindowGroup {
            Root().tint(Pond.water)
        }
        .modelContainer(container)
    }
}

struct Root: View {
    @Environment(\.scenePhase) private var phase
    @Query(sort: \Betta.order) private var all: [Betta]
    @State private var tab = Sample.startTab
    @State private var ads = AdSluice()
    var redraw = Redraw()

    var body: some View {
        let _ = redraw.stamp
        Group {
            if all.isEmpty {
                Welcome()
            } else {
                // バナーはタブごとに付ける（TabView の外に置くと iOS 26 のタブバーに重なる）。
                TabView(selection: $tab) {
                    TodayView().bannerDock(ads)
                        .tabItem { Label("きょう", systemImage: "drop.circle") }.tag(0)
                    WaterView().bannerDock(ads)
                        .tabItem { Label("みず", systemImage: "thermometer.medium") }.tag(1)
                    MealView().bannerDock(ads)
                        .tabItem { Label("ごはん", systemImage: "circle.grid.2x2") }.tag(2)
                    FinView().bannerDock(ads)
                        .tabItem { Label("ひれ", systemImage: "fish") }.tag(3)
                    SettingsView().bannerDock(ads)
                        .tabItem { Label("設定", systemImage: "gearshape") }.tag(4)
                }
                .task { await ads.begin() }
            }
        }
        .onChange(of: phase) { _, p in if p != .active { Task { await ChangeReminder.apply(all) } } }
        .onChange(of: redraw.stamp) { _, _ in Task { await ChangeReminder.apply(all) } }
    }
}

/// いま見ている1匹（UserDefaults に uid の文字列）。
enum Focus {
    static let key = "focus.betta"

    static func pick(_ all: [Betta], _ id: String) -> Betta? {
        all.first { $0.uid.uuidString == id } ?? all.first
    }
}

/// 子の記録の増減で描き直す（親の配列だけでは変化が届かないことがある）。
struct Redraw: DynamicProperty {
    @Query private var c: [WaterChange]
    @Query private var h: [HeatLog]
    @Query private var m: [Meal]
    @Query private var l: [Look]
    @Query private var f: [FlareLog]
    @Query private var n: [NestLog]
    @Query private var b: [Betta]

    var stamp: [Int] { [c.count, h.count, m.count, l.count, f.count, n.count, b.count] }
}

/// 水換えの日のお知らせ：1匹ずつ、次の水換えの日の決めた時刻に1回。
enum ChangeReminder {
    static let onKey = "reminder.on"
    static let minuteKey = "reminder.minute"
    static let fallback = 9 * 60
    private static let prefix = "hiretoawa.change."

    static var minute: Int {
        let v = UserDefaults.standard.object(forKey: minuteKey) as? Int
        return v ?? fallback
    }

    @MainActor
    static func apply(_ all: [Betta], now: Date = Date()) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        guard !Sample.on, UserDefaults.standard.bool(forKey: onKey) else { return }
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }
        let m = minute
        for b in all {
            var day = Exchange.due(b.changeNotes, liters: b.liters, now: now)
            var fire = Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: day)!
            if fire <= now {
                day = Cal.add(1, Cal.start(now))
                fire = Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: day)!
            }
            let content = UNMutableNotificationContent()
            content.title = "\(b.name)の水換えの日です"
            content.body = "\(Fmt.liters(b.liters))の容器は\(Exchange.interval(liters: b.liters))日ごとが目安。水温を合わせて、カルキ抜きも忘れずに。"
            content.sound = .default
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let req = UNNotificationRequest(identifier: prefix + b.uid.uuidString, content: content,
                                            trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
            try? await center.add(req)
        }
    }

    static func ask() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }
}
