import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Bird.addedAt) private var birds: [Bird]
    @State private var editing: Bird?
    @State private var adding = false
    @State private var file: BackupFile?
    @State private var exporting = false
    @State private var importing = false
    @State private var message: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("オカメたち") {
                    ForEach(birds) { b in
                        Button { editing = b } label: {
                            HStack { CockatielView(crest: .soft, plumage: b.plumage).frame(width: 44, height: 44); Text(b.name); Spacer(); Text(b.plumage.label).foregroundStyle(.secondary) }
                        }
                        .foregroundStyle(Ink.text)
                    }
                    Button("もう1羽登録する") { adding = true }
                }
                Section("お知らせ") { ForEach(Chime.allCases, id: \.self) { ChimeRow(chime: $0) } }
                Section {
                    Button("データを書き出す") {
                        do { file = BackupFile(data: try Backup.pack(ctx)); exporting = true } catch { message = "書き出せませんでした。" }
                    }
                    Button("データを読みこむ") { importing = true }
                } header: { Text("機種変更・バックアップ") } footer: { Text("写真と記録を1つのファイルにします。読みこむと、おなじ日の日記はファイルの内容に置きかわります。") }
                Section {
                    Link("プライバシーポリシー", destination: URL(string: "https://ryomasolid.github.io/privacy-tosakadiary.html")!)
                    Link("サポート", destination: URL(string: "https://ryomasolid.github.io/support-tosakadiary.html")!)
                } footer: { Text("アプリに出るお知らせは一般的な目安で、診断ではありません。気になるときは、鳥を診られる動物病院に相談してください。") }
            }
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("閉じる") { dismiss() }.accessibilityIdentifier("settings-close") } }
        }
        .tint(Ink.leaf)
        .sheet(item: $editing) { BirdForm(bird: $0) }
        .sheet(isPresented: $adding) { BirdForm(bird: nil) }
        .fileExporter(isPresented: $exporting, document: file, contentType: .json, defaultFilename: "tosaka-\(Date().jp("yyyyMMdd"))") { r in
            if case .success = r { message = "書き出しました。" } else { message = "書き出せませんでした。" }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { r in
            guard case .success(let url) = r else { return }
            let open = url.startAccessingSecurityScopedResource()
            defer { if open { url.stopAccessingSecurityScopedResource() } }
            do { try Backup.unpack(Data(contentsOf: url), into: ctx); message = "読みこみました。" } catch { ctx.rollback(); message = "とさか日記のファイルではないようです。" }
        }
        .alert(message ?? "", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) { Button("OK") {} }
    }
}

private struct ChimeRow: View {
    var chime: Chime
    @AppStorage private var on: Bool
    @AppStorage private var minute: Int
    @State private var refused = false

    init(chime: Chime) {
        self.chime = chime
        _on = AppStorage(wrappedValue: false, chime.onKey)
        _minute = AppStorage(wrappedValue: chime.firstMinute, chime.minuteKey)
    }

    var body: some View {
        Toggle(chime.title, isOn: Binding(get: { on }, set: { want in
            guard want else { on = false; chime.apply(); return }
            Task { if await Chime.permit() { on = true; chime.apply() } else { refused = true } }
        }))
        .alert("iPhone の設定で、とさか日記の通知を許可してください。", isPresented: $refused) { Button("OK") {} }
        if on {
            DatePicker("時刻", selection: Binding(
                get: { Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: Date())! },
                set: { let c = Calendar.current.dateComponents([.hour, .minute], from: $0); minute = c.hour! * 60 + c.minute!; chime.apply() }
            ), displayedComponents: .hourAndMinute)
        }
    }
}

struct BirdForm: View {
    var bird: Bird?
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @AppStorage("current") private var current = ""
    @State private var name = ""
    @State private var plumage = Plumage.normal
    @State private var hatched = Date()
    @State private var knowsHatched = false
    @State private var welcomed = Date()
    @State private var knowsWelcomed = false
    @State private var erasing = false

    private var clean: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                CockatielView(crest: .up, plumage: plumage).frame(height: 160).frame(maxWidth: .infinity).listRowBackground(Ink.lemon.opacity(0.5))
                TextField("なまえ", text: $name).accessibilityIdentifier("bird-name")
                Picker("羽の色", selection: $plumage) { ForEach(Plumage.allCases) { Text($0.label).tag($0) } }
                Toggle("誕生日がわかる", isOn: $knowsHatched)
                if knowsHatched { DatePicker("誕生日", selection: $hatched, in: ...Date(), displayedComponents: .date) }
                Toggle("おむかえした日を入れる", isOn: $knowsWelcomed)
                if knowsWelcomed { DatePicker("おむかえした日", selection: $welcomed, in: ...Date(), displayedComponents: .date) }
                if bird != nil { Section { Button("この子の記録をすべて消す", role: .destructive) { erasing = true } } }
            }
            .navigationTitle(bird == nil ? "オカメを登録" : "プロフィール")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存", action: save).bold().disabled(clean.isEmpty).accessibilityIdentifier("bird-save") }
            }
            .confirmationDialog("日記・写真・パニックの記録がすべて消えます。元にはもどせません。", isPresented: $erasing, titleVisibility: .visible) {
                Button("すべて消す", role: .destructive) {
                    guard let bird else { return }
                    dismiss()
                    Task { try? await Task.sleep(for: .seconds(0.6)); ctx.erase(bird) }
                }
            }
        }
        .tint(Ink.leaf)
        .onAppear {
            guard let bird else { return }
            (name, plumage) = (bird.name, bird.plumage)
            if let d = bird.hatched { hatched = d; knowsHatched = true }
            if let d = bird.welcomed { welcomed = d; knowsWelcomed = true }
        }
    }

    private func save() {
        let b = bird ?? Bird(name: clean, plumage: plumage)
        (b.name, b.plumageRaw) = (clean, plumage.rawValue)
        b.hatched = knowsHatched ? hatched : nil
        b.welcomed = knowsWelcomed ? welcomed : nil
        if bird == nil { ctx.insert(b); current = b.id.uuidString }
        try? ctx.save()
        dismiss()
    }
}
