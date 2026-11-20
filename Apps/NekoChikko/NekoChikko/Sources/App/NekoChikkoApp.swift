import SwiftData
import SwiftUI

@main
struct NekoChikkoApp: App {
    @Environment(\.scenePhase) private var phase
    private let container: ModelContainer

    init() {
        // 見本はメモリ上だけ（本物の記録を書きかえない）。
        let config = ModelConfiguration(isStoredInMemoryOnly: Preview.on)
        do {
            container = try ModelContainer(for: Schema(Models.all), configurations: [config])
        } catch {
            fatalError("記録を開けませんでした: \(error)")
        }
        if Preview.on { Preview.stock(container.mainContext) }
    }

    var body: some Scene {
        WindowGroup {
            Shell()
                .tint(Look.rose)
        }
        .modelContainer(container)
        .onChange(of: phase) { _, p in
            guard p == .active || p == .background else { return }
            let ctx = container.mainContext
            Task { await Reminder.refresh(ctx) }
        }
    }
}

struct Shell: View {
    @Query(sort: \Cat.order) private var cats: [Cat]
    @State private var tab = Preview.tab
    @State private var ads = AdSwitch()

    var body: some View {
        if cats.isEmpty {
            Onboarding()
        } else {
            // バナーは各タブに置く（TabView の外だと iOS 26 の浮いたタブバーと重なる）。
            TabView(selection: $tab) {
                TodayView().adFooter(ads)
                    .tabItem { Label("きょう", systemImage: "drop") }.tag(0)
                HistoryView().adFooter(ads)
                    .tabItem { Label("記録", systemImage: "chart.bar") }.tag(1)
                BodyView().adFooter(ads)
                    .tabItem { Label("水・体重", systemImage: "scalemass") }.tag(2)
                PrefsView().adFooter(ads)
                    .tabItem { Label("設定", systemImage: "gearshape") }.tag(3)
            }
            .task { await ads.prepare() }
        }
    }
}

/// いま選んでいる猫。
enum Picked {
    static let key = "picked.cat"

    static func cat(_ cats: [Cat], _ id: String) -> Cat? {
        cats.first { $0.key.uuidString == id } ?? cats.first
    }
}
