import SwiftData
import SwiftUI

/// 個体の登録（割り出しのときは何頭かまとめて）と編集。
struct GrubForm: View {
    let grub: Grub?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var all: [Grub]

    @State private var species = Species.ookuwa
    @State private var code = ""
    @State private var line = ""
    @State private var gender = Gender.unknown
    @State private var stage = Stage.l1
    @State private var hatched = Date()
    @State private var medium = Medium.fungus
    @State private var count = 1
    @State private var memo = ""
    @State private var photo: Data?
    @State private var askDelete = false
    @State private var loaded = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("種類", selection: $species) {
                        ForEach(Species.allCases) { Text($0.label).tag($0) }
                    }
                    .onChange(of: species) { _, s in
                        guard loaded else { return }
                        medium = s.usualMedium
                        if grub == nil { code = nextCode(for: s) }
                    }
                    TextField("個体番号", text: $code)
                        .accessibilityIdentifier("grub-code")
                    TextField("血統・産地（例：能勢YG 2026）", text: $line)
                        .accessibilityIdentifier("grub-line")
                    Picker("性別", selection: $gender) {
                        ForEach(Gender.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                Section {
                    Picker("いまの段階", selection: $stage) {
                        ForEach(Stage.allCases.filter { $0 != .gone || grub != nil }) { Text($0.label).tag($0) }
                    }
                    DatePicker("ふ化（割り出し）した日", selection: $hatched, in: ...Date(), displayedComponents: .date)
                    Picker("エサ", selection: $medium) {
                        ForEach(Medium.allCases) { Text($0.label).tag($0) }
                    }
                } footer: {
                    Text("ふ化した日から、蛹になる時期の目安を出します。")
                }
                if grub == nil {
                    Section {
                        Stepper("まとめて \(count) 頭", value: $count, in: 1...30)
                            .accessibilityIdentifier("grub-count")
                    } footer: {
                        Text("割り出しでたくさん出たときは、番号を続けてまとめて登録できます。")
                    }
                }
                Section {
                    PhotoRow(data: $photo)
                    TextField("メモ", text: $memo, axis: .vertical)
                }
                if grub != nil {
                    Section {
                        Button("この個体を削除", role: .destructive) { askDelete = true }
                    }
                }
            }
            .navigationTitle(grub == nil ? "個体を登録" : "個体を編集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存", action: save).disabled(code.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .confirmationDialog("\(grub?.code ?? "") の記録をすべて削除します。もとに戻せません。", isPresented: $askDelete, titleVisibility: .visible) {
                Button("削除", role: .destructive) {
                    if let grub { context.delete(grub) }
                    dismiss()
                }
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        if let g = grub {
            species = g.species
            code = g.code
            line = g.line
            gender = g.gender
            stage = g.stage
            hatched = g.hatchedOn
            medium = g.medium
            memo = g.memo
            photo = g.photo
        } else {
            code = nextCode(for: species)
            medium = species.usualMedium
            line = all.max { $0.createdAt < $1.createdAt }?.line ?? ""
        }
        DispatchQueue.main.async { loaded = true }
    }

    /// 「OK-07」のような、まだ使っていない次の番号。
    func nextCode(for s: Species, skip: Int = 0) -> String {
        let used = all.filter { $0.code.hasPrefix(s.tag + "-") }.compactMap { Int($0.code.dropFirst(s.tag.count + 1)) }
        let n = (used.max() ?? 0) + 1 + skip
        return String(format: "%@-%02d", s.tag, n)
    }

    private func save() {
        let trimmed = code.trimmingCharacters(in: .whitespaces)
        if let g = grub {
            if g.stage != stage { g.stageSince = Date() }
            g.species = species
            g.code = trimmed
            g.line = line
            g.gender = gender
            g.stage = stage
            g.hatchedOn = hatched
            g.medium = medium
            g.memo = memo
            g.photo = photo
        } else {
            for i in 0..<count {
                let c = i == 0 ? trimmed : numbered(trimmed, plus: i)
                let g = Grub(code: c, species: species, line: line, gender: gender, stage: stage, hatchedOn: hatched, stageSince: Date())
                g.medium = medium
                g.memo = memo
                if i == 0 { g.photo = photo }
                context.insert(g)
            }
        }
        dismiss()
    }

    /// 「OK-07」→「OK-08」。数字で終わらなければ「-2」をつける。
    private func numbered(_ base: String, plus: Int) -> String {
        let digits = base.reversed().prefix { $0.isNumber }
        guard !digits.isEmpty, let n = Int(String(digits.reversed())) else { return "\(base)-\(plus + 1)" }
        let head = base.dropLast(digits.count)
        return String(head) + String(format: "%0\(digits.count)d", n + plus)
    }
}
