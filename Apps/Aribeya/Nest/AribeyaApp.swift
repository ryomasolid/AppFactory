import SwiftUI

@main struct AribeyaApp: App {
    @StateObject private var shelf = Show.shelf()
    var body: some Scene {
        WindowGroup { Root().environmentObject(shelf).preferredColorScheme(.dark).tint(Soil.amber).foregroundStyle(Soil.cream) }
    }
}

struct Root: View {
    @EnvironmentObject private var shelf: Shelf
    @Environment(\.scenePhase) private var phase
    @AppStorage("open") private var open = ""
    @State private var tab = Show.tab
    @State private var fresh = false
    @State private var now = Date.now
    @StateObject private var post = Signboard()

    private var colony: Colony? { shelf.colonies.first { $0.id.uuidString == open } ?? shelf.colonies.first }

    var body: some View {
        VStack(spacing: 0) {
            if let c = colony {
                top(c)
                Group {
                    switch tab {
                    case 0: HomeView(c: c, now: now)
                    case 1: GrowthView(c: c)
                    case 2: JournalView(c: c)
                    default: GuideView(c: c, open: $open)
                    }
                }.frame(maxHeight: .infinity)
                if post.unit != nil { SignView(post: post) }
            } else { first }
        }
        .background(Soil.deep.ignoresSafeArea())
        .sheet(isPresented: $fresh) { ColonyForm(old: nil) { open = $0.uuidString } }
        .onChange(of: phase, initial: true) { if phase == .active { now = .now; Knock.reset(shelf.colonies) } }
        .task(id: shelf.colonies.isEmpty) { if !shelf.colonies.isEmpty { await post.raise() } }
    }

    /// 上に巣の名前と、4つの見出し。下のタブバーは使わない。
    private func top(_ c: Colony) -> some View {
        VStack(spacing: 10) {
            HStack {
                Menu {
                    ForEach(shelf.colonies) { x in Button(x.name) { open = x.id.uuidString } }
                    Divider(); Button("新しい巣", systemImage: "plus") { fresh = true }
                } label: { HStack(spacing: 6) { Text(c.name).font(.title2.weight(.black)); Image(systemName: "chevron.down.circle.fill").font(.subheadline) }.foregroundStyle(Soil.cream) }.accessibilityIdentifier("nests")
                Spacer(); Text(c.species.name).font(.footnote.weight(.bold)).foregroundStyle(Soil.quiet)
            }
            HStack(spacing: 4) {
                ForEach(Array(["巣", "ふえかた", "観察", "しらべる"].enumerated()), id: \.offset) { i, t in
                    Button { tab = i } label: { Text(t).font(.subheadline.weight(.heavy)).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity, minHeight: 44).foregroundStyle(tab == i ? Soil.deep : Soil.quiet).background(tab == i ? Soil.amber : .clear, in: Capsule()) }
                        .buttonStyle(.plain).accessibilityIdentifier("tab\(i)").accessibilityAddTraits(tab == i ? .isSelected : [])
                }
            }.padding(4).background(Soil.mid, in: Capsule())
        }.padding(.horizontal, 16).padding(.vertical, 8)
    }

    private var first: some View {
        VStack(spacing: 18) {
            NestView(count: Count(eggs: 6, larvae: 5, pupae: 4, workers: 24), asleep: false, species: .kuro).clipShape(RoundedRectangle(cornerRadius: 30)).padding(.top, 20)
            Text("ありべや").font(.system(size: 40, weight: .black, design: .rounded)).foregroundStyle(Soil.amber)
            Text("数えた数が、そのまま 巣に 住む。\n女王1匹から 大きな町まで見守る、観察帳です。").font(.subheadline).multilineTextAlignment(.center)
            Button("はじめての巣をつくる") { fresh = true }.buttonStyle(AmberButton()).accessibilityIdentifier("start")
        }.padding(22)
    }
}
