import SwiftData
import SwiftUI

/// うさぎの登録・編集。
struct BunnyForm: View {
    let bunny: Bunny?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Bunny.order) private var all: [Bunny]
    @AppStorage(Current.key) private var currentID = ""

    @State private var name = ""
    @State private var breed = Breed.netherlandDwarf
    @State private var sex = Sex.unknown
    @State private var knowsBirthday = false
    @State private var born = Date()
    @State private var came = Date()
    @State private var neutered = false
    @State private var photo: Data?
    @State private var ownPellet = false
    @State private var pelletText = ""
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("名前", text: $name)
                        .accessibilityIdentifier("bunny-name")
                    Picker("品種", selection: $breed) {
                        ForEach(Breed.allCases) { Text($0.label).tag($0) }
                    }
                    Picker("性別", selection: $sex) {
                        ForEach(Sex.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Toggle("避妊・去勢ずみ", isOn: $neutered)
                }
                Section {
                    Toggle("誕生日がわかる", isOn: $knowsBirthday)
                    if knowsBirthday {
                        DatePicker("誕生日", selection: $born, in: ...Date(), displayedComponents: .date)
                    }
                    DatePicker("うちに来た日", selection: $came, in: ...Date(), displayedComponents: .date)
                } footer: {
                    Text("誕生日がわからないときは、うちに来た日から年齢の目安を出します。")
                }
                Section {
                    PhotoField(prompt: "顔の写真をえらぶ", data: $photo, round: true)
                }
                Section {
                    Toggle("ペレットの量を自分で決める", isOn: $ownPellet)
                    if ownPellet {
                        HStack {
                            TextField("1日の量", text: $pelletText).keyboardType(.decimalPad)
                            Text("g")
                        }
                    }
                } footer: {
                    Text("オフのときは、年齢と体重から目安（おとなは体重の1.5%）を出します。")
                }
                if bunny != nil {
                    Section {
                        Button("この子の記録を消す", role: .destructive) { confirmDelete = true }
                    }
                }
            }
            .navigationTitle(bunny == nil ? "うさぎを登録" : "プロフィール")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .confirmationDialog("\(bunny?.name ?? "")の記録をすべて消します。もとに戻せません。", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("消す", role: .destructive) {
                    if let bunny { context.delete(bunny) }
                    dismiss()
                }
            }
            .onAppear(perform: fill)
        }
    }

    private func fill() {
        guard let b = bunny else { return }
        name = b.name
        breed = b.breed
        sex = b.sex
        knowsBirthday = b.bornOn != nil
        born = b.bornOn ?? Date()
        came = b.cameOn
        neutered = b.neutered
        photo = b.photo
        ownPellet = b.pelletGramsOverride != nil
        pelletText = b.pelletGramsOverride.map { Num.text($0) } ?? ""
    }

    private func save() {
        let target = bunny ?? {
            let b = Bunny(name: "", breed: breed, order: (all.map(\.order).max() ?? -1) + 1)
            context.insert(b)
            return b
        }()
        target.name = name.trimmingCharacters(in: .whitespaces)
        target.breed = breed
        target.sex = sex
        target.bornOn = knowsBirthday ? born : nil
        target.cameOn = came
        target.neutered = neutered
        target.photo = photo
        target.pelletGramsOverride = ownPellet ? Num.read(pelletText) : nil
        if bunny == nil { currentID = target.key.uuidString }
        dismiss()
    }
}
