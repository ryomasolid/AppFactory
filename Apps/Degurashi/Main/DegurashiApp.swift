import SwiftUI

@main
struct DegurashiApp: App {
    @StateObject private var binder = Demo.on ? Demo.binder() : Binder(root: URL.applicationSupportDirectory.appending(path: "degurashi"))

    var body: some Scene {
        WindowGroup {
            Group { if binder.degus.isEmpty { WelcomePage() } else { MainTabs() } }
                .environmentObject(binder)
                .tint(Wood.rust)
                .alert(binder.problem ?? "", isPresented: Binding(get: { binder.problem != nil }, set: { if !$0 { binder.problem = nil } })) { Button("OK") {} }
        }
    }
}

struct MainTabs: View {
    @State private var tab = Demo.on ? Demo.tab : "today"
    @StateObject private var pin = Pin()
    var body: some View {
        TabView(selection: $tab) {
            Noticeboard(pin) { TodayPage() }.tabItem { Label("きょう", systemImage: "sun.horizon.fill") }.tag("today")
            Noticeboard(pin) { JournalPage() }.tabItem { Label("日記帳", systemImage: "book.closed.fill") }.tag("journal")
            Noticeboard(pin) { HealthPage() }.tabItem { Label("歯と体重", systemImage: "mouth.fill") }.tag("health")
            Noticeboard(pin) { FoodPage() }.tabItem { Label("食べもの", systemImage: "leaf.fill") }.tag("food")
        }
        .task { await pin.stick() }
    }
}

struct WelcomePage: View {
    @State private var show = false
    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: -26) {
                DeguArt(coat: .blue, tooth: .orange).frame(width: 130, height: 150)
                DeguArt(coat: .agouti, tooth: .orange).frame(width: 180, height: 200).zIndex(1)
                DeguArt(coat: .sand, tooth: .orange).frame(width: 130, height: 150)
            }
            .frame(maxWidth: .infinity).padding(.top, 90).padding(.bottom, 16)
            .background(Wood.grass)
            VStack(alignment: .leading, spacing: 14) {
                Text("でぐらし").font(.system(size: 44, weight: .bold, design: .serif))
                Text("みんなでくらすデグーの、\n歯の色と毎日の日記帳。").font(.title3)
                Text("前歯のオレンジ色は、元気のしるし。\n1日1枚、ひとことと歯の色を残しましょう。").foregroundStyle(Wood.soft)
                Spacer()
                Button("デグーを登録する") { show = true }.buttonStyle(Plank()).accessibilityIdentifier("welcome")
            }
            .padding(26).frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(Wood.ink).background(Wood.paper).ignoresSafeArea(edges: .top)
        .sheet(isPresented: $show) { DeguForm(degu: nil) }
    }
}
