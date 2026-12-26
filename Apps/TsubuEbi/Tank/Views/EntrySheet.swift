import PhotosUI
import SwiftUI

/// できごとを1つ足す、または直す。
struct EntrySheet: View {
    var tank: Tank
    var kind: Entry.Kind
    var editing: Entry?
    @EnvironmentObject private var shelf: Shelf
    @Environment(\.dismiss) private var dismiss
    @State private var at = Date()
    @State private var typed: [Gauge: String] = [:]
    @State private var amount = 1
    @State private var text = ""
    @State private var photo: UIImage?
    @State private var item: PhotosPickerItem?
    @State private var failed = false
    @FocusState private var focus: Gauge?
    @FocusState private var writing: Bool

    private var values: [String: Double] {
        var out: [String: Double] = [:]
        for (g, s) in typed { if let v = Double(s.replacingOccurrences(of: ",", with: ".")), g.sane.contains(v) { out[g.rawValue] = v } }
        return out
    }
    private var wrong: [Gauge] { Gauge.allCases.filter { !(typed[$0] ?? "").isEmpty && values[$0.rawValue] == nil } }
    private var ready: Bool {
        switch kind {
        case .measure: !values.isEmpty && wrong.isEmpty
        case .plant, .note: !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || photo != nil
        default: true
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    switch kind {
                    case .measure:
                        Pane(title: "はかったものだけ入れてください") {
                            ForEach(Gauge.allCases) { g in
                                HStack {
                                    Text(g.title).font(.headline).frame(width: 60, alignment: .leading)
                                    TextField("", text: Binding(get: { typed[g] ?? "" }, set: { typed[g] = $0 }), prompt: Text(tank.latest(g).map { "前は \($0.value.neat)" } ?? "—").foregroundStyle(Glass.foam.opacity(0.6)))
                                        .keyboardType(.decimalPad).focused($focus, equals: g).multilineTextAlignment(.trailing).font(.title2.bold()).accessibilityIdentifier("in-\(g.rawValue)")
                                    Text(g.unit).font(.subheadline).foregroundStyle(Glass.foam).frame(width: 38, alignment: .leading)
                                }
                                .padding(.vertical, 6)
                                if g != .tds { Divider().overlay(.white.opacity(0.15)) }
                            }
                            if let w = wrong.first { Text("\(w.title)の数字をたしかめてください。").font(.caption).foregroundStyle(Glass.coral) }
                        }
                    case .change: Pane(title: "かえた量") { counter("%", step: 5, 5...100) }
                    case .census: Pane(title: "いまの数") { counter("匹", step: 1, 0...9999); Text("見えた分だけでも、だいたいでかまいません。").font(.caption).foregroundStyle(Glass.foam) }
                    case .loss: Pane(title: "☆になった数") { counter("匹", step: 1, 1...999) }
                    case .plant: Pane(title: nil) { Text("入れたものを残しておくと、調子をくずしたときの手がかりになります。").font(.subheadline).foregroundStyle(Glass.foam) }
                    case .note: EmptyView()
                    }
                    Pane(title: kind == .plant ? "入れたもの" : "ひとこと") {
                        TextField("", text: $text, prompt: Text(kind == .plant ? "ウィローモス、シェルターなど" : "気づいたこと").foregroundStyle(Glass.foam.opacity(0.6)), axis: .vertical).lineLimit(2...6).focused($writing).accessibilityIdentifier("words")
                        if let photo {
                            Color.clear.frame(height: 200).overlay { Image(uiImage: photo).resizable().scaledToFill() }.clipShape(RoundedRectangle(cornerRadius: 14))
                            Button("写真をやめる") { self.photo = nil; item = nil }
                        } else { PhotosPicker(selection: $item, matching: .images) { Label("写真をそえる", systemImage: "photo") }.foregroundStyle(Glass.coral) }
                    }
                    Pane(title: nil) { DatePicker("日時", selection: $at, in: ...Date()).environment(\.locale, Date.greg.locale!) }
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively).background(Glass.deep).navigationTitle(kind.title).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存", action: save).bold().disabled(!ready).accessibilityIdentifier("entry-save") }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("入力おわり") { focus = nil; writing = false } }
            }
            .alert("写真を開けませんでした", isPresented: $failed) { Button("OK") {} }
        }
        .foregroundStyle(.white).tint(Glass.coral).preferredColorScheme(.dark)
        .onAppear {
            if let e = editing {
                (at, amount, text, photo) = (e.at, e.amount, e.text, e.picture.flatMap(shelf.picture))
                for g in Gauge.allCases { typed[g] = e.value(g)?.neat }
            } else { amount = kind == .change ? 20 : kind == .census ? tank.population ?? 10 : 1 }
        }
        .onChange(of: item) { _, i in
            guard let i else { return }
            Task { if let d = try? await i.loadTransferable(type: Data.self), let u = UIImage(data: d) { photo = u } else { failed = true } }
        }
    }

    private func counter(_ unit: String, step: Int, _ range: ClosedRange<Int>) -> some View {
        HStack {
            ForEach(kind == .census ? [-10, -1] : [-step], id: \.self) { n in bump(n, range) }
            HStack(alignment: .firstTextBaseline, spacing: 3) { Text("\(amount)").font(.system(size: 46, weight: .heavy)).monospacedDigit().accessibilityIdentifier("amount"); Text(unit).font(.headline) }.frame(maxWidth: .infinity)
            ForEach(kind == .census ? [1, 10] : [step], id: \.self) { n in bump(n, range) }
        }
    }

    private func bump(_ n: Int, _ r: ClosedRange<Int>) -> some View {
        Button { amount = min(r.upperBound, max(r.lowerBound, amount + n)) } label: { Text(n > 0 ? "+\(n)" : "−\(-n)").font(.headline).frame(width: 50, height: 50).background(.white.opacity(0.12), in: Circle()) }.buttonStyle(.plain).buttonRepeatBehavior(.enabled).accessibilityIdentifier("bump\(n)")
    }

    private func save() {
        var e = editing ?? Entry(at: at, kind: kind)
        (e.at, e.text) = (at, text.trimmingCharacters(in: .whitespacesAndNewlines))
        e.values = kind == .measure ? values : [:]
        e.amount = [.change, .census, .loss].contains(kind) ? amount : 0
        let old = editing?.picture
        if photo == nil { e.picture = nil } else if item != nil, let p = photo { e.picture = shelf.hang(p) }
        shelf.edit(tank.id) { t in if let i = t.entries.firstIndex(where: { $0.id == e.id }) { t.entries[i] = e } else { t.entries.append(e) } }
        if let old, old != e.picture { shelf.erase(old) }
        Bell.sync(shelf.tanks)
        dismiss()
    }
}
