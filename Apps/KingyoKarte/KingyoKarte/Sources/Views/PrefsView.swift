import SwiftData
import SwiftUI

/// 「設定」：お知らせ・目安の数字・このアプリについて。
struct PrefsView: View {
    @Environment(\.modelContext) private var context
    @AppStorage(Nudge.onKey) private var on = false
    @AppStorage(Nudge.hourKey) private var hour = 20
    @State private var denied = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Toggle("治療中のチェックのお知らせ", isOn: $on).accessibilityIdentifier("nudge")
                    if on {
                        Picker("時刻", selection: $hour) {
                            ForEach(6...23, id: \.self) { Text("\($0):00").tag($0) }
                        }
                    }
                } footer: {
                    Text(denied
                        ? "通知が許可されていません。iPhone の「設定」→「通知」→「金魚カルテ」で許可してください。"
                        : "治療中の子がいる日だけ、1日1回お知らせします。")
                }
                .listRowBackground(Ink.sheet)

                Section("目安にしている数字") {
                    LabeledContent("塩水浴", value: "0.5%（転覆病は0.3%）")
                    LabeledContent("塩の量", value: "水1Lに0.5%で5g")
                    LabeledContent("塩の入れ方", value: "1日目0.3%・2日目に残り")
                    LabeledContent("治療中の水換え", value: "3日ごとに1/3")
                    LabeledContent("白点病の加温", value: "28℃前後")
                    LabeledContent("治療の日数", value: "7〜14日（病気による）")
                    LabeledContent("もどし", value: "毎日1/3ずつ真水へ")
                }
                .font(.subheadline)
                .listRowBackground(Ink.sheet)

                Section("このアプリについて") {
                    Link("プライバシーポリシー", destination: URL(string: "https://ryomasolid.github.io/privacy-kingyokarte.html")!)
                    Link("サポート", destination: URL(string: "https://ryomasolid.github.io/support-kingyokarte.html")!)
                    LabeledContent("バージョン", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                }
                .listRowBackground(Ink.sheet)

                Section {
                    Text("記録と写真はこの iPhone の中だけに保存し、外には送りません。表示する見立てや量は飼い主さん向けの目安で、診断ではありません。薬は説明書きにしたがい、急に悪くなるときは金魚にくわしいお店や動物病院に相談してください。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .listRowBackground(Color.clear)
            }
            .scrollContentBackground(.hidden)
            .background(Ink.pond.ignoresSafeArea())
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: on) { _, v in
                Task {
                    if v, !(await Nudge.ask()) {
                        on = false
                        denied = true
                    }
                    await Nudge.refresh(context)
                }
            }
            .onChange(of: hour) { _, _ in Task { await Nudge.refresh(context) } }
        }
    }
}

/// はじめて開いたとき。
struct Hello: View {
    @State private var adding = false

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            FishArt(breed: .ryukin, size: 140)
            Text("金魚カルテ").font(.largeTitle.bold()).foregroundStyle(Ink.text)
            Text("金魚の病気と治療を、塩水浴・薬浴の量の計算といっしょに記録するノートです。")
                .foregroundStyle(.secondary).multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: 10) {
                Label("ようすから、考えられる病気と治療の目安", systemImage: "eye")
                Label("水の量から、塩と薬の量をすぐ計算", systemImage: "function")
                Label("治療中は毎日の水温・様子・水換えを記録", systemImage: "cross.case")
                Label("水槽の水換えの間隔も見守り", systemImage: "drop")
            }
            .font(.subheadline).foregroundStyle(Ink.text)
            Spacer()
            Button { adding = true } label: {
                Text("金魚を登録する").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("hello-add")
            Text("記録はこの iPhone の中だけに保存します。会員登録はありません。").font(.caption).foregroundStyle(.secondary)
        }
        .padding(28)
        .background(Ink.pond.ignoresSafeArea())
        .sheet(isPresented: $adding) { FishEditor(fish: nil) }
    }
}
