import SwiftData
import SwiftUI
import UserNotifications

@main
struct ShizukuMushiApp: App {
    private let container: ModelContainer

    init() {
        // 見本（-demo）はメモリの中だけ。
        let config = ModelConfiguration(isStoredInMemoryOnly: Showcase.active)
        do {
            container = try ModelContainer(for: Schema(ModelList.all), configurations: [config])
        } catch {
            fatalError("記録を開けませんでした: \(error)")
        }
        if Showcase.active { Showcase.populate(container.mainContext) }
    }

    var body: some Scene {
        WindowGroup {
            Frame().tint(Leaf.green)
        }
        .modelContainer(container)
    }
}

struct Frame: View {
    @Query(sort: \Chameleon.position) private var all: [Chameleon]
    @State private var tab = Showcase.firstTab
    @State private var ads = AdBranch()

    var body: some View {
        if all.isEmpty {
            Intro()
        } else {
            // バナーはタブごとに付ける（TabView の外に置くと iOS 26 のタブバーに重なる）。
            TabView(selection: $tab) {
                TodayScreen().adTwig(ads)
                    .tabItem { Label("きょう", systemImage: "sun.max") }.tag(0)
                WaterScreen().adTwig(ads)
                    .tabItem { Label("しずく", systemImage: "drop") }.tag(1)
                FoodScreen().adTwig(ads)
                    .tabItem { Label("ごはん", systemImage: "ant") }.tag(2)
                BodyScreen().adTwig(ads)
                    .tabItem { Label("からだ", systemImage: "heart.text.square") }.tag(3)
                SetupScreen().adTwig(ads)
                    .tabItem { Label("設定", systemImage: "gearshape") }.tag(4)
            }
            .task { await ads.begin() }
        }
    }
}

/// いま見ている1匹（UserDefaults に uid を持つ）。
enum Selected {
    static let key = "selected.chameleon"

    static func find(_ all: [Chameleon], _ id: String) -> Chameleon? {
        all.first { $0.uid.uuidString == id } ?? all.first
    }
}

/// 子の記録の増減で描き直すための見張り（親の配列の変化は SwiftUI に届かないことがある）。
struct Refresh: DynamicProperty {
    @Query private var m: [Mist]
    @Query private var f: [Feeding]
    @Query private var c: [BodyCheck]
    @Query private var w: [WeightLog]
    @Query private var t: [CageTemp]

    var token: [Int] { [m.count, f.count, c.count, w.count, t.count] }
}

/// 霧吹きの時刻のお知らせ（毎日、決めた時刻にくり返し）。
enum MistAlarm {
    static let onKey = "mistalarm.on"
    static let timesKey = "mistalarm.times"
    static let defaultTimes = [8 * 60, 13 * 60, 18 * 60]
    private static let prefix = "shizukumushi.mist."

    static var times: [Int] {
        let s = UserDefaults.standard.string(forKey: timesKey) ?? ""
        let v = s.split(separator: ",").compactMap { Int($0) }
        return v.isEmpty ? defaultTimes : v
    }

    static func save(_ t: [Int]) {
        UserDefaults.standard.set(t.sorted().map(String.init).joined(separator: ","), forKey: timesKey)
    }

    static func apply() async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        guard !Showcase.active, UserDefaults.standard.bool(forKey: onKey) else { return }
        let st = await center.notificationSettings().authorizationStatus
        guard st == .authorized || st == .provisional else { return }
        for m in times {
            let c = UNMutableNotificationContent()
            c.title = "霧吹きの時間です"
            c.body = "葉にしずくがつくまで。飲むのを見たら記録しておきましょう。"
            c.sound = .default
            let trig = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: m / 60, minute: m % 60), repeats: true)
            try? await center.add(UNNotificationRequest(identifier: prefix + "\(m)", content: c, trigger: trig))
        }
    }

    static func ask() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }
}
