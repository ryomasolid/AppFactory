import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject private var shelf: Shelf
    @Environment(\.dismiss) private var dismiss
    @AppStorage("bell.water") private var water = false
    @AppStorage("bell.brood") private var brood = false
    @AppStorage("bell.weekday") private var weekday = 1
    @AppStorage("bell.at") private var at = 600
    @State private var tank: Tank?
    @State private var box: CrateDocument?
    @State private var sending = false
    @State private var taking = false
    @State private var message: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("水そう") { ForEach(shelf.tanks) { t in Button { tank = t } label: { HStack { ShrimpArt(breed: t.breed).frame(width: 46); Text(t.name); Spacer(); Image(systemName: "chevron.right").foregroundStyle(Glass.foam) } }.accessibilityIdentifier("tank-\(t.name)") } }
                Section("お知らせ") {
                    Toggle("水換え・水質チェック（毎週）", isOn: ask($water))
                    if water { Picker("曜日", selection: $weekday) { ForEach(1...7, id: \.self) { Text("日月火水木金土".map(String.init)[$0 - 1] + "曜日").tag($0) } }.onChange(of: weekday) { Bell.sync(shelf.tanks) } }
                    Toggle("ふ化の見こみ日", isOn: ask($brood))
                    if water || brood { DatePicker("時刻", selection: Binding(get: { Date.greg.startOfDay(for: Date()).addingTimeInterval(Double(at) * 60) }, set: { let c = Date.greg.dateComponents([.hour, .minute], from: $0); at = c.hour! * 60 + c.minute!; Bell.sync(shelf.tanks) }), displayedComponents: .hourAndMinute) }
                }
                Section {
                    Button("すべての水そうを書き出す") { if let d = try? shelf.crate() { box = CrateDocument(d); sending = true } else { message = "書き出せませんでした。" } }
                    Button("書き出したファイルを読む") { taking = true }
                } header: { Text("機種変更") } footer: { Text("写真も入ります。同じ水そうはファイルの中身に置きかわり、ほかの水そうは残ります。") }
                Section {
                    Link("プライバシーポリシー", destination: URL(string: "https://ryomasolid.github.io/privacy-tsubuebi.html")!)
                    Link("サポート", destination: URL(string: "https://ryomasolid.github.io/support-tsubuebi.html")!)
                } footer: { Text("水質やふ化の日数は一般的なめやすです。エビの種類や水そうの環境に合わせて、めやすを直してお使いください。") }
            }
            .scrollContentBackground(.hidden).background(Glass.deep).navigationTitle("設定").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("閉じる") { dismiss() }.accessibilityIdentifier("settings-close") }
        }
        .foregroundStyle(.white).tint(Glass.coral).preferredColorScheme(.dark)
        .sheet(item: $tank) { TankForm(tank: $0) }
        .fileExporter(isPresented: $sending, document: box, contentType: .json, defaultFilename: "tsubuebi-\(Date().ja("yyyyMMdd"))") { message = (try? $0.get()) == nil ? "書き出せませんでした。" : "書き出しました。" }
        .fileImporter(isPresented: $taking, allowedContentTypes: [.json]) { r in
            guard let u = try? r.get() else { return }
            let k = u.startAccessingSecurityScopedResource()
            do { try shelf.open(Data(contentsOf: u)); Bell.sync(shelf.tanks); message = "読みこみました。" } catch { message = "つぶえびのファイルではないようです。" }
            if k { u.stopAccessingSecurityScopedResource() }
        }
        .alert(message ?? "", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) { Button("OK") {} }
    }

    private func ask(_ b: Binding<Bool>) -> Binding<Bool> {
        Binding(get: { b.wrappedValue }, set: { on in Task {
            if on { guard await Bell.allowed() else { message = "iPhone の「設定」で、つぶえびの通知を許可してください。"; return } }
            b.wrappedValue = on; Bell.sync(shelf.tanks)
        } })
    }
}

struct CrateDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    private let bytes: Data
    init(_ d: Data) { bytes = d }
    init(configuration: ReadConfiguration) throws { bytes = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: bytes) }
}

/// 水そうを作る・直す。めやすの数字もここで変える。
struct TankForm: View {
    var tank: Tank?
    @EnvironmentObject private var shelf: Shelf
    @Environment(\.dismiss) private var dismiss
    @State private var draft = Tank(name: "", breed: .redBee)
    @State private var count = 10
    @State private var sure = false

    private var name: String { draft.name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ShrimpArt(breed: draft.breed).frame(height: 120).frame(maxWidth: .infinity).listRowBackground(Glass.water)
                    TextField("水そうの名前", text: $draft.name).font(.title3.bold()).accessibilityIdentifier("tank-name")
                    Picker("エビ", selection: Binding(get: { draft.breed }, set: { if tank == nil || $0.isBee != draft.breed.isBee { draft.bands = $0.bands }; draft.breed = $0 })) { ForEach(Breed.allCases) { Text($0.title).tag($0) } }
                    DatePicker("立ち上げた日", selection: $draft.made, in: ...Date(), displayedComponents: .date).environment(\.locale, Date.greg.locale!)
                    if tank == nil { Stepper("いまの数 \(count)匹", value: $count, in: 0...500).accessibilityIdentifier("tank-count") }
                }
                Section {
                    band("水温 ℃", $draft.bands.temp, 0.5, 5...35)
                    band("pH", $draft.bands.ph, 0.1, 4...9)
                    band("GH", $draft.bands.gh, 1, 0...25)
                    band("TDS", $draft.bands.tds, 10, 0...800)
                } header: { Text("水質のめやす") } footer: { Text("この範囲から外れると、水そうの画面でお知らせします。") }
                if tank != nil { Button("この水そうの記録を消す", role: .destructive) { sure = true }.accessibilityIdentifier("tank-erase") }
            }
            .scrollContentBackground(.hidden).background(Glass.deep).navigationTitle(tank == nil ? "新しい水そう" : "水そうの設定").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存") {
                    draft.name = name
                    if tank == nil { if count > 0 { draft.entries = [Entry(at: Date(), kind: .census, amount: count)] }; shelf.put(draft) } else { shelf.edit(draft.id) { ($0.name, $0.breed, $0.made, $0.bands) = (draft.name, draft.breed, draft.made, draft.bands) } }
                    dismiss()
                }.bold().disabled(name.isEmpty).accessibilityIdentifier("tank-save") }
            }
            .confirmationDialog("日誌・写真・抱卵の記録がすべて消えます。元にもどせません。", isPresented: $sure, titleVisibility: .visible) { Button("消す", role: .destructive) { dismiss(); if let tank { shelf.discard(tank); Bell.sync(shelf.tanks) } } }
        }
        .foregroundStyle(.white).tint(Glass.coral).preferredColorScheme(.dark)
        .onAppear { if let tank { draft = tank } }
    }

    private func band(_ title: String, _ b: Binding<Band>, _ step: Double, _ range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("\(title)　\(b.wrappedValue.lo.neat)〜\(b.wrappedValue.hi.neat)").font(.headline)
            HStack {
                Stepper("下", value: Binding(get: { b.wrappedValue.lo }, set: { b.wrappedValue.lo = ((($0 / step).rounded() * step) * 100).rounded() / 100 }), in: range.lowerBound...max(range.lowerBound, b.wrappedValue.hi - step), step: step)
                Spacer(minLength: 24)
                Stepper("上", value: Binding(get: { b.wrappedValue.hi }, set: { b.wrappedValue.hi = ((($0 / step).rounded() * step) * 100).rounded() / 100 }), in: min(range.upperBound, b.wrappedValue.lo + step)...range.upperBound, step: step)
            }
            .font(.subheadline)
        }
    }
}
