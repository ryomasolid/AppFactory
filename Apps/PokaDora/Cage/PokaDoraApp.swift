import SwiftData
import SwiftUI

@main
struct PokaDoraApp: App {
    private let container: ModelContainer
    private let args = ProcessInfo.processInfo.arguments

    init() {
        let demo = args.contains("-showcase")
        do {
            container = try ModelContainer(for: Dragon.self, Day.self, configurations: ModelConfiguration(isStoredInMemoryOnly: demo))
        } catch {
            fatalError("記録をひらけません: \(error)")
        }
        if demo { Showcase.fill(container.mainContext, cold: args.contains("-coldrock")) }
    }

    var body: some Scene {
        WindowGroup {
            Gate(start: args.firstIndex(of: "-spot").flatMap { args.indices.contains($0 + 1) ? Spot(rawValue: args[$0 + 1]) : nil } ?? .sun)
                .tint(Desert.clay).fontDesign(.rounded).foregroundStyle(Desert.ink)
        }
        .modelContainer(container)
    }
}

enum Spot: String, Hashable { case sun, diary, meal, body }

/// 1匹もいなければ「はじめまして」、いればタブ。
struct Gate: View {
    @State var start: Spot
    @Query(sort: \Dragon.joined) private var dragons: [Dragon]
    @AppStorage("chosen") private var chosen = ""
    @State private var welcoming = false

    var body: some View {
        if let d = dragons.first(where: { $0.uid.uuidString == chosen }) ?? dragons.first {
            TabView(selection: $start) {
                SunScreen(dragon: d).tabItem { Label("ひなた", systemImage: "sun.max.fill") }.tag(Spot.sun)
                DiaryScreen(dragon: d).tabItem { Label("日記", systemImage: "book.closed.fill") }.tag(Spot.diary)
                MealScreen(dragon: d).tabItem { Label("ごはん", systemImage: "leaf.fill") }.tag(Spot.meal)
                BodyScreen(dragon: d).tabItem { Label("からだ", systemImage: "chart.xyaxis.line") }.tag(Spot.body)
            }
        } else {
            VStack(spacing: 22) {
                Spacer()
                Terrarium(morph: .normal, mood: .calm, hot: 40).frame(height: 300).clipShape(RoundedRectangle(cornerRadius: 36)).padding(.horizontal, 20)
                Text("ぽかドラ").font(.system(size: 46, weight: .black))
                Text("フトアゴヒゲトカゲの\nひなたぼっこ帳").multilineTextAlignment(.center).font(.title3.weight(.semibold)).foregroundStyle(Desert.faint)
                Spacer()
                Button("フトアゴを迎える") { welcoming = true }.buttonStyle(ClayButton()).accessibilityIdentifier("welcome").padding(.horizontal, 24).padding(.bottom, 28)
            }
            .frame(maxWidth: .infinity).background(Desert.sand)
            .sheet(isPresented: $welcoming) { DragonSheet(dragon: nil) }
        }
    }
}
