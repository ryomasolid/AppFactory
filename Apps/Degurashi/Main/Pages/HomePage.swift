import SwiftUI
import UniformTypeIdentifiers

/// 設定（おうち）。
struct HomePage: View {
    @EnvironmentObject private var binder: Binder
    @Environment(\.dismiss) private var dismiss
    @AppStorage("nudge.daily") private var daily = false
    @AppStorage("nudge.tooth") private var tooth = false
    @AppStorage("nudge.minute") private var minute = 20 * 60
    @AppStorage("nudge.weekday") private var weekday = 1
    @State private var degu: Degu?
    @State private var adding = false
    @State private var file: CrateFile?
    @State private var sending = false
    @State private var receiving = false
    @State private var result: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("デグーたち") {
                    ForEach(binder.degus) { d in
                        Button { degu = d } label: { HStack { DeguArt(coat: d.coat, tooth: .orange).frame(width: 40, height: 46); Text(d.name).foregroundStyle(Wood.ink); Spacer(); Text(d.coat.name).foregroundStyle(Wood.soft) } }.accessibilityIdentifier("degu-\(d.name)")
                    }
                    Button("デグーをふやす") { adding = true }
                }
                Section("お知らせ") {
                    Toggle("毎日のひとこと", isOn: bell($daily))
                    Toggle("週に一度の歯チェック", isOn: bell($tooth))
                    if daily || tooth {
                        DatePicker("時刻", selection: Binding(get: { Calendar.current.startOfDay(for: Date()).addingTimeInterval(Double(minute) * 60) }, set: { let c = Calendar.current.dateComponents([.hour, .minute], from: $0); minute = c.hour! * 60 + c.minute!; plan() }), displayedComponents: .hourAndMinute)
                    }
                    if tooth {
                        Picker("歯チェックの曜日", selection: $weekday) { ForEach(1..<8, id: \.self) { Text(["日", "月", "火", "水", "木", "金", "土"][$0 - 1] + "曜日").tag($0) } }.onChange(of: weekday) { plan() }
                    }
                }
                Section {
                    Button("日記帳を書き出す") { do { file = CrateFile(try binder.pack()); sending = true } catch { result = "書き出せませんでした。" } }
                    Button("書き出した日記帳を読む") { receiving = true }
                } header: { Text("機種変更のとき") } footer: { Text("写真も入った1つのファイルになります。読むと、同じ日のページは置きかわります。") }
                Section {
                    Link("プライバシーポリシー", destination: URL(string: "https://ryomasolid.github.io/privacy-degurashi.html")!)
                    Link("サポート", destination: URL(string: "https://ryomasolid.github.io/support-degurashi.html")!)
                } footer: { Text("お知らせと食べもの早見は一般的な目安で、診断ではありません。気になるときは、デグーを診られる動物病院に相談してください。") }
            }
            .scrollContentBackground(.hidden).background(Wood.paper)
            .navigationTitle("おうち").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("閉じる") { dismiss() }.accessibilityIdentifier("home-close") }
        }
        .tint(Wood.rust)
        .sheet(item: $degu) { DeguForm(degu: $0) }
        .sheet(isPresented: $adding) { DeguForm(degu: nil) }
        .fileExporter(isPresented: $sending, document: file, contentType: .json, defaultFilename: "degurashi-\(DayKey.of(Date()))") { r in
            switch r { case .success: result = "書き出しました。"; case .failure: result = "書き出せませんでした。" }
        }
        .fileImporter(isPresented: $receiving, allowedContentTypes: [.json]) { r in
            guard case let .success(url) = r else { return }
            let access = url.startAccessingSecurityScopedResource()
            do { try binder.unpack(Data(contentsOf: url)); result = "読みこみました。" } catch { result = "でぐらしの日記帳ではないようです。" }
            if access { url.stopAccessingSecurityScopedResource() }
        }
        .alert(result ?? "", isPresented: Binding(get: { result != nil }, set: { if !$0 { result = nil } })) { Button("OK") {} }
    }

    private func plan() { Nudge.plan(daily: daily, minute: minute, tooth: tooth, weekday: weekday) }

    private func bell(_ value: Binding<Bool>) -> Binding<Bool> {
        Binding(get: { value.wrappedValue }, set: { want in
            Task {
                if want, await !Nudge.ask() { result = "iPhone の設定で、でぐらしの通知を許可してください。"; return }
                value.wrappedValue = want
                plan()
            }
        })
    }
}

struct CrateFile: FileDocument {
    static var readableContentTypes: [UTType] = [.json]
    private var body: Data
    init(_ body: Data) { self.body = body }
    init(configuration: ReadConfiguration) throws { body = configuration.file.regularFileContents ?? .init() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: body) }
}

struct DeguForm: View {
    var degu: Degu?
    @EnvironmentObject private var binder: Binder
    @Environment(\.dismiss) private var dismiss
    @State private var draft = Degu(name: "")
    @State private var hasBorn = false
    @State private var born = Date()
    @State private var asking = false

    /// 名前はグラフの見出しにも使うので、同じ名前は登録できない。
    private var name: String { draft.name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var taken: Bool { binder.degus.contains { $0.name == name && $0.id != degu?.id } }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DeguArt(coat: draft.coat, tooth: .orange).frame(height: 170).frame(maxWidth: .infinity).listRowBackground(Wood.grass)
                    TextField("名前", text: $draft.name).font(.title3.bold()).accessibilityIdentifier("degu-name")
                    if taken { Text("同じ名前の子がいます").font(.caption).foregroundStyle(Wood.stop) }
                    Picker("毛の色", selection: $draft.coat) { ForEach(Coat.allCases) { Text($0.name).tag($0) } }
                }
                Section {
                    Toggle("生まれた日がわかる", isOn: $hasBorn)
                    if hasBorn { DatePicker("生まれた日", selection: $born, in: ...Date(), displayedComponents: .date) }
                } footer: { Text("6か月までは歯の色がうすいので、生まれた日を入れると正しくお知らせできます。") }
                if degu != nil { Button("この子を消す", role: .destructive) { asking = true } }
            }
            .navigationTitle(degu == nil ? "デグーを登録" : "プロフィール").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("登録") {
                        draft.name = name
                        draft.born = hasBorn ? born : nil
                        binder.save(draft)
                        dismiss()
                    }
                    .bold().disabled(name.isEmpty || taken).accessibilityIdentifier("degu-save")
                }
            }
            .confirmationDialog(binder.degus.count == 1 ? "日記もすべて消えます。元にもどせません。" : "この子の歯・体重の記録が消えます。日記のひとことと写真は残ります。", isPresented: $asking, titleVisibility: .visible) {
                Button("消す", role: .destructive) { dismiss(); if let degu { binder.remove(degu) } }
            }
        }
        .tint(Wood.rust)
        .onAppear { if let degu { draft = degu; if let b = degu.born { hasBorn = true; born = b } } }
    }
}
