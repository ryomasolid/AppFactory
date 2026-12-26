import SwiftUI

struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Pref.nightOn) private var nightOn = false
    @AppStorage(Pref.nightMinutes) private var nightMinutes = 1260
    @AppStorage(Pref.onsetOn) private var onsetOn = false
    @AppStorage(Pref.onsetMonth) private var onsetMonth = 2
    @AppStorage(Pref.onsetDay) private var onsetDay = 15
    @State private var refused = false

    var body: some View {
        NavigationStack {
            SwiftUI.Form {
                Section {
                    Toggle("夜の記録のお知らせ", isOn: $nightOn)
                    if nightOn { DatePicker("時刻", selection: Clock.binding($nightMinutes), displayedComponents: .hourAndMinute) }
                } footer: { Text("その日の症状をまだ記録していないときだけ届きます。") }

                Section {
                    Toggle("つらくなる時期の前にお知らせ", isOn: $onsetOn)
                    if onsetOn {
                        Picker("月", selection: $onsetMonth) { ForEach(1...12, id: \.self) { Text("\($0)月").tag($0) } }
                        Picker("ころ", selection: $onsetDay) {
                            Text("はじめ").tag(5)
                            Text("なかば").tag(15)
                            Text("おわり").tag(25)
                        }
                    }
                } footer: {
                    Text("毎年、症状が出はじめるころを入れると、2週間前にお知らせします。去年の春の記録があるときは、記録から見つけた日を使います。")
                }

                Section {
                    link("花粉症の症状の程度（厚生労働省）", "https://www.mhlw.go.jp/new-info/kobetu/kenkou/ryumachi/dl/kafun_chiryo.pdf")
                    link("花粉症環境保健マニュアル（環境省）", "https://www.env.go.jp/content/900406385.pdf")
                } header: { Text("参考にした資料") } footer: {
                    Text("くしゃみ・鼻かみの回数と鼻づまりの区切りは、鼻アレルギー診療ガイドラインの「症状の程度」にそろえています。目のかゆみの段階は、このアプリのめやすです。\n\nこのアプリは記録のためのもので、診断や治療をするものではありません。薬を始める・やめる・変えるときは、医師や薬剤師に相談してください。")
                }

                Section {
                    link("プライバシーポリシー", "https://ryomasolid.github.io/privacy-kushuncho.html")
                    link("サポート", "https://ryomasolid.github.io/support-kushuncho.html")
                    LabeledContent("バージョン", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")
                }
            }
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("閉じる") { dismiss() } } }
            .onChange(of: nightOn) { _, on in if on { ask { nightOn = false } } }
            .onChange(of: onsetOn) { _, on in if on { ask { onsetOn = false } } }
            .alert("通知がオフになっています", isPresented: $refused) {
                Button("OK") {}
            } message: { Text("iPhone の「設定」→「通知」→「くしゅん帳」で許可してください。") }
        }
    }

    private func ask(_ undo: @escaping () -> Void) {
        Task {
            if await !Bells.ask() {
                undo()
                refused = true
            }
        }
    }

    private func link(_ title: String, _ url: String) -> some View { Link(title, destination: URL(string: url)!) }
}
