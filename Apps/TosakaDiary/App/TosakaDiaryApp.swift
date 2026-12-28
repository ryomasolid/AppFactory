import SwiftData
import SwiftUI

@main
struct TosakaDiaryApp: App {
    private let box: ModelContainer

    init() {
        let schema = Schema([Bird.self, DayNote.self, Panic.self])
        box = try! ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: Sample.on))
        if Sample.on { Sample.fill(box.mainContext) }
    }

    var body: some Scene {
        WindowGroup { Root() }.modelContainer(box)
    }
}

struct Root: View {
    @Query(sort: \Bird.addedAt) private var birds: [Bird]
    @AppStorage("current") private var current = ""
    @State private var tab = Sample.on ? Sample.tab : 0

    @State private var seed = Seed.none

    private var bird: Bird? { birds.first { $0.id.uuidString == current } ?? birds.first }

    var body: some View {
        Group {
            if let bird {
                TabView(selection: $tab) {
                    tray { PerchView(bird: bird, birds: birds, current: $current) }.tabItem { Label("とまり木", systemImage: "bird.fill") }.tag(0)
                    tray { AlbumView(bird: bird) }.tabItem { Label("こよみ", systemImage: "calendar") }.tag(1)
                    tray { NightView(bird: bird) }.tabItem { Label("よる", systemImage: "moon.stars.fill") }.tag(2)
                    tray { ScaleView(bird: bird) }.tabItem { Label("体重", systemImage: "scalemass.fill") }.tag(3)
                }
                .id(bird.id)
                .task { if seed == .none { seed = await Seed.sow() } }
            } else {
                HelloView()
            }
        }
        .tint(Ink.leaf)
        .preferredColorScheme(.light)
        .fontDesign(.rounded)
    }

    /// タブの中身の下に、えさ皿（広告）を置く。
    private func tray(@ViewBuilder _ page: () -> some View) -> some View {
        VStack(spacing: 0) { page(); SeedTray(seed: seed) }.background(Ink.paper.ignoresSafeArea())
    }
}

/// 最初の画面。
struct HelloView: View {
    @State private var adding = false

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            CockatielView(crest: .soft, plumage: .lutino).frame(width: 250, height: 250)
            Text("とさか日記").font(.system(size: 36, weight: .heavy, design: .rounded))
            Text("オカメインコの「きょうのとさか」を\n1日1枚のこしていく日記です。").multilineTextAlignment(.center).foregroundStyle(Ink.gray)
            Spacer()
            Button { adding = true } label: { Text("オカメを登録する").bigButton() }.accessibilityIdentifier("hello-add")
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Ink.paper.ignoresSafeArea())
        .sheet(isPresented: $adding) { BirdForm(bird: nil) }
    }
}
