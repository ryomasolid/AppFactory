import SwiftData
import SwiftUI

/// 「設定」。
struct SettingsScreen: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Snake.order) private var snakes: [Snake]
    @AppStorage(Reminders.onKey) private var remind = false
    @AppStorage(Reminders.hourKey) private var hour = 20
    @State private var editing: Snake?
    @State private var adding = false
    @State private var blocked = false

    var body: some View {
        NavigationStack {
            List {
                Section("うちの子") {
                    ForEach(snakes) { s in
                        Button { editing = s } label: {
                            HStack(spacing: 12) {
                                SnakeAvatar(snake: s, size: 40)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(s.name).foregroundStyle(Theme.bark)
                                    if !s.subtitle.isEmpty { Text(s.subtitle).font(.caption).foregroundStyle(.secondary) }
                                }
                            }
                        }
                    }
                    .onMove { from, to in
                        var list = snakes
                        list.move(fromOffsets: from, toOffset: to)
                        for (i, s) in list.enumerated() { s.order = i }
                    }
                    Button { adding = true } label: { Label("もう1匹ふやす", systemImage: "plus.circle") }
                }
                .listRowBackground(Theme.card)

                Section {
                    Toggle("ごはんの日のお知らせ", isOn: $remind).accessibilityIdentifier("remind")
                    if remind {
                        Picker("時刻", selection: $hour) {
                            ForEach(16...23, id: \.self) { Text("\($0):00").tag($0) }
                        }
                    }
                } footer: {
                    Text(blocked
                        ? "通知が許可されていません。iPhone の「設定」→「通知」→「パイソンごはん」で許可してください。"
                        : "何匹いても1日1回にまとめます。脱皮前（目が青い）の子はお休みします。")
                }
                .listRowBackground(Theme.card)

                Section("目安にしている数字") {
                    LabeledContent("ごはんの間隔", value: "体重で 5〜14日")
                    LabeledContent("餌の大きさ", value: "体重の 10〜15%")
                    LabeledContent("吐き戻しのあと", value: "2週間あける")
                    LabeledContent("拒食で病院を考える", value: "体重 −10%")
                    LabeledContent("ホット／クール", value: "30〜33℃／25〜28℃")
                    LabeledContent("湿度", value: "50〜70%（脱皮前 60〜70%）")
                }
                .font(.subheadline)
                .listRowBackground(Theme.card)

                Section("このアプリについて") {
                    Link("プライバシーポリシー", destination: URL(string: "https://ryomasolid.github.io/privacy-pythongohan.html")!)
                    Link("サポート", destination: URL(string: "https://ryomasolid.github.io/support-pythongohan.html")!)
                    LabeledContent("バージョン", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                }
                .listRowBackground(Theme.card)

                Section {
                    Text("記録と写真はこの iPhone の中だけに保存し、外には送りません。表示する注意は飼い主さん向けの目安で、診断ではありません。体重がどんどん減る・吐き戻しが続く・口をあけて呼吸するときは、爬虫類を診られる動物病院へ。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .listRowBackground(Color.clear)
            }
            .scrollContentBackground(.hidden)
            .background(Theme.sand.ignoresSafeArea())
            .navigationTitle("設定")
            .toolbar { if snakes.count > 1 { EditButton() } }
            .sheet(item: $editing) { SnakeForm(snake: $0) }
            .sheet(isPresented: $adding) { SnakeForm(snake: nil) }
            .onChange(of: remind) { _, on in
                Task {
                    if on, !(await Reminders.ask()) {
                        remind = false
                        blocked = true
                    }
                    await Reminders.rebuild(context)
                }
            }
            .onChange(of: hour) { _, _ in Task { await Reminders.rebuild(context) } }
        }
    }
}
