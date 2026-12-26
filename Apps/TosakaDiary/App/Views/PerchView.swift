import StoreKit
import SwiftData
import SwiftUI

/// とまり木（ホーム）。大きなオカメに、きょうのとさかを教えてもらう。
struct PerchView: View {
    var bird: Bird
    var birds: [Bird]
    @Binding var current: String

    @Environment(\.modelContext) private var ctx
    @Environment(\.requestReview) private var requestReview
    @Environment(\.scenePhase) private var phase
    @Query private var notes: [DayNote]
    @Query private var panics: [Panic]
    @AppStorage("askedReviewAt") private var asked = 0
    @State private var now = Date()
    @State private var writing = false
    @State private var settings = false
    @State private var sharing: DayNote?

    init(bird: Bird, birds: [Bird], current: Binding<String>) {
        self.bird = bird
        self.birds = birds
        _current = current
        let id = bird.id
        _notes = Query(filter: #Predicate { $0.birdID == id }, sort: \DayNote.day, order: .reverse)
        _panics = Query(filter: #Predicate { $0.birdID == id }, sort: \Panic.at, order: .reverse)
    }

    private var today: DayNote? { notes.first { Calendar.current.isDate($0.day, inSameDayAs: now) } }
    private var notices: [Notice] {
        var list = [Watch.today(appetite: today?.appetite, dropping: today?.dropping),
                    Watch.weight(notes.compactMap { n in n.grams.map { .init(day: n.day, grams: $0) } }, now: now),
                    Watch.crest(notes.compactMap { n in n.crest.map { (n.day, $0) } }, now: now)].compactMap { $0 }
        list += Watch.panic(panics.map { .init(at: $0.at, lampOn: $0.lampOn, harm: $0.harm) }, now: now)
        let rank: (Notice.Level) -> Int = { $0 == .urgent ? 0 : $0 == .care ? 1 : 2 }
        return list.sorted { rank($0.level) < rank($1.level) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    stage
                    ForEach(notices) { NoticeView(notice: $0) }
                    if let party = Watch.party(name: bird.name, hatched: bird.hatched, welcomed: bird.welcomed, now: now) {
                        Text("🎉 " + party).font(.headline).sheetOfPaper(Ink.lemon.opacity(0.6))
                    }
                    if let today { todayCard(today) }
                    memory
                }
                .padding(16)
            }
            .background(Ink.paper.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if birds.count > 1 {
                        Menu(bird.name) { ForEach(birds) { b in Button(b.name) { current = b.id.uuidString } } }.accessibilityIdentifier("switch-bird")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { settings = true } label: { Image(systemName: "gearshape.fill") }.accessibilityIdentifier("open-settings").accessibilityLabel("設定")
                }
            }
            .navigationTitle(now.jp("M月d日（E）"))
            .navigationBarTitleDisplayMode(.inline)
        }
        .sheet(isPresented: $writing, onDismiss: maybeAsk) { NoteEditor(bird: bird, day: now) }
        .sheet(isPresented: $settings) { SettingsView() }
        .sheet(item: $sharing) { CardView(bird: bird, note: $0) }
        .onChange(of: phase) { _, p in if p == .active { now = Date() } }
    }

    private var stage: some View {
        VStack(spacing: 14) {
            CockatielView(crest: today?.crest ?? .soft, plumage: bird.plumage).frame(height: 210)
            Text(today?.crest == nil ? "\(bird.name)のとさか、いまどんなようす？" : "きょうは「\(today!.crest!.label)」").font(.title3.bold())
            HStack(spacing: 8) {
                ForEach(Crest.allCases) { c in
                    Button { set(c) } label: {
                        VStack(spacing: 2) {
                            Text(c.label).font(.headline)
                            Text(c.meaning).font(.system(size: 10)).lineLimit(2).multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity, minHeight: 62)
                        .foregroundStyle(today?.crest == c ? .white : Ink.text)
                        .background(today?.crest == c ? Ink.cheek : .white, in: RoundedRectangle(cornerRadius: 18))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("crest-\(c.rawValue)")
                }
            }
            Button { writing = true } label: { Label(today == nil ? "きょうの日記を書く" : "きょうの日記のつづきを書く", systemImage: "pencil").bigButton() }
                .accessibilityIdentifier("write-note")
        }
        .padding(16)
        .background(LinearGradient(colors: [Ink.lemon, Ink.lemon.opacity(0.35)], startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 34))
    }

    private func todayCard(_ n: DayNote) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("きょうの1枚").font(.headline)
                Spacer()
                Button { sharing = n } label: { Label("カードにする", systemImage: "square.and.arrow.up").font(.subheadline.bold()).frame(minHeight: 44) }
                    .accessibilityIdentifier("make-card")
            }
            NoteBody(note: n)
        }
        .sheetOfPaper()
    }

    /// 前の月より古い日記から、日替わりで1枚。
    @ViewBuilder private var memory: some View {
        let old = notes.filter { Watch.days(from: $0.day, to: now) >= 30 && ($0.photo != nil || !$0.words.isEmpty) }
        if !old.isEmpty {
            let pick = old[(Calendar.current.ordinality(of: .day, in: .era, for: now) ?? 0) % old.count]
            VStack(alignment: .leading, spacing: 8) {
                Text("\(Watch.days(from: pick.day, to: now))日前の\(bird.name)").font(.headline)
                NoteBody(note: pick)
            }
            .sheetOfPaper(Ink.lemon.opacity(0.35))
        }
    }

    private func set(_ c: Crest) {
        let n = ctx.note(for: bird.id, on: now)
        n.crest = c
        try? ctx.save()
    }

    /// 日記が3・15・50枚になったとき、画面が落ちついてから評価をお願いする。
    private func maybeAsk() {
        guard !Sample.on, let step = [50, 15, 3].first(where: { notes.count >= $0 }), step > asked,
              !notices.contains(where: { $0.level == .urgent }) else { return }
        asked = step
        Task { try? await Task.sleep(for: .seconds(1)); requestReview() }
    }
}

/// 日記1枚ぶんの中身。
struct NoteBody: View {
    var note: DayNote

    private var facts: [String] {
        [note.crest.map { "とさか \($0.label)" }, note.grams.map(Watch.gram), note.appetite.map(\.label),
         note.dropping.map { "フン \($0.label)" }, note.sang ? "うたった" : nil, note.outing ? "放鳥した" : nil].compactMap { $0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let data = note.photo, let image = UIImage(data: data) {
                Color.clear.frame(height: 220).overlay { Image(uiImage: image).resizable().scaledToFill() }.clipShape(RoundedRectangle(cornerRadius: 16)).accessibilityLabel("写真")
            }
            if !note.words.isEmpty { Text(note.words) }
            Text(facts.joined(separator: "・")).font(.subheadline).foregroundStyle(Ink.gray)
        }
    }
}
