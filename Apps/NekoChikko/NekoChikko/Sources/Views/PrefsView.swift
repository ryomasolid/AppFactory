import SwiftData
import SwiftUI

/// 「設定」タブ。
struct PrefsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Cat.order) private var cats: [Cat]
    @AppStorage(Reminder.onKey) private var remind = false
    @AppStorage(Reminder.eveningKey) private var evening = 21
    @State private var editing: Cat?
    @State private var adding = false
    @State private var blocked = false

    var body: some View {
        NavigationStack {
            List {
                Section("うちの猫") {
                    ForEach(cats) { c in
                        Button { editing = c } label: {
                            HStack(spacing: 12) {
                                CatIcon(cat: c, size: 40)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(c.name).foregroundStyle(Look.text)
                                    Text([c.sex.label, c.ageYears.map { "\($0)歳" }, c.diet.label].compactMap { $0 }.joined(separator: "・"))
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .onMove { from, to in
                        var list = cats
                        list.move(fromOffsets: from, toOffset: to)
                        for (i, c) in list.enumerated() { c.order = i }
                    }
                    Button { adding = true } label: { Label("猫を追加", systemImage: "plus.circle") }
                        .accessibilityIdentifier("add-cat")
                }
                Section {
                    Toggle("お知らせ", isOn: $remind).accessibilityIdentifier("remind")
                    if remind {
                        Picker("夜の声かけ", selection: $evening) {
                            ForEach(18...23, id: \.self) { Text("\($0):00").tag($0) }
                        }
                    }
                } footer: {
                    Text(blocked
                        ? "通知が許可されていません。iPhone の「設定」→「通知」→「ねこちっこ」で許可してください。"
                        : "最後のおしっこから20時間たっても記録がないときと、毎晩の記録の声かけをお知らせします。")
                }
                Section("このアプリについて") {
                    Link("プライバシーポリシー", destination: URL(string: "https://ryomasolid.github.io/privacy-nekochikko.html")!)
                    Link("サポート", destination: URL(string: "https://ryomasolid.github.io/support-nekochikko.html")!)
                    LabeledContent("バージョン", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                }
                Section {
                    Text("記録と写真はこの iPhone の中だけに保存され、外には送りません。表示する注意は目安で、診断ではありません。おしっこが出ない・血が出る・ぐったりしているときは、すぐ動物病院へ。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("設定")
            .toolbar { if cats.count > 1 { EditButton() } }
            .sheet(item: $editing) { CatEditor(cat: $0) }
            .sheet(isPresented: $adding) { CatEditor(cat: nil) }
            .onChange(of: remind) { _, on in
                Task {
                    if on, !(await Reminder.request()) {
                        remind = false
                        blocked = true
                    }
                    await Reminder.refresh(context)
                }
            }
            .onChange(of: evening) { _, _ in Task { await Reminder.refresh(context) } }
        }
    }
}
