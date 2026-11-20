import SwiftData
import SwiftUI

@main
struct UsaMoguApp: App {
    @Environment(\.scenePhase) private var phase
    private let container: ModelContainer

    init() {
        // 見本（-sample）は実際の記録にふれないよう、メモリだけで動かす。
        let config = ModelConfiguration(isStoredInMemoryOnly: Demo.isOn)
        do {
            container = try ModelContainer(for: Schema(Store1.models), configurations: [config])
        } catch {
            fatalError("記録を開けませんでした: \(error)")
        }
        if Demo.isOn { Demo.load(into: container.mainContext) }
    }

    var body: some Scene {
        WindowGroup {
            HomeTabs()
                .tint(Tone.carrot)
        }
        .modelContainer(container)
        .onChange(of: phase) { _, now in
            guard now == .background || now == .active else { return }
            let context = container.mainContext
            Task { await Nudges.reschedule(context) }
        }
    }
}

struct HomeTabs: View {
    @Query(sort: \Bunny.order) private var bunnies: [Bunny]
    @State private var tab = Demo.firstTab
    @State private var ads = AdConsent()

    var body: some View {
        if bunnies.isEmpty {
            FirstRunScreen()
        } else {
            // バナーはタブの中に置く（外に置くと iOS 26 の浮いたタブバーと重なる）。
            TabView(selection: $tab) {
                TummyScreen().withBanner(ads)
                    .tabItem { Label("おなか", systemImage: "carrot") }.tag(0)
                WeightScreen().withBanner(ads)
                    .tabItem { Label("体重", systemImage: "scalemass") }.tag(1)
                GroomScreen().withBanner(ads)
                    .tabItem { Label("お手入れ", systemImage: "comb") }.tag(2)
                PrefsScreen().withBanner(ads)
                    .tabItem { Label("設定", systemImage: "gearshape") }.tag(3)
            }
            .task { await ads.start() }
        }
    }
}

/// いま見ているうさぎ（何羽もいるとき）。
enum Current {
    static let key = "current.bunny"

    static func bunny(in list: [Bunny], id: String) -> Bunny? {
        list.first { $0.key.uuidString == id } ?? list.first
    }
}
