import SwiftData
import SwiftUI

/// 日記：月ごとに新しいページから。
struct DiaryScreen: View {
    let ferret: Ferret
    @Environment(\.modelContext) private var ctx
    @Query private var pages: [DiaryPage]
    @State private var month = Calendar.current.dateInterval(of: .month, for: Date())!.start
    @State private var photosOnly = false
    @State private var editing: OpenDay?
    @State private var sharing: DiaryPage?
    @State private var deleting: DiaryPage?

    struct OpenDay: Identifiable {
        let date: Date
        var id: Date { date }
    }

    init(ferret: Ferret) {
        self.ferret = ferret
        let id = ferret.id
        _pages = Query(filter: #Predicate<DiaryPage> { $0.ferretID == id }, sort: \.day, order: .reverse)
    }

    private var shown: [DiaryPage] {
        pages.filter { !$0.isBlank && Calendar.current.isDate($0.day, equalTo: month, toGranularity: .month) && (!photosOnly || $0.photo != nil) }
    }

    private var isThisMonth: Bool { Calendar.current.isDate(month, equalTo: Date(), toGranularity: .month) }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 14) {
                    HStack {
                        Button("前の月", systemImage: "chevron.left") { move(-1) }
                        Spacer()
                        Text(month.formatted(.dateTime.year().month(.wide).locale(Locale(identifier: "ja_JP")))).font(.headline).foregroundStyle(Ink.text)
                        Spacer()
                        Button("次の月", systemImage: "chevron.right") { move(1) }.disabled(isThisMonth)
                    }
                    .labelStyle(.iconOnly)
                    Picker("表示", selection: $photosOnly) {
                        Text("ぜんぶ").tag(false)
                        Text("写真だけ").tag(true)
                    }
                    .pickerStyle(.segmented)
                    if shown.isEmpty {
                        ContentUnavailableView("この月のページはありません", systemImage: "book.closed", description: Text("右上の＋から、前の日のぶんも書けます。"))
                    }
                    ForEach(shown) { p in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(p.day.short).font(.headline).foregroundStyle(Ink.plum)
                                Spacer()
                                Menu {
                                    Button("なおす", systemImage: "pencil") { editing = OpenDay(date: p.day) }
                                    Button("シェアする", systemImage: "square.and.arrow.up") { sharing = p }
                                    Button("消す", systemImage: "trash", role: .destructive) { deleting = p }
                                } label: {
                                    Image(systemName: "ellipsis").frame(width: 44, height: 28).contentShape(Rectangle())
                                }
                                .accessibilityLabel("\(p.day.short)のページの操作")
                            }
                            PageBody(page: p)
                        }
                        .slip()
                    }
                }
                .padding(16)
            }
            .desk()
            .navigationTitle("\(ferret.name)の日記")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("ページを書く", systemImage: "plus") { editing = OpenDay(date: Date()) } }
            .sheet(item: $editing) { PageEditor(ferret: ferret, date: $0.date) }
            .sheet(item: $sharing) { ShareSheet(ferret: ferret, page: $0) }
            .confirmationDialog("このページを消しますか？", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), titleVisibility: .visible, presenting: deleting) { p in
                Button("消す", role: .destructive) {
                    ctx.delete(p)
                    try? ctx.save()
                }
            } message: { _ in Text("写真と体重もいっしょに消えます。") }
        }
    }

    private func move(_ n: Int) { month = Calendar.current.date(byAdding: .month, value: n, to: month)! }
}

/// 1ページを4:5の絵にしてシェアする。
struct ShareSheet: View {
    let ferret: Ferret
    let page: DiaryPage
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                card.clipShape(RoundedRectangle(cornerRadius: 16)).shadow(color: .black.opacity(0.12), radius: 10, y: 4)
                if let img = render() {
                    ShareLink(item: Image(uiImage: img), message: Text("#ふぇれびより"), preview: SharePreview("\(ferret.name)の日記", image: Image(uiImage: img))) {
                        Label("シェアする", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity).padding(.vertical, 4)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding(24)
            .frame(maxHeight: .infinity)
            .desk()
            .navigationTitle("シェア")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("閉じる") { dismiss() } }
        }
    }

    /// 絵には体調を入れない（名前・日付・写真・ひとことだけ）。
    private var card: some View {
        VStack(spacing: 12) {
            Group {
                if let d = page.photo, let ui = UIImage(data: d) {
                    Image(uiImage: ui).resizable().scaledToFill()
                } else {
                    FerretFace(coat: ferret.coat, size: 170)
                }
            }
            .frame(width: 288, height: 230).clipped()
            Text(page.memo).font(.system(size: 15)).lineLimit(3).multilineTextAlignment(.center).frame(height: 58)
            HStack {
                Text("\(ferret.name)　\(page.day.long)").font(.system(size: 12, weight: .bold))
                Spacer()
                Text("ふぇれびより").font(.system(size: 11)).opacity(0.6)
            }
        }
        .foregroundStyle(Color(red: 0.2, green: 0.15, blue: 0.18))
        .padding(16)
        .frame(width: 320, height: 400)
        .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    }

    @MainActor private func render() -> UIImage? {
        let r = ImageRenderer(content: card)
        r.scale = 3.375
        return r.uiImage
    }
}
