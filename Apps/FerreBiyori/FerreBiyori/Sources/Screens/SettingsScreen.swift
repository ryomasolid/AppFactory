import SwiftData
import SwiftUI

struct SettingsScreen: View {
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Ferret.position) private var ferrets: [Ferret]
    @AppStorage(Bell.choresKey) private var bellChores = false
    @AppStorage(Bell.diaryKey) private var bellDiary = false
    @AppStorage(Bell.diaryMinuteKey) private var minute = 21 * 60
    @State private var editing: Ferret?
    @State private var adding = false
    @State private var file: ArchiveFile?
    @State private var exporting = false
    @State private var importing = false
    @State private var message: String?

    private var time: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: Date())!
        } set: { d in
            let c = Calendar.current.dateComponents([.hour, .minute], from: d)
            minute = (c.hour ?? 21) * 60 + (c.minute ?? 0)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("うちの子") {
                    ForEach(ferrets) { f in
                        Button { editing = f } label: {
                            HStack {
                                Portrait(ferret: f, size: 36)
                                Text(f.name).foregroundStyle(Ink.text)
                                Spacer()
                                Text(f.coat.label).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    Button("もう1匹登録する", systemImage: "plus") { adding = true }
                }
                Section {
                    Toggle("お世話の予定日（朝9時）", isOn: $bellChores)
                    Toggle("日記を書いていない日", isOn: $bellDiary)
                    if bellDiary { DatePicker("時刻", selection: time, displayedComponents: .hourAndMinute) }
                } header: { Text("お知らせ") } footer: { Text("お世話は、前回の日を入れたものだけお知らせします。") }
                Section {
                    Button("データを書き出す", systemImage: "square.and.arrow.up") {
                        do {
                            file = ArchiveFile(data: try Archive(from: ctx).encoded())
                            exporting = true
                        } catch { message = "書き出せませんでした。" }
                    }
                    Button("データを読みこむ", systemImage: "square.and.arrow.down") { importing = true }
                } header: { Text("機種変更・バックアップ") } footer: { Text("写真もふくみます。読みこむと、同じ日のページはファイルの内容に置きかわります。") }
                Section {
                    Link("プライバシーポリシー", destination: URL(string: "https://ryomasolid.github.io/privacy-ferrebiyori.html")!)
                    Link("サポート", destination: URL(string: "https://ryomasolid.github.io/support-ferrebiyori.html")!)
                } footer: {
                    Text("記録と写真は、この iPhone の中だけに保存します。表示する注意は一般的な目安で、診断ではありません。")
                }
            }
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("閉じる") { dismiss() }.accessibilityIdentifier("settings-close") }
            .sheet(item: $editing) { FerretEditor(ferret: $0) }
            .sheet(isPresented: $adding) { FerretEditor(ferret: nil) }
            .onChange(of: bellChores) { _, on in turned(on) { bellChores = false } }
            .onChange(of: bellDiary) { _, on in turned(on) { bellDiary = false } }
            .onChange(of: minute) { _, _ in Task { await Bell.reset(ctx) } }
            .fileExporter(isPresented: $exporting, document: file, contentType: .json, defaultFilename: "ferrebiyori") { r in
                file = nil
                if case .success = r { message = "書き出しました。" }
            }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { load($0) }
            .alert(message ?? "", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {}
        }
    }

    private func turned(_ on: Bool, off: @escaping () -> Void) {
        Task {
            if on, !(await Bell.ask()) {
                off()
                message = "iPhone の「設定」→「通知」で、ふぇれびよりの通知を許可してください。"
            }
            await Bell.reset(ctx)
        }
    }

    private func load(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else { return }
        let opened = url.startAccessingSecurityScopedResource()
        defer { if opened { url.stopAccessingSecurityScopedResource() } }
        do {
            try Archive.decoded(Data(contentsOf: url)).merge(into: ctx)
            message = "読みこみました。"
        } catch {
            ctx.rollback()
            message = "読みこめませんでした。ふぇれびよりで書き出したファイルを選んでください。"
        }
    }
}

struct FerretEditor: View {
    let ferret: Ferret?
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @Query private var everyone: [Ferret]
    @AppStorage("chosenFerret") private var chosen = ""
    @State private var name: String
    @State private var coat: Coat
    @State private var isMale: Bool
    @State private var hasBirthday: Bool
    @State private var birthday: Date
    @State private var hasWelcomed: Bool
    @State private var welcomed: Date
    @State private var portrait: Data?
    @State private var confirming = false

    init(ferret: Ferret?) {
        self.ferret = ferret
        _name = State(initialValue: ferret?.name ?? "")
        _coat = State(initialValue: ferret?.coat ?? .sable)
        _isMale = State(initialValue: ferret?.isMale ?? true)
        _hasBirthday = State(initialValue: ferret?.birthday != nil)
        _birthday = State(initialValue: ferret?.birthday ?? Date())
        _hasWelcomed = State(initialValue: ferret?.welcomed != nil)
        _welcomed = State(initialValue: ferret?.welcomed ?? Date())
        _portrait = State(initialValue: ferret?.portrait)
    }

    private var clean: String { name.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        PhotoPick(data: $portrait, longSide: 600) {
                            VStack(spacing: 8) {
                                if let portrait, let ui = UIImage(data: portrait) {
                                    Image(uiImage: ui).resizable().scaledToFill().frame(width: 110, height: 110).clipShape(Circle())
                                } else {
                                    FerretFace(coat: coat, size: 110)
                                }
                                Text("写真をえらぶ").font(.caption)
                            }
                        }
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }
                Section {
                    TextField("名前", text: $name).accessibilityIdentifier("ferret-name")
                    Picker("性別", selection: $isMale) {
                        Text("男の子").tag(true)
                        Text("女の子").tag(false)
                    }
                    .pickerStyle(.segmented)
                    Picker("毛色", selection: $coat) { ForEach(Coat.allCases) { Text($0.label).tag($0) } }
                }
                Section {
                    Toggle("誕生日を入れる", isOn: $hasBirthday)
                    if hasBirthday { DatePicker("誕生日", selection: $birthday, in: ...Date(), displayedComponents: .date) }
                    Toggle("お迎えした日を入れる", isOn: $hasWelcomed)
                    if hasWelcomed { DatePicker("お迎えした日", selection: $welcomed, in: ...Date(), displayedComponents: .date) }
                }
                if ferret != nil {
                    Button("この子の記録をすべて消す", role: .destructive) { confirming = true }
                }
            }
            .navigationTitle(ferret == nil ? "うちの子を登録" : "うちの子")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存") { save() }.disabled(clean.isEmpty).accessibilityIdentifier("ferret-save") }
            }
            .confirmationDialog("\(clean)の日記・写真・記録をすべて消します。元に戻せません。", isPresented: $confirming, titleVisibility: .visible) {
                Button("すべて消す", role: .destructive) {
                    guard let ferret else { return }
                    dismiss()
                    UserDefaults.standard.removeObject(forKey: PlayClock.key(ferret.id))
                    ctx.farewell(ferret)
                }
            }
        }
    }

    private func save() {
        let f = ferret ?? Ferret(name: clean, position: (everyone.map(\.position).max() ?? -1) + 1)
        f.name = clean
        f.coatRaw = coat.rawValue
        f.isMale = isMale
        f.birthday = hasBirthday ? birthday.midnight : nil
        f.welcomed = hasWelcomed ? welcomed.midnight : nil
        f.portrait = portrait
        if ferret == nil {
            ctx.insert(f)
            for c in Chore.starters(for: f.id) { ctx.insert(c) }
            chosen = f.id.uuidString
        }
        try? ctx.save()
        dismiss()
    }
}
