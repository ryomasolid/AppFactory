import Charts
import SwiftUI

/// うずらたち。1羽ずつの年齢と体重。
struct FlockRoom: View {
    @Environment(CoopBook.self) private var coop
    @State private var form: Quail?
    @State private var adding = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(coop.data.quails) { q in card(q) }
                    Button("うずらをふやす") { adding = true }.font(.headline).frame(maxWidth: .infinity, minHeight: 54).overlay { RoundedRectangle(cornerRadius: 16).stroke(Straw.indigo, style: StrokeStyle(lineWidth: 2, dash: [6])) }.accessibilityIdentifier("quail-add")
                }
                .padding(16)
            }
            .background(Straw.mist).navigationTitle("うずらたち").navigationBarTitleDisplayMode(.inline)
        }
        .sheet(item: $form) { QuailForm(quail: $0) }
        .sheet(isPresented: $adding) { QuailForm(quail: nil) }
    }

    private func card(_ q: Quail) -> some View {
        let w = coop.data.notes.compactMap { k, n in n.weights[q.id].map { (key: k, g: $0) } }.sorted { $0.key < $1.key }.suffix(20)
        return VStack(alignment: .leading, spacing: 10) {
            Button { form = q } label: {
                HStack(spacing: 14) {
                    QuailArt(coat: q.coat).frame(width: 74, height: 74)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(q.name).font(.title3.bold())
                        Text([q.sex.label, q.coat.label].joined(separator: "・")).font(.subheadline).foregroundStyle(Straw.quiet)
                        if let b = q.hatched { let d = b.days(to: Date()); Text(d < 42 ? "生後\(d)日・産みはじめまで あと\(42 - d)日くらい" : "生後\(d)日（\(d / 7)週）").font(.caption).foregroundStyle(Straw.quiet) }
                    }
                    Spacer()
                    if let l = w.last { Text("\(l.g.trim)g").font(.title3.weight(.heavy)) }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain).accessibilityIdentifier("quail-\(q.name)")
            if w.count > 1 {
                Chart(Array(w), id: \.key) { LineMark(x: .value("日", $0.key), y: .value("g", $0.g)).foregroundStyle(Straw.indigo).lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round)) }
                    .chartYScale(domain: .automatic(includesZero: false)).chartXAxis(.hidden).frame(height: 70)
            }
        }
        .sheetlet()
    }
}

struct QuailForm: View {
    var quail: Quail?
    @Environment(CoopBook.self) private var coop
    @Environment(\.dismiss) private var dismiss
    @State private var q = Quail(name: "")
    @State private var known = false
    @State private var date = Date()
    @State private var sure = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    QuailArt(coat: q.coat).frame(height: 150).frame(maxWidth: .infinity).listRowBackground(Straw.mist)
                    TextField("名前", text: $q.name).font(.title3.bold()).accessibilityIdentifier("name")
                    Picker("羽の色", selection: $q.coat) { ForEach(Coat.allCases) { Text($0.label).tag($0) } }
                    Picker("性別", selection: $q.sex) { ForEach(Sex.allCases) { Text($0.label).tag($0) } }.pickerStyle(.segmented)
                }
                Section {
                    Toggle("生まれた日がわかる", isOn: $known)
                    if known { DatePicker("生まれた日", selection: $date, in: ...Date(), displayedComponents: .date) }
                } footer: { Text("メスは6〜7週ごろから産みはじめます。") }
                if quail != nil { Button("この子の登録を消す", role: .destructive) { sure = true }.accessibilityIdentifier("quail-erase") }
            }
            .navigationTitle(quail == nil ? "うずらの登録" : "プロフィール").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { q.name = q.name.trimmingCharacters(in: .whitespaces); q.hatched = known ? date : nil; coop.save(q); dismiss() }
                        .bold().disabled(q.name.trimmingCharacters(in: .whitespaces).isEmpty).accessibilityIdentifier("quail-save")
                }
            }
            .confirmationDialog(coop.data.quails.count == 1 ? "たまごと日記も、すべて消えます。元にもどせません。" : "この子の体重の記録も消えます。たまごと日記は残ります。", isPresented: $sure, titleVisibility: .visible) {
                Button("消す", role: .destructive) { dismiss(); if let quail { coop.remove(quail); Chirp.reset(coop.data) } }
            }
        }
        .onAppear { if let quail { q = quail; if let h = quail.hatched { (known, date) = (true, h) } } }
    }
}
