import SwiftData
import SwiftUI

@main
struct FerreBiyoriApp: App {
    private let shelf: ModelContainer

    init() {
        do {
            shelf = try ModelContainer(for: Schema(Shelf.types), configurations: ModelConfiguration(isStoredInMemoryOnly: Showcase.on))
        } catch {
            fatalError("日記を開けませんでした: \(error)")
        }
        if Showcase.on { Showcase.fill(shelf.mainContext) }
    }

    var body: some Scene {
        WindowGroup { Front().tint(Ink.plum) }
            .modelContainer(shelf)
    }
}

struct Front: View {
    @Environment(\.modelContext) private var ctx
    @Environment(\.scenePhase) private var phase
    @Query(sort: \Ferret.position) private var ferrets: [Ferret]
    @AppStorage("chosenFerret") private var chosen = ""
    @State private var tab = Showcase.tab
    @StateObject private var rope = HammockRope()

    private var current: Ferret? { ferrets.first { $0.id.uuidString == chosen } ?? ferrets.first }

    var body: some View {
        Group {
            if let f = current {
                TabView(selection: $tab) {
                    HomeScreen(ferret: f).modifier(Hammock()).tabItem { Label("ホーム", systemImage: "pawprint.fill") }.tag(0)
                    DiaryScreen(ferret: f).modifier(Hammock()).tabItem { Label("日記", systemImage: "book.closed.fill") }.tag(1)
                    BodyScreen(ferret: f).modifier(Hammock()).tabItem { Label("からだ", systemImage: "heart.text.square.fill") }.tag(2)
                    ChoreScreen(ferret: f).modifier(Hammock()).tabItem { Label("お世話", systemImage: "checklist") }.tag(3)
                }
                // 子を切りかえたら、各画面の @Query を作り直す。
                .id(f.id)
                .environmentObject(rope)
                .task { await rope.tie() }
            } else {
                Welcome()
            }
        }
        .onChange(of: phase) { _, now in
            if now != .active {
                try? ctx.save()
                Task { await Bell.reset(ctx) }
            }
        }
    }
}

struct Welcome: View {
    @State private var adding = false

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            FerretFace(coat: .sable, size: 170)
            Text("ふぇれびより").font(.largeTitle.bold()).foregroundStyle(Ink.text)
            Text("フェレットとの毎日を1日1ページの日記に。\n体重・毛・ふらつきの変化にも、早めに気づけます。")
                .multilineTextAlignment(.center).foregroundStyle(.secondary)
            Spacer()
            Button { adding = true } label: { Text("うちの子を登録する").bold().frame(maxWidth: .infinity).padding(.vertical, 6) }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("welcome-add")
            Text("記録と写真は、この iPhone の中だけに保存します。").font(.caption).foregroundStyle(.secondary)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Ink.paper.ignoresSafeArea())
        .sheet(isPresented: $adding) { FerretEditor(ferret: nil) }
    }
}
