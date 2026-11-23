import SwiftData
import SwiftUI

/// ハリネズミの登録・編集。
struct HogEditor: View {
    let hog: Hedgehog?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Hedgehog.position) private var all: [Hedgehog]
    @AppStorage(Current.key) private var current = ""

    @State private var name = ""
    @State private var sex = HogSex.female
    @State private var knowsBirthday = false
    @State private var birthday = Calendar.current.date(byAdding: .month, value: -6, to: Date())!
    @State private var picture: Data?
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    PortraitPicker(data: $picture)
                }
                Section("名前") {
                    TextField("例：くり", text: $name)
                        .accessibilityIdentifier("hog-name")
                }
                Section("性別") {
                    Picker("性別", selection: $sex) {
                        ForEach(HogSex.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                Section {
                    Toggle("誕生日がわかる", isOn: $knowsBirthday)
                    if knowsBirthday {
                        DatePicker("誕生日", selection: $birthday, in: ...Date(), displayedComponents: .date)
                    }
                } footer: {
                    Text("大人（1歳から）になると、体重の増えすぎもお知らせします。")
                }
                if hog != nil {
                    Section {
                        Button("この子の記録をすべて消す", role: .destructive) { confirmDelete = true }
                    }
                }
            }
            .navigationTitle(hog == nil ? "うちの子を登録" : "うちの子を編集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .confirmationDialog("\(hog?.name ?? "")の温度・体重・お世話の記録がすべて消えます。", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("消す", role: .destructive) {
                    if let hog { context.delete(hog) }
                    dismiss()
                }
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        guard let hog else { return }
        name = hog.name
        sex = hog.sex
        picture = hog.picture
        if let b = hog.birthday {
            knowsBirthday = true
            birthday = b
        }
    }

    private func save() {
        let clean = name.trimmingCharacters(in: .whitespaces)
        let target: Hedgehog
        if let hog {
            target = hog
        } else {
            target = Hedgehog(name: clean, sex: sex, position: (all.map(\.position).max() ?? -1) + 1)
            context.insert(target)
            current = target.uid.uuidString
        }
        target.name = clean
        target.sex = sex
        target.birthday = knowsBirthday ? birthday : nil
        target.picture = picture
        dismiss()
    }
}

/// 上に並べる切りかえ（2匹以上のとき）。
struct HogSwitcher: View {
    let hogs: [Hedgehog]
    @Binding var current: String

    var body: some View {
        if hogs.count > 1 {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(hogs) { h in
                        let on = Current.pick(hogs, current)?.uid == h.uid
                        Button { current = h.uid.uuidString } label: {
                            HStack(spacing: 6) {
                                HogBadge(hog: h, size: 26)
                                Text(h.name).font(.subheadline.weight(on ? .bold : .regular))
                            }
                            .padding(.leading, 4).padding(.trailing, 12).padding(.vertical, 4)
                            .background(on ? Palette.acorn.opacity(0.18) : Palette.panel, in: Capsule())
                            .foregroundStyle(Palette.ink)
                        }
                        .accessibilityIdentifier("switch-\(h.name)")
                    }
                }
            }
        }
    }
}
