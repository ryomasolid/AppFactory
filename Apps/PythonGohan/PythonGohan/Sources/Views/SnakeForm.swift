import SwiftData
import SwiftUI

/// ヘビの登録・編集。
struct SnakeForm: View {
    let snake: Snake?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Snake.order) private var all: [Snake]
    @AppStorage(Chosen.key) private var chosen = ""

    @State private var name = ""
    @State private var morph = ""
    @State private var sex = SnakeSex.unknown
    @State private var knowsHatch = false
    @State private var hatched = Calendar.current.date(byAdding: .year, value: -1, to: Date())!
    @State private var gramsText = ""
    @State private var photo: Data?
    @State private var askDelete = false

    var body: some View {
        NavigationStack {
            Form {
                Section { PhotoChooser(data: $photo) }
                Section("名前") {
                    TextField("例：きなこ", text: $name).accessibilityIdentifier("snake-name")
                }
                Section {
                    TextField("例：パステル、モハベ、ノーマル", text: $morph).accessibilityIdentifier("snake-morph")
                } header: {
                    Text("モルフ（なくてもOK）")
                }
                Section("性別") {
                    Picker("性別", selection: $sex) {
                        ForEach(SnakeSex.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                Section {
                    Toggle("ふ化した日がわかる", isOn: $knowsHatch)
                    if knowsHatch {
                        DatePicker("ふ化した日", selection: $hatched, in: ...Date(), displayedComponents: .date)
                    }
                }
                if snake == nil {
                    Section {
                        HStack {
                            TextField("いまの体重", text: $gramsText).keyboardType(.numberPad).accessibilityIdentifier("first-grams")
                            Text("g").foregroundStyle(.secondary)
                        }
                    } footer: {
                        Text("体重から、ごはんの間隔（5〜14日）と餌の大きさの目安を出します。")
                    }
                } else {
                    Section {
                        Button("この子の記録をすべて消す", role: .destructive) { askDelete = true }
                    }
                }
            }
            .navigationTitle(snake == nil ? "ヘビを登録" : "ヘビを編集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存", action: save).disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .confirmationDialog("\(snake?.name ?? "")のごはん・脱皮・体重の記録がすべて消えます。", isPresented: $askDelete, titleVisibility: .visible) {
                Button("消す", role: .destructive) {
                    if let snake { context.delete(snake) }
                    dismiss()
                }
            }
            .onAppear {
                guard let snake else { return }
                name = snake.name
                morph = snake.morph
                sex = snake.sex
                photo = snake.photo
                if let h = snake.hatchedOn { knowsHatch = true; hatched = h }
            }
        }
    }

    private func save() {
        let target: Snake
        if let snake {
            target = snake
        } else {
            target = Snake(name: "", order: (all.map(\.order).max() ?? -1) + 1)
            context.insert(target)
            if let g = Num.read(gramsText), g > 10 { context.insert(Weigh(grams: g, snake: target)) }
            chosen = target.uid.uuidString
        }
        target.name = name.trimmingCharacters(in: .whitespaces)
        target.morph = morph.trimmingCharacters(in: .whitespaces)
        target.sex = sex
        target.hatchedOn = knowsHatch ? hatched : nil
        target.photo = photo
        dismiss()
    }
}

/// はじめて開いたとき。
struct FirstRun: View {
    @State private var adding = false

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            CoiledPython()
                .frame(width: 160, height: 160)
                .padding(24)
                .background(Theme.card, in: Circle())
            Text("パイソンごはん").font(.largeTitle.bold()).foregroundStyle(Theme.bark)
            Text("ごはん・拒食・脱皮・体重を記録して、\n「この拒食は心配？」を体重の減り方で\nわかるようにするアプリです。")
                .font(.callout).multilineTextAlignment(.center).foregroundStyle(.secondary)
            Spacer()
            Button { adding = true } label: {
                Text("ヘビを登録する").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal, 32)
            .accessibilityIdentifier("begin")
            Text("記録はこの iPhone の中だけに保存されます。").font(.footnote).foregroundStyle(.secondary).padding(.bottom, 14)
        }
        .frame(maxWidth: .infinity)
        .background(Theme.sand.ignoresSafeArea())
        .sheet(isPresented: $adding) { SnakeForm(snake: nil) }
    }
}
