import StoreKit
import SwiftUI

@main
struct HeraCafeApp: App {
    @State private var keeper = Keeper.standard()

    var body: some Scene {
        WindowGroup { Front().environment(keeper).tint(Bean.mint).fontDesign(.rounded) }
    }
}

struct Front: View {
    @Environment(Keeper.self) private var keeper
    @Environment(\.scenePhase) private var phase
    @Environment(\.requestReview) private var requestReview
    @AppStorage("review.asked") private var asked = false
    @State private var tab = Tasting.tab
    @State private var unit: String?

    var body: some View {
        @Bindable var keeper = keeper
        Group {
            if keeper.book.stairs == nil {
                StartView()
            } else {
                TabView(selection: $tab) {
                    OnCoaster(unit: unit) { CupView(goStairs: { tab = 1 }) }.tabItem { Label("きょう", systemImage: "mug") }.tag(0)
                    OnCoaster(unit: unit) { StairsView() }.tabItem { Label("階段", systemImage: "stairs") }.tag(1)
                    OnCoaster(unit: unit) { HistoryView() }.tabItem { Label("これまで", systemImage: "chart.bar.xaxis") }.tag(2)
                    OnCoaster(unit: unit) { OptionsView() }.tabItem { Label("設定", systemImage: "slider.horizontal.3") }.tag(3)
                }
                .task { if unit == nil { unit = await Barista.prepare() } }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in keeper.today = DayNo.of(Date()) }
        .onChange(of: phase) { _, p in
            keeper.today = DayNo.of(Date())
            guard !Tasting.on, p != .inactive else { return }
            if p == .background { Task { await keeper.ring() } }
            if p == .active, !asked, Set(keeper.book.sips.map(\.day)).count >= 8 {
                asked = true
                requestReview()
            }
        }
        .alert("記録の保存でつまずきました", isPresented: $keeper.trouble) { Button("OK") {} } message: {
            Text("iPhone の空き容量を確かめてください。読めなかった記録は消さずに残してあります。つづくときは、設定のサポートからご連絡ください。")
        }
    }
}
