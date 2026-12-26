import SwiftData
import SwiftUI

/// よる。オカメパニックを残して、起きやすい夜を見つける。
struct NightView: View {
    var bird: Bird
    @Environment(\.modelContext) private var ctx
    @Query private var panics: [Panic]
    @State private var adding = false
    @State private var removing: Panic?

    init(bird: Bird) {
        self.bird = bird
        let id = bird.id
        _panics = Query(filter: #Predicate { $0.birdID == id }, sort: \Panic.at, order: .reverse)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    VStack(spacing: 6) {
                        Image(systemName: "moon.stars.fill").font(.system(size: 44)).foregroundStyle(Ink.lemon)
                        if let n = Watch.quietNights(panics.first?.at, now: Date()) {
                            Text("しずかな夜").font(.headline)
                            Text(n == 0 ? "きょうから" : "\(n)日目").font(.system(size: 44, weight: .heavy, design: .rounded)).accessibilityIdentifier("quiet-days")
                        } else {
                            Text("パニックの記録はまだありません").font(.headline).padding(.top, 6)
                        }
                        Button { adding = true } label: {
                            Label("パニックを記録する", systemImage: "plus").font(.headline).foregroundStyle(Ink.night).frame(maxWidth: .infinity, minHeight: 52).background(Ink.lemon, in: Capsule())
                        }
                        .padding(.top, 10).accessibilityIdentifier("panic-add")
                    }
                    .padding(20).frame(maxWidth: .infinity).foregroundStyle(.white)
                    .background(Ink.night, in: RoundedRectangle(cornerRadius: 34))

                    if !panics.isEmpty { clock; causes }
                    ForEach(panics) { row($0) }
                    if panics.isEmpty {
                        Text("オカメインコは、夜の物音や地震で急にあばれることがあります。時間・きっかけ・明かりを残しておくと、起きやすい夜が見えてきます。").font(.subheadline).foregroundStyle(Ink.gray).sheetOfPaper()
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("パニックが起きたら").font(.headline)
                        Text("1. 部屋の明かりをつけて、いつもの声で話しかける\n2. 手を入れずに、落ちつくまで待つ\n3. 羽と足を見て、血が出ていないか確かめる\n4. 血が止まらないときは、すぐに病院へ").font(.subheadline)
                    }
                    .sheetOfPaper()
                }
                .padding(16)
            }
            .background(Ink.paper.ignoresSafeArea())
            .navigationTitle("よる")
        }
        .sheet(isPresented: $adding) { PanicForm(bird: bird) }
        .confirmationDialog("この記録を消しますか？", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }), titleVisibility: .visible, presenting: removing) { p in
            Button("消す", role: .destructive) { ctx.delete(p); try? ctx.save() }
        }
    }

    /// 24時間の帯。回数が多い時間ほど濃い。
    private var clock: some View {
        let hours = Dictionary(grouping: panics) { Calendar.current.component(.hour, from: $0.at) }.mapValues(\.count)
        let top = hours.values.max() ?? 1
        return VStack(alignment: .leading, spacing: 8) {
            Text("起きやすい時間").font(.headline)
            HStack(spacing: 2) {
                ForEach(0..<24, id: \.self) { h in
                    let hour = (h + 18) % 24
                    RoundedRectangle(cornerRadius: 3).fill(hours[hour].map { Ink.cheek.opacity(0.35 + 0.65 * Double($0) / Double(top)) } ?? Ink.night.opacity(0.08)).frame(height: 34)
                }
            }
            HStack { Text("18時"); Spacer(); Text("0時"); Spacer(); Text("6時"); Spacer(); Text("12時"); Spacer(); Text("18時") }.font(.caption2).foregroundStyle(Ink.gray)
        }
        .sheetOfPaper()
        .accessibilityElement(children: .combine)
    }

    private var causes: some View {
        let count = Dictionary(grouping: panics, by: \.cause).mapValues(\.count).sorted { $0.value > $1.value }
        let lit = panics.filter(\.lampOn).count
        return VStack(alignment: .leading, spacing: 8) {
            Text("きっかけ").font(.headline)
            ForEach(count, id: \.key) { c, n in
                HStack {
                    Text(c.label).frame(width: 120, alignment: .leading)
                    GeometryReader { g in Capsule().fill(Ink.lemon).frame(width: max(12, g.size.width * CGFloat(n) / CGFloat(panics.count))) }.frame(height: 14)
                    Text("\(n)回").monospacedDigit()
                }
                .font(.subheadline)
            }
            Text("明かりあり \(lit)回 ／ 明かりなし \(panics.count - lit)回").font(.subheadline).foregroundStyle(Ink.gray)
        }
        .sheetOfPaper()
    }

    private func row(_ p: Panic) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(p.at.jp("M月d日（E） H:mm")).font(.headline)
                Text("\(p.cause.label)・明かり\(p.lampOn ? "あり" : "なし")・けが \(p.harm.label)").font(.subheadline).foregroundStyle(p.harm == .blood ? Ink.red : Ink.gray)
                if !p.words.isEmpty { Text(p.words).font(.subheadline) }
            }
            Spacer()
            Button { removing = p } label: { Image(systemName: "trash").frame(width: 44, height: 44) }.accessibilityLabel("この記録を消す")
        }
        .sheetOfPaper()
    }
}

struct PanicForm: View {
    var bird: Bird
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @State private var at = Date()
    @State private var cause = PanicCause.unknown
    @State private var harm = Harm.none
    @State private var lampOn = false
    @State private var words = ""

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("起きた時間", selection: $at, in: ...Date())
                Picker("きっかけ", selection: $cause) { ForEach(PanicCause.allCases) { Text($0.label).tag($0) } }
                Toggle("小さな明かりがついていた", isOn: $lampOn).accessibilityIdentifier("panic-lamp")
                Section("けが") {
                    Picker("けが", selection: $harm) { ForEach(Harm.allCases) { Text($0.label).tag($0) } }.pickerStyle(.segmented)
                }
                Section("メモ") { TextField("どんな音がした？ どう落ちついた？", text: $words, axis: .vertical) }
            }
            .navigationTitle("オカメパニック")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        ctx.insert(Panic(birdID: bird.id, at: at, cause: cause, harm: harm, lampOn: lampOn, words: words.trimmingCharacters(in: .whitespacesAndNewlines)))
                        try? ctx.save()
                        dismiss()
                    }
                    .bold().accessibilityIdentifier("panic-save")
                }
            }
        }
        .tint(Ink.leaf)
    }
}
