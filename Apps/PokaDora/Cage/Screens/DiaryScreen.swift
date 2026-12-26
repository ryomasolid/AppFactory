import SwiftUI

/// 日記。月ごとに、写真とことばの札をならべる。
struct DiaryScreen: View {
    var dragon: Dragon
    @Environment(\.modelContext) private var context
    @State private var edit: Page?
    @State private var card: Day?
    @State private var drop: Day?

    struct Page: Identifiable { var id: Int }

    var body: some View {
        let months = Dictionary(grouping: dragon.sorted) { $0.stamp / 100 }.sorted { $0.key > $1.key }
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    if months.isEmpty {
                        ContentUnavailableView("まだ日記がありません", systemImage: "book.closed", description: Text("「ひなた」から、きょうを記録しましょう。")).padding(.top, 80)
                    }
                    ForEach(months, id: \.key) { m, days in
                        Text(verbatim: "\(m / 100)年\(m % 100)月").font(.title2.weight(.black)).padding(.top, 10)
                        ForEach(days) { d in
                            row(d).contextMenu {
                                Button("カードにする", systemImage: "square.and.arrow.up") { card = d }
                                Button("この日を消す", systemImage: "trash", role: .destructive) { drop = d }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(Desert.sand).navigationTitle("日記")
            .toolbar { Button("日をえらんで書く", systemImage: "calendar.badge.plus") { edit = Page(id: Stamp.back(1)) } }
        }
        .sheet(item: $edit) { RecordSheet(dragon: dragon, stamp: $0.id) }
        .sheet(item: $card) { PostcardSheet(dragon: dragon, day: $0) }
        .confirmationDialog("この日の記録と写真を消します。元にもどせません。", isPresented: Binding(get: { drop != nil }, set: { if !$0 { drop = nil } }), titleVisibility: .visible, presenting: drop) { d in
            Button("消す", role: .destructive) { context.delete(d); try? context.save() }
        }
    }

    private func row(_ d: Day) -> some View {
        HStack(spacing: 14) {
            Group {
                if let p = d.photo, let ui = UIImage(data: p) { Color.clear.overlay { Image(uiImage: ui).resizable().scaledToFill() }.clipped() } else { DragonArt(morph: dragon.morph, mood: d.mood ?? .calm).padding(6).frame(maxWidth: .infinity, maxHeight: .infinity).background(Desert.dune.opacity(0.6)) }
            }
            .frame(width: 84, height: 84).clipShape(RoundedRectangle(cornerRadius: 20))
            Button { edit = Page(id: d.stamp) } label: {
                VStack(alignment: .leading, spacing: 5) {
                    Text(Stamp.text(d.stamp)).font(.subheadline.weight(.heavy)).foregroundStyle(Desert.clay)
                    if !d.words.isEmpty { Text(d.words).font(.body.weight(.semibold)).lineLimit(2).multilineTextAlignment(.leading) }
                    Text(brief(d)).font(.caption).foregroundStyle(Desert.faint).lineLimit(2).multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Menu {
                Button("なおす", systemImage: "pencil") { edit = Page(id: d.stamp) }
                Button("カードにする", systemImage: "square.and.arrow.up") { card = d }
                Button("この日を消す", systemImage: "trash", role: .destructive) { drop = d }
            } label: { Image(systemName: "ellipsis").frame(width: 40, height: 44).contentShape(Rectangle()) }
            .accessibilityLabel("\(Stamp.text(d.stamp))のメニュー")
        }
        .padding(12).background(.white, in: RoundedRectangle(cornerRadius: 26))
    }

    private func brief(_ d: Day) -> String {
        var a: [String] = []
        if let t = d.hot { a.append("\(t.short)℃") }
        if d.greens > 0 { a.append("野菜\(d.greens)") }
        if d.bugs > 0 { a.append("虫\(d.bugs)") }
        if d.calcium { a.append("カルシウム") }
        if let w = d.weight { a.append("\(w.short)g") }
        return (a + d.marks.map(\.name)).joined(separator: "・")
    }
}

/// はがき風のシェアカード。
struct PostcardSheet: View {
    var dragon: Dragon
    var day: Day
    @Environment(\.dismiss) private var dismiss
    @Environment(\.displayScale) private var scale
    @State private var image: UIImage?

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                postcard.clipShape(RoundedRectangle(cornerRadius: 24)).shadow(color: .black.opacity(0.15), radius: 14, y: 8)
                if let image {
                    ShareLink(item: Image(uiImage: image), subject: Text("ぽかドラ"), message: Text("#ぽかドラ #フトアゴヒゲトカゲ https://apps.apple.com/jp/app/id6852561131"), preview: SharePreview("\(dragon.name)のひなた", image: Image(uiImage: image))) { Text("シェアする") }
                        .buttonStyle(ClayButton()).accessibilityIdentifier("share")
                }
            }
            .padding(24).frame(maxHeight: .infinity).background(Desert.sand).navigationTitle("ひなたのはがき").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("閉じる") { dismiss() }.accessibilityIdentifier("card-close") }
        }
        .onAppear { let r = ImageRenderer(content: postcard.fontDesign(.rounded).foregroundStyle(Desert.ink)); r.scale = 3; image = r.uiImage }
    }

    private var postcard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Group {
                if let p = day.photo, let ui = UIImage(data: p) { Color.clear.overlay { Image(uiImage: ui).resizable().scaledToFill() }.clipped() } else { Terrarium(morph: dragon.morph, mood: day.mood ?? .calm, hot: day.hot) }
            }
            .frame(width: 330, height: 280)
            VStack(alignment: .leading, spacing: 6) {
                HStack { Text(dragon.name).font(.title2.weight(.black)); Spacer(); Text(Stamp.text(day.stamp, "yyyy.M.d")).font(.subheadline.weight(.bold)) }
                Text(day.words.isEmpty ? "きょうも ぽかぽか" : day.words).font(.body.weight(.semibold)).lineLimit(3)
                HStack { if let w = day.weight { Text("\(w.short)g") }; if let t = day.hot { Text("ひなた \(t.short)℃") }; Spacer(); Text("ぽかドラ").foregroundStyle(Desert.clay) }.font(.caption.weight(.heavy))
            }
            .padding(18).frame(width: 330, alignment: .leading)
        }
        .background(.white)
    }
}
