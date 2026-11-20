import SwiftData
import SwiftUI

@main
struct BinKoyomiApp: App {
    @Environment(\.scenePhase) private var scene
    private let container: ModelContainer

    init() {
        // 見本（-sample）はメモリの中だけで動かし、本物の記録にさわらない。
        let config = ModelConfiguration(isStoredInMemoryOnly: Showcase.enabled)
        do {
            container = try ModelContainer(for: Schema(Catalog.models), configurations: [config])
        } catch {
            fatalError("記録を開けませんでした: \(error)")
        }
        if Showcase.enabled { Showcase.populate(container.mainContext) }
    }

    var body: some Scene {
        WindowGroup {
            MainTabs()
                .tint(Palette.bark)
        }
        .modelContainer(container)
        .onChange(of: scene) { _, s in
            guard s != .inactive else { return }
            let ctx = container.mainContext
            Task { await MorningPing.rebuild(ctx) }
        }
    }
}

struct MainTabs: View {
    @Query private var grubs: [Grub]
    @State private var selected = Showcase.tab
    @State private var ads = AdReadiness()

    var body: some View {
        if grubs.isEmpty {
            IntroScreen()
        } else {
            // バナーは各タブの中に置く（TabView の外だと iOS 26 のタブバーにかぶる）。
            TabView(selection: $selected) {
                PlanScreen().bottomBanner(ads)
                    .tabItem { Label("予定", systemImage: "calendar") }.tag(0)
                RosterScreen().bottomBanner(ads)
                    .tabItem { Label("個体", systemImage: "square.grid.2x2") }.tag(1)
                RoomScreen().bottomBanner(ads)
                    .tabItem { Label("温度", systemImage: "thermometer.medium") }.tag(2)
                SettingsTab().bottomBanner(ads)
                    .tabItem { Label("設定", systemImage: "gearshape") }.tag(3)
            }
            .task { await ads.begin() }
        }
    }
}
