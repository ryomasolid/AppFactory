import SwiftData
import SwiftUI

@main
struct BunTamaApp: App {
    @Environment(\.scenePhase) private var phase
    private let container: ModelContainer

    init() {
        // 見本（-demo）はメモリの中だけに入れる。
        let config = ModelConfiguration(isStoredInMemoryOnly: Sample.isOn)
        do {
            container = try ModelContainer(for: Schema(StoreV1.models), configurations: [config])
        } catch {
            fatalError("記録を開けませんでした: \(error)")
        }
        if Sample.isOn { Sample.fill(container.mainContext) }
    }

    var body: some Scene {
        WindowGroup {
            Root().tint(Palette.beak)
        }
        .modelContainer(container)
        .onChange(of: phase) { _, p in
            if p == .active { Task { await Bedtime.schedule() } }
        }
    }
}

struct Root: View {
    @Query(sort: \Bird.order) private var birds: [Bird]
    @State private var tab = Sample.startTab
    @State private var ads = PerchAds()

    var body: some View {
        if birds.isEmpty {
            Welcome()
        } else {
            // バナーはタブごとに付ける（TabView の外に置くと iOS 26 のタブバーに重なる）。
            TabView(selection: $tab) {
                TodayTab().perchBanner(ads)
                    .tabItem { Label("きょう", systemImage: "sun.horizon") }.tag(0)
                EggTab().perchBanner(ads)
                    .tabItem { Label("たまご", systemImage: "oval.portrait") }.tag(1)
                HeatTab().perchBanner(ads)
                    .tabItem { Label("発情・明るさ", systemImage: "heart.text.square") }.tag(2)
                BodyTab().perchBanner(ads)
                    .tabItem { Label("体重・換羽", systemImage: "scalemass") }.tag(3)
                SetupTab().perchBanner(ads)
                    .tabItem { Label("設定", systemImage: "gearshape") }.tag(4)
            }
            .task { await ads.begin() }
        }
    }
}

/// いま見ている1羽（2羽以上なら上で切りかえる）。
enum Current {
    static let key = "current.bird"

    static func pick(_ all: [Bird], _ id: String) -> Bird? {
        all.first { $0.uid.uuidString == id } ?? all.first
    }
}

/// ふだんの明るくする・暗くする時刻。
enum Schedule {
    static let onKey = "light.on"
    static let offKey = "light.off"

    static var plan: Daylight.Plan {
        let d = UserDefaults.standard
        return Daylight.Plan(on: d.object(forKey: onKey) as? Int ?? 7 * 60, off: d.object(forKey: offKey) as? Int ?? 19 * 60)
    }
}
