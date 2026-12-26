import SwiftUI

/// 日記帳。月ごとに、書いた日だけをたどる。
struct JournalPage: View {
    @EnvironmentObject private var binder: Binder
    @State private var search = ""
    @State private var pickDate = false
    @State private var other = Date()
    @State private var path: [String] = []

    var body: some View {
        let list = binder.sorted.filter { search.isEmpty || $0.words.localizedStandardContains(search) || $0.treats.contains { $0.localizedStandardContains(search) } }
        let months = Dictionary(grouping: list) { String($0.key.prefix(7)) }.sorted { $0.key > $1.key }
        NavigationStack(path: $path) {
            List {
                ForEach(months, id: \.key) { m, leaves in
                    Section {
                        ForEach(leaves, id: \.key) { l in NavigationLink(value: l.key) { line(l) } }
                    } header: { Text(title(m + "-01", "yyyy年M月")).font(.system(.title3, design: .serif).bold()).foregroundStyle(Wood.ink) }
                }
                .listRowBackground(Color.white)
            }
            .scrollContentBackground(.hidden).background(Wood.paper)
            .overlay { if list.isEmpty { ContentUnavailableView(search.isEmpty ? "まだ日記がありません" : "見つかりませんでした", systemImage: "book.closed") } }
            .searchable(text: $search, prompt: "ことばで探す")
            .navigationTitle("日記帳")
            .toolbar { Button { pickDate = true } label: { Image(systemName: "calendar.badge.plus") }.accessibilityLabel("ほかの日を書く") }
            .navigationDestination(for: String.self) { DayPage(key: $0) }
            .sheet(isPresented: $pickDate) {
                VStack {
                    DatePicker("書く日", selection: $other, in: ...Date(), displayedComponents: .date).datePickerStyle(.graphical)
                    Button("この日を開く") { pickDate = false; path = [DayKey.of(other)] }.buttonStyle(Plank())
                }
                .padding(20).presentationDetents([.medium, .large])
            }
        }
    }

    private func line(_ l: Leaf) -> some View {
        HStack(spacing: 12) {
            LeafPicture(photo: l.photo, degus: Array(binder.degus.prefix(1)), checks: l.checks).frame(width: 62, height: 62).clipShape(RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 4) {
                Text(title(l.key, "d日（E）")).font(.caption.bold()).foregroundStyle(Wood.rust)
                Text(l.words.isEmpty ? "（ひとことなし）" : l.words).lineLimit(2)
                let low = l.checks.values.compactMap(\.tooth).min()
                HStack(spacing: 8) {
                    if let low { TeethMark(tooth: low).frame(height: 15) }
                    if !l.treats.isEmpty { Text(l.treats.joined(separator: "・")).lineLimit(1) }
                }
                .font(.caption).foregroundStyle(Wood.soft)
            }
        }
        .padding(.vertical, 3)
    }
}

struct DayPage: View {
    var key: String
    @EnvironmentObject private var binder: Binder
    @Environment(\.dismiss) private var dismiss
    @State private var card: UIImage?
    @State private var asking = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                LeafEditor(key: key)
                if binder.leaves[key] != nil {
                    Button { draw() } label: { Label("この日をカードにする", systemImage: "square.and.arrow.up") }.buttonStyle(Plank())
                    Button("この日を消す", role: .destructive) { asking = true }.frame(minHeight: 44)
                }
            }
            .padding(16)
        }
        .background(Wood.paper)
        .navigationTitle(title(key, "yyyy年M月d日")).navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("写真もチェックも消えます。元にもどせません。", isPresented: $asking, titleVisibility: .visible) {
            Button("消す", role: .destructive) { dismiss(); binder.write(key) { $0 = Leaf(key: key) } }
        }
        .sheet(isPresented: Binding(get: { card != nil }, set: { if !$0 { card = nil } })) {
            if let card {
                VStack(spacing: 18) {
                    Image(uiImage: card).resizable().scaledToFit().shadow(radius: 5)
                    ShareLink(item: Image(uiImage: card), preview: SharePreview("でぐらし", image: Image(uiImage: card))) { Text("シェアする") }.buttonStyle(Plank())
                }
                .padding(24).presentationBackground(Wood.paper)
            }
        }
    }

    @MainActor private func draw() {
        let l = binder.leaf(key)
        let r = ImageRenderer(content: VStack(alignment: .leading, spacing: 0) {
            LeafPicture(photo: l.photo, degus: binder.degus, checks: l.checks).frame(width: 360, height: 250)
            VStack(alignment: .leading, spacing: 10) {
                Text(l.words.isEmpty ? "きょうのでぐらし" : l.words).font(.system(size: 21, weight: .bold, design: .serif)).lineLimit(2)
                Text(binder.degus.map { d in d.name + (l.checks[d.id]?.grams.map { " \($0)g" } ?? "") }.joined(separator: "・")).font(.system(size: 13)).lineLimit(1)
                Text(title(key, "yyyy.M.d") + "  #でぐらし").font(.system(size: 12)).foregroundStyle(Wood.soft)
            }
            .padding(18)
        }
        .frame(width: 360, alignment: .leading).foregroundStyle(Wood.ink).background(.white).environmentObject(binder))
        r.scale = 3
        card = r.uiImage
    }
}
