import SwiftData
import SwiftUI

@main
struct HariNukuApp: App {
    @Environment(\.scenePhase) private var scene
    private let container: ModelContainer

    init() {
        // 見本（-sample）はメモリだけに置き、本物の記録には触れない。
        let config = ModelConfiguration(isStoredInMemoryOnly: Sample.isOn)
        do {
            container = try ModelContainer(for: Schema(Store.models), configurations: [config])
        } catch {
            fatalError("データを開けませんでした: \(error)")
        }
        if Sample.isOn { Sample.fill(container.mainContext) }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .tint(Palette.acorn)
        }
        .modelContainer(container)
        .onChange(of: scene) { _, now in
            guard now != .inactive else { return }
            let ctx = container.mainContext
            Task { await Alarms.reschedule(ctx) }
        }
    }
}

struct RootView: View {
    @Query(sort: \Hedgehog.position) private var hogs: [Hedgehog]
    @State private var tab = Sample.startTab
    @State private var gate = BannerGate()

    var body: some View {
        if hogs.isEmpty {
            WelcomeView()
        } else {
            // バナーはタブごとに付ける（TabView の外に置くと iOS 26 のタブバーと重なる）。
            TabView(selection: $tab) {
                TodayView().bannerStrip(gate)
                    .tabItem { Label("きょう", systemImage: "sun.max") }.tag(0)
                RoomView().bannerStrip(gate)
                    .tabItem { Label("温度", systemImage: "thermometer.medium") }.tag(1)
                BodyView().bannerStrip(gate)
                    .tabItem { Label("体重・ごはん", systemImage: "scalemass") }.tag(2)
                CareView().bannerStrip(gate)
                    .tabItem { Label("お世話", systemImage: "checklist") }.tag(3)
                SettingsView().bannerStrip(gate)
                    .tabItem { Label("設定", systemImage: "gearshape") }.tag(4)
            }
            .task { await gate.start() }
        }
    }
}

/// いま表示しているハリネズミ（設定に覚えておく）。
enum Current {
    static let key = "current.hog"

    static func pick(_ hogs: [Hedgehog], _ saved: String) -> Hedgehog? {
        hogs.first { $0.uid.uuidString == saved } ?? hogs.first
    }
}
