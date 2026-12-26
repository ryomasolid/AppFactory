import SwiftData
import SwiftUI

/// ホーム：うちの子 → 気になること → きょうのページ → 部屋で遊ぶ → もうすぐのお世話。
struct HomeScreen: View {
    let ferret: Ferret
    @Environment(\.modelContext) private var ctx
    @Query(sort: \Ferret.position) private var ferrets: [Ferret]
    @Query private var pages: [DiaryPage]
    @Query private var wobbles: [Wobble]
    @Query private var chores: [Chore]
    @AppStorage("chosenFerret") private var chosen = ""
    @AppStorage private var playStart: Double
    @State private var writing = false
    @State private var wobbling = false
    @State private var settings = false

    init(ferret: Ferret) {
        self.ferret = ferret
        let id = ferret.id
        _pages = Query(filter: #Predicate<DiaryPage> { $0.ferretID == id }, sort: \.day, order: .reverse)
        _wobbles = Query(filter: #Predicate<Wobble> { $0.ferretID == id }, sort: \.at, order: .reverse)
        _chores = Query(filter: #Predicate<Chore> { $0.ferretID == id }, sort: \.position)
        _playStart = AppStorage(wrappedValue: 0, PlayClock.key(id))
    }

    private var today: DiaryPage? { pages.first { $0.day == Date().midnight } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    header
                    ForEach(Checkup.signs(pages: pages, wobbles: wobbles)) { SignCard(sign: $0) }
                    pageCard
                    playCard
                    wobbleButton
                    choreCard
                }
                .padding(16)
            }
            .desk()
            .navigationTitle("ホーム")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button("設定", systemImage: "gearshape") { settings = true }.accessibilityIdentifier("open-settings")
            }
            .sheet(isPresented: $writing) { PageEditor(ferret: ferret, date: Date()) }
            .sheet(isPresented: $wobbling) { WobbleEditor(ferret: ferret) }
            .sheet(isPresented: $settings) { SettingsScreen() }
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            Portrait(ferret: ferret, size: 72)
            VStack(alignment: .leading, spacing: 4) {
                Text(ferret.name).font(.title2.bold()).foregroundStyle(Ink.text)
                Text([ferret.isMale ? "男の子" : "女の子", ferret.birthday.map { Phrase.age(from: $0) }].compactMap { $0 }.joined(separator: "・"))
                    .font(.subheadline).foregroundStyle(.secondary)
                if let w = ferret.welcomed, w <= Date() {
                    Text("いっしょに\(w.dayCount(to: Date()) + 1)日目").font(.caption.bold()).foregroundStyle(Ink.mint)
                }
            }
            Spacer()
            if ferrets.count > 1 {
                Menu {
                    ForEach(ferrets) { f in Button(f.name) { chosen = f.id.uuidString } }
                } label: {
                    Label("切りかえ", systemImage: "chevron.down").font(.caption.bold()).padding(8).background(Ink.sheet, in: Capsule())
                }
                .accessibilityIdentifier("switch-ferret")
            }
        }
    }

    private var pageCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Heading(text: "きょうのページ", symbol: "book.closed.fill")
                Spacer()
                Text(Date().short).font(.subheadline).foregroundStyle(.secondary)
            }
            if let p = today, !p.isBlank {
                PageBody(page: p)
            } else {
                Text("まだ書いていません。写真1枚、ひとことだけでも。").font(.subheadline).foregroundStyle(.secondary)
            }
            Button { writing = true } label: {
                Label(today?.isBlank == false ? "きょうのページをなおす" : "きょうのページを書く", systemImage: "pencil").frame(maxWidth: .infinity).padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("write-today")
        }
        .slip()
    }

    private var playCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Heading(text: "ケージの外で遊ぶ", symbol: "hare.fill")
            HStack {
                if playStart > 0 {
                    let start = Date(timeIntervalSince1970: playStart)
                    VStack(alignment: .leading) {
                        Text(start, style: .timer).font(.title2.bold().monospacedDigit()).foregroundStyle(Ink.mint)
                        Text("遊んでいるところ").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("おしまい", systemImage: "stop.fill") {
                        ctx.page(for: ferret.id, on: start).playMinutes += PlayClock.minutes(from: start, to: Date())
                        playStart = 0
                    }
                    .buttonStyle(.borderedProminent).tint(Ink.honey).accessibilityIdentifier("play-stop")
                } else {
                    VStack(alignment: .leading) {
                        Text(Phrase.minutes(today?.playMinutes ?? 0)).font(.title2.bold().monospacedDigit()).foregroundStyle(Ink.text)
                        Text("きょうの合計").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("はじめる", systemImage: "play.fill") { playStart = Date().timeIntervalSince1970 }
                        .buttonStyle(.borderedProminent).tint(Ink.mint).accessibilityIdentifier("play-start")
                }
            }
        }
        .slip()
    }

    private var wobbleButton: some View {
        Button { wobbling = true } label: {
            HStack {
                Image(systemName: "waveform.path.ecg").foregroundStyle(Ink.red)
                VStack(alignment: .leading, spacing: 2) {
                    Text("ふらついた・ようすがおかしい").font(.subheadline.bold()).foregroundStyle(Ink.text)
                    Text("時間とようすを残して、病院で見せられます").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
            }
            .slip()
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("wobble-add")
    }

    @ViewBuilder private var choreCard: some View {
        let soon = chores.filter { ($0.daysLeft() ?? 99) <= 3 }.sorted { ($0.daysLeft() ?? 0) < ($1.daysLeft() ?? 0) }
        if !soon.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Heading(text: "もうすぐのお世話", symbol: "calendar")
                ForEach(soon) { ChoreLine(chore: $0) }
            }
            .slip()
        }
    }
}

/// ページの中身（ホームと日記で使う）。
struct PageBody: View {
    let page: DiaryPage

    private var chips: [(String, Int)] {
        var out: [(String, Int)] = []
        if let v = page.grams { out.append((Phrase.grams(v), 0)) }
        if let v = page.meal { out.append(("ごはん \(v.label)", v.level)) }
        if let v = page.poop { out.append(("うんち \(v.label)", v.level)) }
        if let v = page.pee, v.level > 0 { out.append(("おしっこ \(v.label)", v.level)) }
        if let v = page.energy { out.append((v.label, v.level)) }
        if page.gagging { out.append(("吐いた・口をかく", 1)) }
        if page.playMinutes > 0 { out.append(("遊び \(Phrase.minutes(page.playMinutes))", 0)) }
        if let v = page.fur { out.append(("毛 \(v.summary)", v.extent == 0 ? 0 : 1)) }
        return out
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let d = page.photo, let ui = UIImage(data: d) {
                Color.clear.aspectRatio(4 / 3, contentMode: .fit)
                    .overlay { Image(uiImage: ui).resizable().scaledToFill() }
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .accessibilityLabel("写真")
            }
            if !page.memo.isEmpty { Text(page.memo).foregroundStyle(Ink.text).fixedSize(horizontal: false, vertical: true) }
            if !chips.isEmpty {
                Flow(spacing: 6) {
                    ForEach(chips, id: \.0) { c in
                        Text(c.0).font(.caption.weight(.semibold)).padding(.horizontal, 10).padding(.vertical, 5)
                            .background(Ink.level(c.1).opacity(0.15), in: Capsule()).foregroundStyle(Ink.level(c.1))
                    }
                }
            }
        }
    }
}

/// 入りきらなければ折り返す並べ方。
struct Flow: Layout {
    var spacing: CGFloat = 6

    private func place(_ width: CGFloat, _ subviews: Subviews) -> (spots: [CGRect], size: CGSize) {
        var x: CGFloat = 0, y: CGFloat = 0, line: CGFloat = 0, widest: CGFloat = 0
        var spots: [CGRect] = []
        for v in subviews {
            let ideal = v.sizeThatFits(.unspecified)
            let s = ideal.width <= width ? ideal : v.sizeThatFits(ProposedViewSize(width: width, height: nil))
            if x > 0, x + s.width > width { x = 0; y += line + spacing; line = 0 }
            spots.append(CGRect(origin: CGPoint(x: x, y: y), size: s))
            x += s.width + spacing
            line = max(line, s.height)
            widest = max(widest, x - spacing)
        }
        return (spots, CGSize(width: widest, height: y + line))
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        place(proposal.width ?? .infinity, subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (v, r) in zip(subviews, place(bounds.width, subviews).spots) {
            v.place(at: CGPoint(x: bounds.minX + r.minX, y: bounds.minY + r.minY), proposal: ProposedViewSize(r.size))
        }
    }
}
