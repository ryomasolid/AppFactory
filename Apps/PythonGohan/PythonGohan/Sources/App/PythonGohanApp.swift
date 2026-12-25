import SwiftData
import SwiftUI

@main
struct PythonGohanApp: App {
    @Environment(\.scenePhase) private var phase
    private let container: ModelContainer

    init() {
        // 見本（-demo）はメモリの中だけ。本物の記録には触れない。
        let config = ModelConfiguration(isStoredInMemoryOnly: Demo.isOn)
        do {
            container = try ModelContainer(for: Schema(Schema1.all), configurations: [config])
        } catch {
            fatalError("記録を開けませんでした: \(error)")
        }
        if Demo.isOn { Demo.load(into: container.mainContext) }
    }

    var body: some Scene {
        WindowGroup {
            Home().tint(Theme.caramel)
        }
        .modelContainer(container)
        .onChange(of: phase) { _, p in
            guard p != .inactive else { return }
            let ctx = container.mainContext
            Task { await Reminders.rebuild(ctx) }
        }
    }
}

struct Home: View {
    @Query(sort: \Snake.order) private var snakes: [Snake]
    @State private var tab = Demo.firstTab
    @State private var ads = AdPermit()

    var body: some View {
        if snakes.isEmpty {
            FirstRun()
        } else {
            // バナーはタブごとに付ける（TabView の外に置くと iOS 26 のタブバーに重なる）。
            TabView(selection: $tab) {
                TodayScreen().adLedge(ads)
                    .tabItem { Label("きょう", systemImage: "sun.max") }.tag(0)
                MealsScreen().adLedge(ads)
                    .tabItem { Label("ごはん", systemImage: "fork.knife") }.tag(1)
                MoltScreen().adLedge(ads)
                    .tabItem { Label("脱皮", systemImage: "sparkles") }.tag(2)
                BodyScreen().adLedge(ads)
                    .tabItem { Label("体重・温度", systemImage: "scalemass") }.tag(3)
                SettingsScreen().adLedge(ads)
                    .tabItem { Label("設定", systemImage: "gearshape") }.tag(4)
            }
            .task { await ads.begin() }
        }
    }
}
