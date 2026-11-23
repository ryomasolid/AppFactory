import SwiftData
import SwiftUI

/// 「設定」タブ。
struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Hedgehog.position) private var hogs: [Hedgehog]
    @AppStorage(Comfort.lowKey) private var low = 24.0
    @AppStorage(Comfort.highKey) private var high = 29.0
    @AppStorage(Alarms.enabledKey) private var alarms = false
    @AppStorage(Alarms.morningKey) private var morning = 7
    @AppStorage(Alarms.nightKey) private var night = 22
    @State private var editing: Hedgehog?
    @State private var adding = false
    @State private var denied = false

    var body: some View {
        NavigationStack {
            List {
                Section("うちの子") {
                    ForEach(hogs) { h in
                        Button { editing = h } label: {
                            HStack(spacing: 12) {
                                HogBadge(hog: h, size: 40)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(h.name).foregroundStyle(Palette.ink)
                                    Text([h.sex.label, h.ageText].compactMap { $0 }.joined(separator: "・"))
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .onMove { from, to in
                        var list = hogs
                        list.move(fromOffsets: from, toOffset: to)
                        for (i, h) in list.enumerated() { h.position = i }
                    }
                    Button { adding = true } label: { Label("もう1匹ふやす", systemImage: "plus.circle") }
                }

                Section {
                    Stepper("下限 \(Int(low))℃", value: $low, in: 20...27, step: 1)
                    Stepper("上限 \(Int(high))℃", value: $high, in: max(low + 1, 25)...31, step: 1)
                } header: {
                    Text("すごしやすい温度")
                } footer: {
                    Text("この幅をはずれると注意を出します。20℃未満と32℃以上はいつも「急ぎ」です。ふつうは 24〜29℃ が目安です。")
                }

                Section {
                    Toggle("お知らせ", isOn: $alarms).accessibilityIdentifier("alarms")
                    if alarms {
                        Picker("朝の温度チェック", selection: $morning) {
                            ForEach(5...10, id: \.self) { Text("\($0):00").tag($0) }
                        }
                        Picker("夜の温度チェック", selection: $night) {
                            ForEach(19...23, id: \.self) { Text("\($0):00").tag($0) }
                        }
                    }
                } footer: {
                    Text(denied
                        ? "通知が許可されていません。iPhone の「設定」→「通知」→「はりぬく」で許可してください。"
                        : "朝と夜に温度を見る声かけと、爪切り・おふろなどの日（朝9時）をお知らせします。")
                }

                Section("このアプリについて") {
                    Link("プライバシーポリシー", destination: URL(string: "https://ryomasolid.github.io/privacy-harinuku.html")!)
                    Link("サポート", destination: URL(string: "https://ryomasolid.github.io/support-harinuku.html")!)
                    LabeledContent("バージョン", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                }
                Section {
                    Text("記録と写真はこの iPhone の中だけに保存し、外には送りません。表示する注意は飼い主さん向けの目安で、診断ではありません。体がつめたい・ふらつく・食べないときは、エキゾチックアニマルを診られる動物病院へ。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.cream.ignoresSafeArea())
            .navigationTitle("設定")
            .toolbar { if hogs.count > 1 { EditButton() } }
            .sheet(item: $editing) { HogEditor(hog: $0) }
            .sheet(isPresented: $adding) { HogEditor(hog: nil) }
            .onChange(of: alarms) { _, on in
                Task {
                    if on, !(await Alarms.askPermission()) {
                        alarms = false
                        denied = true
                    }
                    await Alarms.reschedule(context)
                }
            }
            .onChange(of: morning) { _, _ in Task { await Alarms.reschedule(context) } }
            .onChange(of: night) { _, _ in Task { await Alarms.reschedule(context) } }
            .onChange(of: low) { _, v in if high <= v { high = v + 1 } }
        }
    }
}
