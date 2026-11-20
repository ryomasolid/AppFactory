import SwiftData
import SwiftUI

/// 「個体」タブ：段階ごとの一覧と追加。
struct RosterScreen: View {
    @Query(sort: \Grub.code) private var grubs: [Grub]
    @State private var path: [UUID] = []
    @State private var filter: Species?
    @State private var adding = false
    @State private var showGone = false

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if speciesInUse.count > 1 {
                    Picker("種類", selection: $filter) {
                        Text("すべて").tag(Species?.none)
                        ForEach(speciesInUse) { Text($0.label).tag(Species?.some($0)) }
                    }
                }
                ForEach(Stage.allCases.filter { $0 != .gone || showGone }) { stage in
                    let rows = shown.filter { $0.stage == stage }
                    if !rows.isEmpty {
                        Section("\(stage.label)（\(rows.count)）") {
                            ForEach(rows) { g in
                                NavigationLink(value: g.key) { RosterRow(grub: g) }
                            }
                        }
                    }
                }
                if grubs.contains(where: { $0.stage == .gone }) {
                    Toggle("飼育おわりも表示", isOn: $showGone)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.floor.ignoresSafeArea())
            .navigationTitle("個体")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { adding = true } label: { Image(systemName: "plus") }
                        .accessibilityIdentifier("add-grub")
                        .accessibilityLabel("追加")
                }
            }
            .navigationDestination(for: UUID.self) { key in
                if let g = grubs.first(where: { $0.key == key }) { GrubDetail(grub: g) }
            }
            .sheet(isPresented: $adding) { GrubForm(grub: nil) }
            .onAppear {
                if let code = Showcase.openCode, path.isEmpty, let g = grubs.first(where: { $0.code == code }) { path = [g.key] }
            }
        }
    }

    private var speciesInUse: [Species] { Species.allCases.filter { s in grubs.contains { $0.species == s } } }

    private var shown: [Grub] { filter.map { f in grubs.filter { $0.species == f } } ?? grubs }
}

private struct RosterRow: View {
    let grub: Grub

    var body: some View {
        HStack(spacing: 12) {
            GrubAvatar(grub: grub, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(grub.title).font(.body.bold().monospaced()).foregroundStyle(Palette.soil)
                Text([grub.species.label, grub.line].filter { !$0.isEmpty }.joined(separator: "・"))
                    .font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            if let g = grub.swapLine.last?.grams ?? nil {
                Text("\(Num.one(g))g").font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
            } else if let mm = grub.lengthMM {
                Text("\(Num.one(mm))mm").font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
            }
        }
    }
}
