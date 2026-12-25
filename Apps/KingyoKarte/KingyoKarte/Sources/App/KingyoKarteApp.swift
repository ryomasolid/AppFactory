import SwiftData
import SwiftUI

@main
struct KingyoKarteApp: App {
    @Environment(\.scenePhase) private var phase
    private let container: ModelContainer

    init() {
        // 見本（-demo）はメモリだけに入れる。
        let config = ModelConfiguration(isStoredInMemoryOnly: Demo.on)
        do {
            container = try ModelContainer(for: Schema(Schema1.models), configurations: [config])
        } catch {
            fatalError("記録を開けませんでした: \(error)")
        }
        if Demo.on { Demo.seed(container.mainContext) }
    }

    var body: some Scene {
        WindowGroup {
            Shell().tint(Ink.koi)
        }
        .modelContainer(container)
        .onChange(of: phase) { _, p in
            guard p == .active || p == .background else { return }
            let ctx = container.mainContext
            Task { await Nudge.refresh(ctx) }
        }
    }
}

struct Shell: View {
    @Query(sort: \Goldfish.rank) private var fish: [Goldfish]
    @State private var tab = Demo.tab
    @State private var ads = AdClerk()

    var body: some View {
        if fish.isEmpty {
            Hello()
        } else {
            // バナーはタブごとに付ける（TabView の外に置くと iOS 26 のタブバーに重なる）。
            TabView(selection: $tab) {
                TodayView().adCounter(ads)
                    .tabItem { Label("きょう", systemImage: "drop") }.tag(0)
                CareListView().adCounter(ads)
                    .tabItem { Label("治療", systemImage: "cross.case") }.tag(1)
                FishListView().adCounter(ads)
                    .tabItem { Label("金魚・水槽", systemImage: "fish") }.tag(2)
                CalcView().adCounter(ads)
                    .tabItem { Label("塩・薬の計算", systemImage: "function") }.tag(3)
                PrefsView().adCounter(ads)
                    .tabItem { Label("設定", systemImage: "gearshape") }.tag(4)
            }
            .task { await ads.begin() }
        }
    }
}

/// 記録をふやしたり消したりしたとき、親の配列の変化だけでは描き直されないことがあるので、
/// 種類ごとの数を見て画面を描き直す。
struct Watch: DynamicProperty {
    @Query private var a: [Treatment]
    @Query private var b: [CareDay]
    @Query private var c: [SymptomNote]
    @Query private var d: [WaterChange]
    @Query private var e: [Goldfish]
    @Query private var f: [Tank]

    var tick: [Int] { [a.count, b.count, c.count, d.count, e.count, f.count] }
}
