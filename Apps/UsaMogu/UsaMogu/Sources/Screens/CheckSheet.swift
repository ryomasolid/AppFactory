import SwiftData
import SwiftUI

/// おなかチェックの入力。いつもどおりの選択が最初から入っていて、ちがうところだけ押せばよい。
struct CheckSheet: View {
    let bunny: Bunny
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var at = Date()
    @State private var appetite = Appetite.finished
    @State private var hay = HayIntake.usual
    @State private var droppings = Droppings.normal
    @State private var pee = Pee.normal
    @State private var memo = ""
    @State private var photo: Data?

    var body: some View {
        NavigationStack {
            Form {
                Section("ペレット") {
                    Chips(options: Appetite.allCases, label: \.label, idPrefix: "app", selection: $appetite)
                }
                Section("牧草") {
                    Chips(options: HayIntake.allCases, label: \.label, idPrefix: "hay", selection: $hay)
                }
                Section {
                    Chips(options: Droppings.allCases, label: \.label, idPrefix: "drop", selection: $droppings)
                } header: {
                    Text("うんち")
                } footer: {
                    Text("丸くて大きく、たくさん出ていれば元気のしるし。")
                }
                Section("おしっこ") {
                    Chips(options: Pee.allCases, label: \.label, idPrefix: "pee", selection: $pee)
                }
                Section {
                    DatePicker("時刻", selection: $at, in: ...Date())
                    TextField("メモ（いつもとちがうこと）", text: $memo, axis: .vertical)
                    PhotoField(prompt: "写真をつける", data: $photo)
                }
            }
            .navigationTitle("\(bunny.name)のおなか")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存", action: save) }
            }
        }
    }

    private func save() {
        let check = TummyCheck(at: at, appetite: appetite, hay: hay, droppings: droppings, pee: pee, bunny: bunny)
        check.memo = memo.trimmingCharacters(in: .whitespacesAndNewlines)
        check.photo = photo
        context.insert(check)
        dismiss()
    }
}

/// 押して1つえらぶボタンの並び。
struct Chips<Option: Hashable & Identifiable>: View where Option.ID == String {
    let options: [Option]
    let label: KeyPath<Option, String>
    let idPrefix: String
    @Binding var selection: Option

    var body: some View {
        FlowRows(spacing: 8) {
            ForEach(options) { option in
                let on = option == selection
                Button {
                    selection = option
                } label: {
                    Text(option[keyPath: label])
                        .font(.subheadline)
                        .padding(.vertical, 7)
                        .padding(.horizontal, 12)
                        .background(on ? Tone.carrot : Tone.carrot.opacity(0.1), in: Capsule())
                        .foregroundStyle(on ? Color.white : Tone.cocoa)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("\(idPrefix)-\(option.id)")
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(.vertical, 4)
    }
}

/// 横に並べて、はみ出したら次の行へ。
struct FlowRows: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0))
        let width = rows.map(\.width).max() ?? 0
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(width: bounds.width, subviews: subviews) {
            var x = bounds.minX
            for index in row.items {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var items: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrange(width: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = [Row()]
        for (i, view) in subviews.enumerated() {
            let size = view.sizeThatFits(.unspecified)
            let extra = rows[rows.count - 1].items.isEmpty ? size.width : rows[rows.count - 1].width + spacing + size.width
            if extra > width, !rows[rows.count - 1].items.isEmpty {
                rows.append(Row())
            }
            var row = rows[rows.count - 1]
            row.width = row.items.isEmpty ? size.width : row.width + spacing + size.width
            row.height = max(row.height, size.height)
            row.items.append(i)
            rows[rows.count - 1] = row
        }
        return rows
    }
}
