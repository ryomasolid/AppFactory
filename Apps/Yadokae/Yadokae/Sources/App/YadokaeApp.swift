import SwiftData
import SwiftUI
import UserNotifications

@main
struct YadokaeApp: App {
    private let container: ModelContainer

    init() {
        // 見本（-demo）は保存しない。
        let config = ModelConfiguration(isStoredInMemoryOnly: Showcase.on)
        do {
            container = try ModelContainer(for: Schema(Models.all), configurations: [config])
        } catch {
            fatalError("記録を開けませんでした: \(error)")
        }
        if Showcase.on { Showcase.build(container.mainContext) }
    }

    var body: some Scene {
        WindowGroup {
            Frame().tint(Palette.sea)
        }
        .modelContainer(container)
    }
}

struct Frame: View {
    @Environment(\.scenePhase) private var phase
    @Query(sort: \Habitat.rank) private var homes: [Habitat]
    @State private var tab = Showcase.tab
    @State private var ads = AdTide()
    var pulse = Pulse()

    var body: some View {
        let _ = pulse.sum
        Group {
            if homes.isEmpty {
                FirstRun()
            } else {
                // バナーはタブごとに付ける（TabView の外に置くと iOS 26 のタブバーに重なる）。
                TabView(selection: $tab) {
                    CaseView().shoreBanner(ads)
                        .tabItem { Label("きょう", systemImage: "house") }.tag(0)
                    ClimateView().shoreBanner(ads)
                        .tabItem { Label("湿度", systemImage: "humidity") }.tag(1)
                    MoltView().shoreBanner(ads)
                        .tabItem { Label("脱皮", systemImage: "arrow.down.to.line.compact") }.tag(2)
                    FoodLogView().shoreBanner(ads)
                        .tabItem { Label("ごはん", systemImage: "leaf") }.tag(3)
                    SetupView().shoreBanner(ads)
                        .tabItem { Label("設定", systemImage: "gearshape") }.tag(4)
                }
                .task { await ads.begin() }
            }
        }
        .onChange(of: phase) { _, p in if p != .active { Task { await DishBell.plan(homes) } } }
        .onChange(of: pulse.sum) { _, _ in Task { await DishBell.plan(homes) } }
    }
}

/// いま見ているケース（UserDefaults に key の文字列）。
enum Current {
    static let key = "current.habitat"

    static func of(_ all: [Habitat], _ id: String) -> Habitat? {
        all.first { $0.key.uuidString == id } ?? all.first
    }
}

/// 子の記録の増減で描き直すための合図。
struct Pulse: DynamicProperty {
    @Query private var a: [AirLog]
    @Query private var b: [DishLog]
    @Query private var c: [SnackLog]
    @Query private var d: [DigLog]
    @Query private var e: [ShellLog]
    @Query private var f: [PeekLog]
    @Query private var g: [Yado]
    @Query private var h: [Habitat]

    var sum: [Int] { [a.count, b.count, c.count, d.count, e.count, f.count, g.count, h.count, d.filter { $0.up != nil }.count] }
}

/// 水皿のお知らせ：ケースごとに、まだかえていない日の決めた時刻に1回。
enum DishBell {
    static let onKey = "bell.on"
    static let minuteKey = "bell.minute"
    static let fallback = 20 * 60
    private static let prefix = "yadokae.dish."

    static var minute: Int { (UserDefaults.standard.object(forKey: minuteKey) as? Int) ?? fallback }

    @MainActor
    static func plan(_ homes: [Habitat], now: Date = Date()) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        guard !Showcase.on, UserDefaults.standard.bool(forKey: onKey) else { return }
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }
        let m = minute
        for h in homes {
            let doneToday = h.dishMarks.contains { Days.same($0.at, now) }
            var fire = Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: now)!
            if doneToday || fire <= now { fire = Days.plus(1, fire) }
            let content = UNMutableNotificationContent()
            content.title = "\(h.title)の水皿をかえる時間です"
            content.body = "真水と海水、どちらも新しく。ついでに湿度計も見てあげて。"
            content.sound = .default
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            try? await center.add(UNNotificationRequest(identifier: prefix + h.key.uuidString, content: content,
                                                        trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
        }
    }

    static func ask() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }
}
