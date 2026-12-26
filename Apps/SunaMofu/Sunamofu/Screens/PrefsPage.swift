import SwiftUI
import UniformTypeIdentifiers

struct PrefsPage: View {
    @Environment(Keeper.self) private var keeper
    @Environment(\.dismiss) private var dismiss
    @AppStorage("room.on") private var roomOn = false
    @AppStorage("room.hour") private var roomHour = 11
    @State private var target: Chin?
    @State private var adding = false
    @State private var out: Bundle1?
    @State private var saving = false
    @State private var loading = false
    @State private var note: String?

    var body: some View {
        NavigationStack {
            List {
                Section("チンチラ") {
                    ForEach(keeper.book.chins) { c in
                        Button { target = c } label: { HStack { ChinFace(fur: c.fur).frame(width: 40, height: 40); Text(c.name); Spacer(); Image(systemName: "pencil") } }.foregroundStyle(.primary)
                    }
                    Button("なかまを増やす") { adding = true }
                }
                Section {
                    Toggle("おへやの暑さチェック", isOn: Binding(get: { roomOn }, set: { want in
                        Task {
                            let ok = want ? await Bells.allow() : false
                            roomOn = ok
                            Bells.setRoom(on: ok, hour: roomHour)
                            if want, !ok { note = "iPhone の設定で、すなもふの通知を許可してください。" }
                        }
                    }))
                    if roomOn {
                        Picker("時刻", selection: $roomHour) { ForEach(6..<23, id: \.self) { Text("\($0)時").tag($0) } }
                            .onChange(of: roomHour) { Bells.setRoom(on: true, hour: roomHour) }
                    }
                } header: { Text("お知らせ") } footer: { Text("通知を許可すると、砂浴びが15分になったときもお知らせします。") }
                Section {
                    Button("記録をファイルに保存") { do { out = Bundle1(data: try keeper.parcel()); saving = true } catch { note = "保存できませんでした。" } }
                    Button("ファイルから記録をもどす") { loading = true }
                } header: { Text("引っこし") } footer: { Text("写真もふくめて1つのファイルにします。") }
                Section {
                    Link("プライバシーポリシー", destination: URL(string: "https://ryomasolid.github.io/privacy-sunamofu.html")!)
                    Link("サポート", destination: URL(string: "https://ryomasolid.github.io/support-sunamofu.html")!)
                } footer: { Text("暑さや体調のお知らせは一般的な目安で、診断ではありません。心配なときは、チンチラを診られる動物病院に相談してください。") }
            }
            .navigationTitle("設定").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("閉じる") { dismiss() }.accessibilityIdentifier("prefs-close") } }
        }
        .tint(Dust.slate)
        .sheet(item: $target) { ChinSheet(chin: $0) }
        .sheet(isPresented: $adding) { ChinSheet(chin: nil) }
        .fileExporter(isPresented: $saving, document: out, contentType: .json, defaultFilename: "sunamofu-\(ja(Date(), "yyyyMMdd"))") { if case .failure = $0 { note = "保存できませんでした。" } else { note = "保存しました。" } }
        .fileImporter(isPresented: $loading, allowedContentTypes: [.json]) { r in
            guard let url = try? r.get() else { return }
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            do { try keeper.open(parcel: Data(contentsOf: url)); note = "もどしました。" } catch { note = "すなもふのファイルではないようです。" }
        }
        .alert(note ?? "", isPresented: Binding(get: { note != nil }, set: { if !$0 { note = nil } })) { Button("OK") {} }
    }
}

struct Bundle1: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { .init(regularFileWithContents: data) }
}

struct ChinSheet: View {
    var chin: Chin?
    @Environment(Keeper.self) private var keeper
    @Environment(\.dismiss) private var dismiss
    @AppStorage("chin") private var picked = ""
    @State private var name = ""
    @State private var fur = Fur.standard
    @State private var known = false
    @State private var birthday = Date()
    @State private var asking = false

    var body: some View {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        NavigationStack {
            VStack(spacing: 18) {
                ChinFace(fur: fur).frame(width: 150, height: 150)
                TextField("なまえ", text: $name).font(.title2.bold()).multilineTextAlignment(.center).padding().background(.white, in: RoundedRectangle(cornerRadius: 18)).accessibilityIdentifier("chin-name")
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 104))]) {
                    ForEach(Fur.allCases, id: \.self) { f in
                        Button { fur = f } label: {
                            VStack(spacing: 2) { ChinFace(fur: f).frame(width: 44, height: 44); Text(f.rawValue).font(.caption2.bold()).lineLimit(1).minimumScaleFactor(0.7) }
                                .frame(maxWidth: .infinity, minHeight: 74).background(fur == f ? Dust.sand : .white, in: RoundedRectangle(cornerRadius: 16))
                        }
                        .buttonStyle(.plain).accessibilityAddTraits(fur == f ? .isSelected : [])
                    }
                }
                Toggle("誕生日がわかる", isOn: $known)
                if known { DatePicker("誕生日", selection: $birthday, in: ...Date(), displayedComponents: .date) }
                Spacer()
                if chin != nil { Button("この子と記録を消す", role: .destructive) { asking = true }.frame(minHeight: 44) }
            }
            .padding(20).background(Dust.back.ignoresSafeArea())
            .navigationTitle(chin == nil ? "はじめまして" : "プロフィール").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let new = Chin(id: chin?.id ?? UUID(), name: clean, fur: fur, birthday: known ? birthday : nil)
                        keeper.change { b in if let n = b.chins.firstIndex(where: { $0.id == new.id }) { b.chins[n] = new } else { b.chins.append(new) } }
                        if chin == nil { picked = new.id.uuidString }
                        dismiss()
                    }
                    .bold().disabled(clean.isEmpty).accessibilityIdentifier("chin-save")
                }
            }
            .confirmationDialog("写真・体重・砂浴びの記録がすべて消えます。元にもどせません。", isPresented: $asking, titleVisibility: .visible) {
                Button("すべて消す", role: .destructive) { if let chin { keeper.remove(chin: chin) }; dismiss() }
            }
        }
        .tint(Dust.slate)
        .onAppear { if let chin { name = chin.name; fur = chin.fur; if let d = chin.birthday { birthday = d; known = true } } }
    }
}
