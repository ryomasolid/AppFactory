import SwiftData
import SwiftUI

/// 「設定」タブ。
struct PrefsScreen: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Bunny.order) private var bunnies: [Bunny]
    @AppStorage(Nudges.onKey) private var notify = false
    @AppStorage(Nudges.hourKey) private var hour = Nudges.defaultHour
    @State private var editing: Bunny?
    @State private var adding = false
    @State private var blocked = false

    var body: some View {
        NavigationStack {
            List {
                Section("うちの子") {
                    ForEach(bunnies) { b in
                        Button { editing = b } label: {
                            HStack(spacing: 12) {
                                BunnyBadge(bunny: b, size: 40)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(b.name).foregroundStyle(Tone.cocoa)
                                    Text(b.breed.label).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .onMove { from, to in
                        var list = bunnies
                        list.move(fromOffsets: from, toOffset: to)
                        list.enumerated().forEach { $1.order = $0 }
                    }
                    Button { adding = true } label: { Label("うさぎを追加", systemImage: "plus.circle") }
                        .accessibilityIdentifier("add-bunny")
                }

                Section {
                    Toggle("朝のお知らせ", isOn: $notify)
                        .accessibilityIdentifier("notify")
                    if notify {
                        Picker("時刻", selection: $hour) {
                            ForEach(5...11, id: \.self) { Text("\($0):00").tag($0) }
                        }
                    }
                } footer: {
                    Text(blocked
                        ? "通知がオフになっています。iPhone の「設定」→「通知」→「うさもぐ」で許可してください。"
                        : "毎朝、おなかチェックと、その日のお手入れ（爪切り・ブラッシングなど）をお知らせします。")
                }

                Section("このアプリについて") {
                    Link("プライバシーポリシー", destination: URL(string: "https://ryomasolid.github.io/privacy-usamogu.html")!)
                    Link("サポート", destination: URL(string: "https://ryomasolid.github.io/support-usamogu.html")!)
                    LabeledContent("バージョン", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                }
                Section {
                    Text("記録はこの iPhone の中だけに保存され、外には送りません。表示する注意は一般的な目安です。具合が悪そうなときは、迷わずうさぎを診られる動物病院へ。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("設定")
            .toolbar { if bunnies.count > 1 { EditButton() } }
            .sheet(item: $editing) { BunnyForm(bunny: $0) }
            .sheet(isPresented: $adding) { BunnyForm(bunny: nil) }
            .onChange(of: notify) { _, on in
                Task {
                    if on, !(await Nudges.requestAuth()) {
                        notify = false
                        blocked = true
                    }
                    await Nudges.reschedule(context)
                }
            }
            .onChange(of: hour) { _, _ in Task { await Nudges.reschedule(context) } }
        }
    }
}
