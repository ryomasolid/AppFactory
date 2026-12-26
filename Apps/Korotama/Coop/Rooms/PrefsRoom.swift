import SwiftUI
import UniformTypeIdentifiers

struct PrefsRoom: View {
    @Environment(CoopBook.self) private var coop
    @Environment(\.dismiss) private var dismiss
    @AppStorage("chirp.eggs") private var eggs = false
    @AppStorage("chirp.eggs.at") private var at = 1080
    @AppStorage("chirp.light") private var light = false
    @AppStorage("chirp.hatch") private var hatch = false
    @State private var out: ParcelFile?
    @State private var exporting = false
    @State private var importing = false
    @State private var waiting: Data?
    @State private var word: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("お知らせ") {
                    Toggle("たまごひろい", isOn: gate($eggs)).accessibilityIdentifier("bell-eggs")
                    if eggs { DatePicker("時刻", selection: Binding(get: { Date().dawn.addingTimeInterval(Double(at) * 60) }, set: { let c = Date.cal.dateComponents([.hour, .minute], from: $0); at = c.hour! * 60 + c.minute!; Chirp.reset(coop.data) }), displayedComponents: .hourAndMinute) }
                    Toggle("暗くする時間", isOn: gate($light))
                    Toggle("検卵・ふ化の日", isOn: gate($hatch))
                }
                Section {
                    Button("ファイルに保存する") { do { out = ParcelFile(raw: try coop.pack()); exporting = true } catch { word = "保存できませんでした。" } }
                    Button("ファイルからもどす") { importing = true }
                } header: { Text("機種変更のとき") } footer: { Text("写真も入った1つのファイルになります。もどすと、いまの記録とまるごと入れかわります。") }
                Section {
                    Link("プライバシーポリシー", destination: URL(string: "https://ryomasolid.github.io/privacy-korotama.html")!)
                    Link("サポート", destination: URL(string: "https://ryomasolid.github.io/support-korotama.html")!)
                } footer: { Text("アプリのお知らせは一般的なめやすで、診断ではありません。ようすがおかしいときは、鳥を診られる動物病院に相談してください。") }
            }
            .navigationTitle("設定").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("閉じる") { dismiss() }.accessibilityIdentifier("prefs-close") }
        }
        .fileExporter(isPresented: $exporting, document: out, contentType: .json, defaultFilename: "korotama-\(Date().key)") { r in if case .success = r { word = "保存しました。" } else { word = "保存できませんでした。" } }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { r in
            guard case let .success(u) = r else { return }
            let open = u.startAccessingSecurityScopedResource()
            waiting = try? Data(contentsOf: u)
            if open { u.stopAccessingSecurityScopedResource() }
            if waiting == nil { word = "ファイルを開けませんでした。" }
        }
        .confirmationDialog("いまの記録を、ファイルの中身と入れかえますか？", isPresented: Binding(get: { waiting != nil }, set: { if !$0 { waiting = nil } }), titleVisibility: .visible, presenting: waiting) { d in
            Button("入れかえる", role: .destructive) { do { try coop.unpack(d); Chirp.reset(coop.data); word = "記録をもどしました。" } catch { word = "ころたまのファイルではないようです。" } }
        }
        .alert(word ?? "", isPresented: Binding(get: { word != nil }, set: { if !$0 { word = nil } })) { Button("OK") {} }
    }

    private func gate(_ b: Binding<Bool>) -> Binding<Bool> {
        Binding(get: { b.wrappedValue }, set: { v in Task { if v, await !Chirp.ask() { word = "iPhone の「設定」で、ころたまの通知を許可してください。" } else { b.wrappedValue = v; Chirp.reset(coop.data) } } })
    }
}

struct ParcelFile: FileDocument {
    static let readableContentTypes = [UTType.json]
    let raw: Data
    init(raw: Data) { self.raw = raw }
    init(configuration c: ReadConfiguration) throws { raw = c.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: raw) }
}
