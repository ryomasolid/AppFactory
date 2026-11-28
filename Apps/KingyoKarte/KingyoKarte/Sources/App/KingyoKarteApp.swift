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

    var body: some View {
        if fish.isEmpty {
            Hello()
        } else {
            TabView(selection: $tab) {
                TodayView()
                    .tabItem { Label("きょう", systemImage: "drop") }.tag(0)
                CareListView()
                    .tabItem { Label("治療", systemImage: "cross.case") }.tag(1)
                FishListView()
                    .tabItem { Label("金魚・水槽", systemImage: "fish") }.tag(2)
                CalcView()
                    .tabItem { Label("塩・薬の計算", systemImage: "function") }.tag(3)
                PrefsView()
                    .tabItem { Label("設定", systemImage: "gearshape") }.tag(4)
            }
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
