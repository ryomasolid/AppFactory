import SwiftData
import SwiftUI

/// こよみ。写真があれば写真、なければその日のとさかを並べる。
struct AlbumView: View {
    var bird: Bird
    @Environment(\.modelContext) private var ctx
    @Query private var notes: [DayNote]
    @State private var month = Calendar.current.dateInterval(of: .month, for: Date())!.start
    @State private var chosen = Calendar.current.startOfDay(for: Date())
    @State private var editing: Slot?
    @State private var sharing: DayNote?
    @State private var removing: DayNote?

    private struct Slot: Identifiable { var id: Date }

    init(bird: Bird) {
        self.bird = bird
        let id = bird.id
        _notes = Query(filter: #Predicate { $0.birdID == id }, sort: \DayNote.day)
    }

    private var cells: [Date?] {
        let c = Calendar.current
        let lead = (c.component(.weekday, from: month) - 1)
        return Array(repeating: nil, count: lead) + c.range(of: .day, in: .month, for: month)!.map { c.date(byAdding: .day, value: $0 - 1, to: month) }
    }

    var body: some View {
        let byDay = Dictionary(notes.map { ($0.day, $0) }, uniquingKeysWith: { a, _ in a })
        let inMonth = notes.filter { Calendar.current.isDate($0.day, equalTo: month, toGranularity: .month) }
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    HStack {
                        Button { move(-1) } label: { Image(systemName: "chevron.left").frame(width: 44, height: 44) }.accessibilityLabel("前の月")
                        Spacer()
                        Text(month.jp("yyyy年M月")).font(.title2.bold())
                        Spacer()
                        Button { move(1) } label: { Image(systemName: "chevron.right").frame(width: 44, height: 44) }.accessibilityLabel("次の月")
                            .disabled(Calendar.current.isDate(month, equalTo: Date(), toGranularity: .month))
                    }
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
                        ForEach(["日", "月", "火", "水", "木", "金", "土"], id: \.self) { Text($0).font(.caption).foregroundStyle(Ink.gray) }
                        ForEach(Array(cells.enumerated()), id: \.offset) { _, day in
                            if let day { cell(day, byDay[day]) } else { Color.clear.frame(height: 62) }
                        }
                    }
                    HStack {
                        ForEach(Crest.allCases) { c in
                            VStack { Text("\(inMonth.filter { $0.crest == c }.count)日").font(.headline); Text(c.label).font(.caption) }.frame(maxWidth: .infinity)
                        }
                        VStack { Text("\(inMonth.filter(\.sang).count)日").font(.headline); Text("うたった").font(.caption) }.frame(maxWidth: .infinity)
                    }
                    .sheetOfPaper()
                    detail(byDay[chosen])
                }
                .padding(16)
            }
            .background(Ink.paper.ignoresSafeArea())
            .navigationTitle("こよみ")
        }
        .sheet(item: $editing) { NoteEditor(bird: bird, day: $0.id) }
        .sheet(item: $sharing) { CardView(bird: bird, note: $0) }
        .confirmationDialog("この日の日記を消しますか？", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }), titleVisibility: .visible, presenting: removing) { n in
            Button("消す", role: .destructive) { ctx.delete(n); try? ctx.save() }
        }
    }

    private func cell(_ day: Date, _ note: DayNote?) -> some View {
        let future = day > Date()
        return Button { chosen = day } label: {
            VStack(spacing: 1) {
                Text(day.jp("d")).font(.caption2).foregroundStyle(future ? Ink.gray.opacity(0.4) : Ink.text)
                ZStack {
                    if let data = note?.photo, let image = UIImage(data: data) {
                        Color.clear.overlay { Image(uiImage: image).resizable().scaledToFill() }.clipShape(RoundedRectangle(cornerRadius: 8))
                    } else if let note {
                        CockatielView(crest: note.crest ?? .soft, plumage: bird.plumage).opacity(note.crest == nil ? 0.35 : 1)
                    }
                }
                .frame(height: 40)
            }
            .frame(maxWidth: .infinity, minHeight: 62)
            .background(note == nil ? .white.opacity(0.45) : .white, in: RoundedRectangle(cornerRadius: 10))
            .overlay { if chosen == day { RoundedRectangle(cornerRadius: 10).stroke(Ink.cheek, lineWidth: 2.5) } }
        }
        .buttonStyle(.plain)
        .disabled(future)
        .accessibilityLabel(day.jp("M月d日") + (note == nil ? "" : " 日記あり"))
    }

    @ViewBuilder private func detail(_ note: DayNote?) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(chosen.jp("M月d日（E）")).font(.headline)
                Spacer()
                if let note {
                    Menu {
                        Button("なおす", systemImage: "pencil") { editing = Slot(id: chosen) }
                        Button("カードにする", systemImage: "square.and.arrow.up") { sharing = note }
                        Button("消す", systemImage: "trash", role: .destructive) { removing = note }
                    } label: { Image(systemName: "ellipsis.circle").font(.title3).frame(width: 44, height: 44) }.accessibilityLabel("この日の操作")
                }
            }
            if let note { NoteBody(note: note) } else {
                Button("この日の日記を書く") { editing = Slot(id: chosen) }.frame(minHeight: 44)
            }
        }
        .sheetOfPaper()
    }

    private func move(_ n: Int) {
        month = Calendar.current.date(byAdding: .month, value: n, to: month)!
        let today = Calendar.current.startOfDay(for: Date())
        chosen = Calendar.current.isDate(month, equalTo: today, toGranularity: .month) ? today : month
    }
}

/// 日記1枚を画像にして送る。
struct CardView: View {
    var bird: Bird
    var note: DayNote
    @Environment(\.dismiss) private var dismiss
    @State private var image: UIImage?

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if let image {
                    Image(uiImage: image).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 18)).shadow(radius: 6, y: 3)
                    ShareLink(item: Image(uiImage: image), preview: SharePreview("\(bird.name)のとさか日記", image: Image(uiImage: image))) {
                        Label("シェアする", systemImage: "square.and.arrow.up").bigButton()
                    }
                } else { ProgressView() }
            }
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Ink.paper.ignoresSafeArea())
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("閉じる") { dismiss() }.accessibilityIdentifier("card-close") } }
        }
        .onAppear {
            let r = ImageRenderer(content: Card(name: bird.name, age: Watch.age(bird.hatched, now: note.day), plumage: bird.plumage, note: note))
            r.scale = 3
            image = r.uiImage
        }
    }

    private struct Card: View {
        var name: String
        var age: String?
        var plumage: Plumage
        var note: DayNote

        var body: some View {
            VStack(spacing: 12) {
                if let d = note.photo, let ui = UIImage(data: d) {
                    Image(uiImage: ui).resizable().scaledToFill().frame(width: 320, height: 270).clipShape(RoundedRectangle(cornerRadius: 20))
                } else {
                    CockatielView(crest: note.crest ?? .soft, plumage: plumage).frame(width: 320, height: 250)
                }
                Text(note.words.isEmpty ? "きょうの\(name)" : note.words).font(.system(size: 19, weight: .bold, design: .rounded)).lineLimit(2).multilineTextAlignment(.center)
                Text([name, age, note.crest.map { "とさか\($0.label)" }, note.grams.map(Watch.gram)].compactMap { $0 }.joined(separator: "・")).font(.system(size: 13, design: .rounded))
                Text(note.day.jp("yyyy.M.d") + "  #とさか日記").font(.system(size: 11, design: .rounded)).foregroundStyle(Ink.gray)
            }
            .padding(20)
            .frame(width: 360, height: 430)
            .foregroundStyle(Ink.text)
            .background(Ink.lemon)
        }
    }
}
