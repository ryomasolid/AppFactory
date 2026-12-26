import SwiftData
import SwiftUI

struct PrefsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Dragon.joined) private var dragons: [Dragon]
    @AppStorage("chosen") private var chosen = ""
    @AppStorage("bell.daily") private var daily = false
    @AppStorage("bell.lamp") private var lamp = false
    @AppStorage("bell.minute") private var minute = 19 * 60
    @State private var open: Dragon?
    @State private var adding = false
    @State private var file: ArchiveFile?
    @State private var saving = false
    @State private var loading = false
    @State private var say: String?

    var body: some View {
        NavigationStack {
            List {
                Section("フトアゴ") {
                    ForEach(dragons) { d in
                        HStack {
                            Button { chosen = d.uid.uuidString } label: {
                                HStack { DragonArt(morph: d.morph, mood: .calm).frame(width: 52, height: 42); Text(d.name).font(.headline); if (dragons.first { $0.uid.uuidString == chosen } ?? dragons.first) === d { Image(systemName: "checkmark").foregroundStyle(Desert.clay) } }
                            }
                            .foregroundStyle(Desert.ink)
                            Spacer()
                            Button("プロフィール") { open = d }.font(.subheadline.weight(.bold)).accessibilityIdentifier("profile-\(d.name)")
                        }
                        .buttonStyle(.borderless)
                    }
                    Button("フトアゴをふやす", systemImage: "plus") { adding = true }
                }
                Section("お知らせ") {
                    Toggle("毎日の記録", isOn: bell($daily))
                    if daily { DatePicker("時刻", selection: Binding(get: { Calendar.jp.startOfDay(for: .now).addingTimeInterval(Double(minute) * 60) }, set: { let c = Calendar.jp.dateComponents([.hour, .minute], from: $0); minute = c.hour! * 60 + c.minute!; Signal.arrange(dragons) }), displayedComponents: .hourAndMinute) }
                    Toggle("UVB ライトの交換日", isOn: bell($lamp))
                }
                Section {
                    Button("記録を書き出す") { if let d = try? JSONEncoder().encode(Archive(dragons)) { file = ArchiveFile(data: d); saving = true } else { say = "書き出せませんでした。" } }
                    Button("書き出した記録をもどす") { loading = true }
                } header: { Text("機種変更") } footer: { Text("写真も入ったファイルです。同じ日の記録は、ファイルの中身に置きかわります。") }
                Section {
                    Link("プライバシーポリシー", destination: URL(string: "https://ryomasolid.github.io/privacy-pokadora.html")!)
                    Link("サポート", destination: URL(string: "https://ryomasolid.github.io/support-pokadora.html")!)
                } footer: { Text("温度・ごはん・体重のお知らせは一般的なめやすで、診断ではありません。気になるときは、は虫類を診られる動物病院に相談してください。") }
            }
            .scrollContentBackground(.hidden).background(Desert.sand).navigationTitle("設定").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("閉じる") { dismiss() }.accessibilityIdentifier("prefs-close") }
        }
        .sheet(item: $open) { DragonSheet(dragon: $0) }
        .sheet(isPresented: $adding) { DragonSheet(dragon: nil) }
        .fileExporter(isPresented: $saving, document: file, contentType: .json, defaultFilename: "pokadora-\(Stamp.of(.now))") { if case .failure = $0 { say = "書き出せませんでした。" } else { say = "書き出しました。" } }
        .fileImporter(isPresented: $loading, allowedContentTypes: [.json]) { r in
            guard let url = try? r.get() else { return }
            let ok = url.startAccessingSecurityScopedResource()
            defer { if ok { url.stopAccessingSecurityScopedResource() } }
            do { try Archive.restore(Data(contentsOf: url), into: context); say = "記録をもどしました。" } catch { say = "ぽかドラのファイルではないようです。" }
        }
        .alert(say ?? "", isPresented: Binding(get: { say != nil }, set: { if !$0 { say = nil } })) { Button("OK") {} }
    }

    private func bell(_ v: Binding<Bool>) -> Binding<Bool> {
        Binding(get: { v.wrappedValue }, set: { on in
            Task {
                if on, await !Signal.permit() { say = "iPhone の「設定」で、ぽかドラの通知を許可してください。"; return }
                v.wrappedValue = on
                Signal.arrange(dragons)
            }
        })
    }
}

struct DragonSheet: View {
    var dragon: Dragon?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @AppStorage("chosen") private var chosen = ""
    @State private var name = ""
    @State private var morph = Morph.normal
    @State private var knows = false
    @State private var born = Date()
    @State private var resting = false
    @State private var sure = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Terrarium(morph: morph, mood: resting ? .sleepy : .calm, hot: 40).frame(height: 210).listRowInsets(EdgeInsets())
                    TextField("名前", text: $name).font(.title2.weight(.heavy)).accessibilityIdentifier("name")
                    Picker("色", selection: $morph) { ForEach(Morph.allCases) { Text($0.name).tag($0) } }
                }
                Section {
                    Toggle("生まれた日がわかる", isOn: $knows)
                    if knows { DatePicker("生まれた日（だいたい）", selection: $born, in: ...Date(), displayedComponents: .date) }
                } footer: { Text("月齢に合わせて、野菜と虫のめやすがかわります。") }
                if dragon != nil {
                    Section { Toggle("冬の休み中（ブルメーション）", isOn: $resting) } footer: { Text("休みのあいだは、食べないことをお知らせしません。") }
                    Section { Button("この子の記録を消す", role: .destructive) { sure = true } }
                }
            }
            .scrollContentBackground(.hidden).background(Desert.sand).navigationTitle(dragon == nil ? "はじめまして" : "プロフィール").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存") { save() }.bold().disabled(name.trimmingCharacters(in: .whitespaces).isEmpty).accessibilityIdentifier("dragon-save") }
            }
            .confirmationDialog("日記と写真もすべて消えます。元にもどせません。", isPresented: $sure, titleVisibility: .visible) {
                Button("消す", role: .destructive) { if let dragon { dismiss(); context.delete(dragon); try? context.save(); plan() } }
            }
        }
        .onAppear { if let d = dragon { (name, morph, resting) = (d.name, d.morph, d.resting); if let b = d.born { (knows, born) = (true, b) } } }
    }

    private func save() {
        let d = dragon ?? { let n = Dragon(name: ""); context.insert(n); chosen = n.uid.uuidString; return n }()
        (d.name, d.morph, d.born, d.resting) = (name.trimmingCharacters(in: .whitespaces), morph, knows ? born : nil, resting)
        try? context.save()
        plan()
        dismiss()
    }

    private func plan() { Signal.arrange((try? context.fetch(FetchDescriptor<Dragon>())) ?? []) }
}
