import SwiftData
import SwiftUI

/// 猫の登録と編集。
struct CatEditor: View {
    let cat: Cat?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Cat.order) private var cats: [Cat]
    @AppStorage(Picked.key) private var selected = ""
    @State private var name = ""
    @State private var sex = CatSex.female
    @State private var neutered = true
    @State private var knowsBirth = false
    @State private var born = Date()
    @State private var diet = Diet.dry
    @State private var photo: Data?
    @State private var confirm = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("名前", text: $name).accessibilityIdentifier("cat-name")
                    Picker("性別", selection: $sex) {
                        ForEach(CatSex.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Toggle("避妊・去勢ずみ", isOn: $neutered)
                } footer: {
                    Text("オスは尿道が細く、おしっこが出ないときは特に急ぎます。")
                }
                Section {
                    Toggle("誕生日がわかる", isOn: $knowsBirth)
                    if knowsBirth {
                        DatePicker("誕生日", selection: $born, in: ...Date(), displayedComponents: .date)
                    }
                    Picker("ふだんのごはん", selection: $diet) {
                        ForEach(Diet.allCases) { Text($0.label).tag($0) }
                    }
                } footer: {
                    Text("ごはんの水分によって、飲む水の量の目安を変えます。")
                }
                Section { PhotoChooser(jpeg: $photo) }
                if cat != nil {
                    Section {
                        Button("この猫の記録を消す", role: .destructive) { confirm = true }
                    }
                }
            }
            .navigationTitle(cat == nil ? "猫を登録" : "プロフィール")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存", action: save).disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .confirmationDialog("\(cat?.name ?? "")の記録をすべて消します。もとに戻せません。", isPresented: $confirm, titleVisibility: .visible) {
                Button("消す", role: .destructive) {
                    if let cat { context.delete(cat) }
                    dismiss()
                }
            }
            .onAppear {
                guard let c = cat else { return }
                name = c.name
                sex = c.sex
                neutered = c.neutered
                knowsBirth = c.bornOn != nil
                born = c.bornOn ?? Date()
                diet = c.diet
                photo = c.photo
            }
        }
    }

    private func save() {
        let target: Cat
        if let cat {
            target = cat
        } else {
            target = Cat(name: "", sex: sex, order: (cats.map(\.order).max() ?? -1) + 1)
            context.insert(target)
            selected = target.key.uuidString
        }
        target.name = name.trimmingCharacters(in: .whitespaces)
        target.sex = sex
        target.neutered = neutered
        target.bornOn = knowsBirth ? born : nil
        target.diet = diet
        target.photo = photo
        dismiss()
    }
}
