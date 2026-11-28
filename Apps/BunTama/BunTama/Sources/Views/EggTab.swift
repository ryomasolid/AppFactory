import SwiftData
import SwiftUI

/// 「たまご」：この1年の数 → 卵詰まりのサイン → ひと続きごとの卵 → 抱卵。
struct EggTab: View {
    @Query(sort: \Bird.order) private var birds: [Bird]
    @AppStorage(Current.key) private var current = ""
    @State private var editing: Egg?
    @State private var adding = false
    @State private var sitEdit: Sitting?
    var changes = Changes()

    var body: some View {
        let _ = changes.stamp
        NavigationStack {
            Group {
                if let bird = Current.pick(birds, current) {
                    if bird.mayLay { list(bird) } else { male(bird) }
                }
            }
            .background(Palette.shell.ignoresSafeArea())
            .navigationTitle("たまご")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func male(_ bird: Bird) -> some View {
        ScrollView {
            VStack(spacing: 14) {
                BirdSwitch(all: birds, current: $current)
                Panel(title: "\(bird.name)はオス", symbol: "info.circle") {
                    Text("卵の記録はメス（または性別がわからない子）で使えます。性別は「設定」で変えられます。")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .padding(16)
        }
    }

    private func list(_ bird: Bird) -> some View {
        let now = Date()
        let year = Clutch.year(bird.layings, now: now)
        let eggs = (bird.eggs ?? []).sorted { $0.at > $1.at }
        let runs = Clutch.runs(bird.layings).reversed()
        return List {
            Section {
                BirdSwitch(all: birds, current: $current)
                HStack {
                    Figure(value: "\(year.eggs)個", caption: "この1年の卵", tint: year.eggs >= Clutch.yearMany ? Palette.sun : Palette.ink)
                    Figure(value: "\(year.runs)回", caption: "産んだ回数")
                    Figure(value: "\(year.weak)個", caption: "殻の弱い卵", tint: year.weak > 0 ? Palette.sun : Palette.ink)
                }
                Button { adding = true } label: { Label("卵を産んだ", systemImage: "plus.circle.fill") }
            }
            .listRowBackground(Palette.paper)

            Section {
                ForEach(BindingSign.all, id: \.self) { s in
                    Label(s, systemImage: "exclamationmark.triangle").font(.subheadline).foregroundStyle(Palette.ink)
                }
            } header: {
                Text("卵詰まりかも・すぐ病院へ")
            } footer: {
                Text("産卵中にこんなようすが見えたら、保温（28〜30℃）をして、鳥を診られる病院へ急いで連絡を。")
            }
            .listRowBackground(Palette.beak.opacity(0.08))

            ForEach(Array(runs.enumerated()), id: \.offset) { _, run in
                Section("\(Fmt.day(run.first))から・\(run.eggs.count)個") {
                    ForEach(eggs.filter { e in run.eggs.contains { $0.at == e.at } }.sorted { $0.at < $1.at }) { e in
                        Button { editing = e } label: {
                            HStack {
                                Image(systemName: e.shell == .good ? "oval.portrait.fill" : "oval.portrait")
                                    .foregroundStyle(e.shell == .good ? Palette.slate : Palette.beak)
                                Text(Fmt.day(e.at)).foregroundStyle(Palette.ink)
                                Text(Fmt.time(e.at)).font(.caption).foregroundStyle(.secondary)
                                Spacer()
                                if e.shell != .good { Text(e.shell.label).font(.caption).foregroundStyle(Palette.beak) }
                            }
                        }
                    }
                    .onDelete { idx in
                        let rows = eggs.filter { e in run.eggs.contains { $0.at == e.at } }.sorted { $0.at < $1.at }
                        idx.map { rows[$0] }.forEach { $0.modelContext?.delete($0) }
                    }
                }
                .listRowBackground(Palette.paper)
            }

            let sits = (bird.sittings ?? []).sorted { $0.from > $1.from }
            if !sits.isEmpty {
                Section("抱卵") {
                    ForEach(sits) { s in
                        Button { sitEdit = s } label: {
                            HStack {
                                Text(Fmt.day(s.from)).foregroundStyle(Palette.ink)
                                Text("〜 \(s.until.map(Fmt.day) ?? "いま")").foregroundStyle(.secondary)
                                Spacer()
                                Text("\(Days.between(s.from, s.until ?? now) + 1)日").font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .onDelete { idx in idx.map { sits[$0] }.forEach { $0.modelContext?.delete($0) } }
                }
                .listRowBackground(Palette.paper)
            }
        }
        .scrollContentBackground(.hidden)
        .sheet(isPresented: $adding) { EggSheet(bird: bird, egg: nil) }
        .sheet(item: $editing) { EggSheet(bird: bird, egg: $0) }
        .sheet(item: $sitEdit) { s in
            SpanSheet(title: "抱卵", from: Binding(get: { s.from }, set: { s.from = $0 }),
                      until: Binding(get: { s.until }, set: { s.until = $0 }),
                      remove: { s.modelContext?.delete(s) })
        }
    }
}

/// 卵詰まり（卵塞）を疑うようす。
enum BindingSign {
    static let all = [
        "いきんでいるのに卵が出てこない",
        "床のすみでうずくまって動かない",
        "ふくらんで目をつぶっている",
        "しっぽを上下にふって、肩で息をする",
        "足を引きずる・止まり木に止まれない",
    ]
}
