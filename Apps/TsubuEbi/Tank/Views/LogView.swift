import SwiftUI

/// 日誌。水そうに起きたことを、新しい順に。
struct LogView: View {
    var tank: Tank
    @EnvironmentObject private var shelf: Shelf
    @State private var filter: Entry.Kind?
    @State private var writing: Entry.Kind?
    @State private var fixing: Entry?
    @State private var wipe: Entry?

    var body: some View {
        let list = tank.timeline.filter { filter == nil || $0.kind == filter }, groups = Dictionary(grouping: list) { $0.at.ja("yyyy年M月") }
        let order = list.map { $0.at.ja("yyyy年M月") }.reduce(into: [String]()) { if $0.last != $1 { $0.append($1) } }
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    ScrollView(.horizontal, showsIndicators: false) { HStack { chip("すべて", nil); ForEach(Entry.Kind.allCases) { chip($0.title, $0) } } }
                    if list.isEmpty { Text("まだ記録がありません。").foregroundStyle(Glass.foam).frame(maxWidth: .infinity).padding(.top, 60) }
                    ForEach(order, id: \.self) { m in
                        Text(m).font(.title3.bold()).padding(.top, 10)
                        ForEach(groups[m] ?? []) { row($0) }
                    }
                }
                .padding(16)
            }
            .background(Glass.deep).navigationTitle("日誌")
            .toolbar { Menu { ForEach(Entry.Kind.allCases) { k in Button(k.title, systemImage: k.icon) { writing = k } } } label: { Label("足す", systemImage: "plus") }.accessibilityIdentifier("log-add") }
        }
        .sheet(item: $writing) { EntrySheet(tank: tank, kind: $0) }
        .sheet(item: $fixing) { EntrySheet(tank: tank, kind: $0.kind, editing: $0) }
        .confirmationDialog("この記録を消しますか？ 元にもどせません。", isPresented: Binding(get: { wipe != nil }, set: { if !$0 { wipe = nil } }), titleVisibility: .visible, presenting: wipe) { e in Button("消す", role: .destructive) { shelf.remove(e, from: tank) } }
    }

    private func chip(_ t: String, _ k: Entry.Kind?) -> some View {
        Button { filter = k } label: { Text(t).font(.subheadline.weight(.semibold)).foregroundStyle(filter == k ? Glass.deep : .white).padding(.horizontal, 14).frame(height: 38).background(filter == k ? Glass.foam : Glass.pane, in: Capsule()) }.buttonStyle(.plain).accessibilityAddTraits(filter == k ? .isSelected : [])
    }

    private func row(_ e: Entry) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: e.kind.icon).font(.headline).foregroundStyle(e.kind == .loss ? Glass.amber : Glass.foam).frame(width: 38, height: 38).background(.white.opacity(0.08), in: Circle())
            VStack(alignment: .leading, spacing: 5) {
                Text(e.at.ja("d日（E）H:mm")).font(.caption).foregroundStyle(Glass.foam)
                Text(line(e)).font(.subheadline.bold())
                if !e.text.isEmpty { Text(e.text).font(.body) }
                if let p = e.picture, let u = shelf.picture(p) { Color.clear.frame(height: 170).overlay { Image(uiImage: u).resizable().scaledToFill() }.clipShape(RoundedRectangle(cornerRadius: 14)).accessibilityLabel("写真") }
            }
            Spacer(minLength: 0)
            Menu { Button("直す", systemImage: "pencil") { fixing = e }; Button("消す", systemImage: "trash", role: .destructive) { wipe = e } } label: { Image(systemName: "ellipsis").foregroundStyle(Glass.foam).frame(width: 36, height: 36).contentShape(Rectangle()) }.accessibilityLabel("記録のメニュー")
        }
        .padding(12).background(Glass.pane, in: RoundedRectangle(cornerRadius: 18))
    }

    private func line(_ e: Entry) -> String {
        switch e.kind {
        case .measure: Gauge.allCases.compactMap { g in e.value(g).map { "\(g.title) \($0.neat)\(g.unit)" } }.joined(separator: "・")
        case .change: "\(e.amount)% 水換え"
        case .census: "数えたら \(e.amount)匹"
        case .loss: "\(e.amount)匹 ☆になった"
        default: e.kind.title
        }
    }
}
