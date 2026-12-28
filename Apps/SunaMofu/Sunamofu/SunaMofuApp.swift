import SwiftUI

@main
struct SunaMofuApp: App {
    @State private var keeper = Mihon.on ? Keeper(folder: nil, book: Mihon.book()) : Keeper(folder: URL.documentsDirectory)

    var body: some Scene {
        WindowGroup { Shell().environment(keeper) }
    }
}

struct Shell: View {
    @Environment(Keeper.self) private var keeper
    @AppStorage("chin") private var picked = ""
    @State private var page = Mihon.on ? Mihon.page : 0

    private var chin: Chin? { keeper.book.chins.first { $0.id.uuidString == picked } ?? keeper.book.chins.first }

    var body: some View {
        @Bindable var keeper = keeper
        Group {
            if let chin {
                VStack(spacing: 0) {
                    bar(chin)
                    Group {
                        switch page {
                        case 1: BathPage(chin: chin)
                        case 2: AlbumPage(chin: chin)
                        case 3: TrendPage(chin: chin)
                        default: RoomPage(chin: chin, go: { page = $0 })
                        }
                    }
                    .frame(maxHeight: .infinity)
                    dock
                    Doormat()
                }
                .background(Dust.back.ignoresSafeArea())
            } else { FirstPage() }
        }
        .tint(Dust.slate)
        .alert(keeper.trouble ?? "", isPresented: Binding(get: { keeper.trouble != nil }, set: { if !$0 { keeper.trouble = nil } })) { Button("OK") {} }
    }

    private func bar(_ chin: Chin) -> some View {
        HStack(spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(keeper.book.chins) { c in
                        Button { picked = c.id.uuidString } label: {
                            HStack(spacing: 6) { ChinFace(fur: c.fur).frame(width: 32, height: 32); Text(c.name).font(.subheadline.bold()) }
                                .padding(.leading, 6).padding(.trailing, 14).frame(height: 44)
                                .background(c == chin ? .white : .clear, in: Capsule()).opacity(c == chin ? 1 : 0.55)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            GearButton()
        }
        .padding(.horizontal, 16).padding(.vertical, 6)
    }

    /// 自前の下のならび。砂つぼのような丸い台。
    private var dock: some View {
        HStack {
            ForEach(Array([("おへや", "thermometer.medium"), ("砂浴び", "hourglass"), ("アルバム", "photo.on.rectangle.angled"), ("グラフ", "chart.xyaxis.line")].enumerated()), id: \.offset) { n, x in
                Button { page = n } label: {
                    VStack(spacing: 3) { Image(systemName: x.1).font(.system(size: 20)); Text(x.0).font(.caption2.bold()) }
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .foregroundStyle(page == n ? Dust.slate : Dust.stone.opacity(0.6))
                        .background(page == n ? Dust.sand.opacity(0.55) : .clear, in: RoundedRectangle(cornerRadius: 18))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("page-\(n)")
                .accessibilityAddTraits(page == n ? .isSelected : [])
            }
        }
        .padding(8)
        .background(.white, in: RoundedRectangle(cornerRadius: 26))
        .padding(.horizontal, 14).padding(.vertical, 6)
    }
}

private struct GearButton: View {
    @State private var open = false
    var body: some View {
        Button { open = true } label: { Image(systemName: "slider.horizontal.3").frame(width: 44, height: 44) }
            .accessibilityLabel("設定").accessibilityIdentifier("gear")
            .sheet(isPresented: $open) { PrefsPage() }
    }
}

struct FirstPage: View {
    @State private var adding = false
    var body: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(colors: [Dust.back, Dust.sand], startPoint: .center, endPoint: .bottom).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 18) {
                Text("すなもふ").font(.system(size: 52, weight: .black)).foregroundStyle(Dust.slate)
                Text("暑さに弱いチンチラの部屋を見守り、\n砂浴びをはかって、もふもふを残す。").foregroundStyle(Dust.stone)
                Spacer()
                ChinFace(fur: .standard).frame(width: 260, height: 260).frame(maxWidth: .infinity)
                Spacer()
                Button("はじめる") { adding = true }.buttonStyle(SlateButton()).accessibilityIdentifier("first-start")
            }
            .padding(28)
        }
        .sheet(isPresented: $adding) { ChinSheet(chin: nil) }
    }
}
