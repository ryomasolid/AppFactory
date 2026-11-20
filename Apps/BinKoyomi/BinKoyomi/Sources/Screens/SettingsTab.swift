import SwiftData
import SwiftUI

/// 「設定」タブ。
struct SettingsTab: View {
    @Environment(\.modelContext) private var context
    @AppStorage(MorningPing.enabledKey) private var ping = false
    @AppStorage(MorningPing.hourKey) private var hour = MorningPing.defaultHour
    @State private var refused = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("朝のお知らせ", isOn: $ping).accessibilityIdentifier("ping")
                    if ping {
                        Picker("時刻", selection: $hour) {
                            ForEach(5...11, id: \.self) { Text("\($0):00").tag($0) }
                        }
                    }
                } footer: {
                    Text(refused
                        ? "通知が許可されていません。iPhone の「設定」→「通知」→「ビンこよみ」で許可してください。"
                        : "ビン交換・羽化・ゼリーを入れる目安の日の朝にお知らせします。")
                }
                Section("目安について") {
                    Text("菌糸ビンは1〜2齢で約60日・3齢で約90日、マットは約60日（大型の外国産カブトの3齢は約30日）ごとに交換の予定を出します。前蛹・蛹のあいだは予定を止めます。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("このアプリについて") {
                    Link("プライバシーポリシー", destination: URL(string: "https://ryomasolid.github.io/privacy-binkoyomi.html")!)
                    Link("サポート", destination: URL(string: "https://ryomasolid.github.io/support-binkoyomi.html")!)
                    LabeledContent("バージョン", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                }
                Section {
                    Text("記録と写真はこの iPhone の中だけに保存され、外には送りません。日数や温度は一般的な目安です。種類や血統、飼育環境によって変わります。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("設定")
            .onChange(of: ping) { _, on in
                Task {
                    if on, !(await MorningPing.ask()) {
                        ping = false
                        refused = true
                    }
                    await MorningPing.rebuild(context)
                }
            }
            .onChange(of: hour) { _, _ in Task { await MorningPing.rebuild(context) } }
        }
    }
}
