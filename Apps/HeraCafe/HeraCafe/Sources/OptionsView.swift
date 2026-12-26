import SwiftUI

struct OptionsView: View {
    @Environment(Keeper.self) private var keeper
    @State private var adding = false
    @State private var refused = false

    var body: some View {
        @Bindable var keeper = keeper
        NavigationStack {
            Form {
                Section {
                    DatePicker("ここまでに飲みおえる", selection: TimeText.date($keeper.book.cutoff), displayedComponents: .hourAndMinute)
                    Toggle("その時刻にお知らせ", isOn: bell($keeper.book.cutoffBell))
                    Toggle("段がかわる朝にお知らせ", isOn: bell($keeper.book.stepBell))
                } header: { Text("時間とお知らせ") }

                Section {
                    ForEach(Drink.shelf + keeper.book.own) { d in
                        Toggle(isOn: Binding { !keeper.book.hidden.contains(d.id) } set: { on in
                            keeper.book.hidden.removeAll { $0 == d.id }
                            if !on { keeper.book.hidden.append(d.id) }
                        }) {
                            VStack(alignment: .leading) {
                                Text(d.name)
                                Text((d.per100 > 0 ? "\(d.ml)ml・" : "") + "\(d.mg())mg").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        .swipeActions {
                            if keeper.book.own.contains(d) { Button("消す", role: .destructive) { keeper.book.own.removeAll { $0.id == d.id } } }
                        }
                    }
                    Button { adding = true } label: { Label("飲み物を足す", systemImage: "plus") }.accessibilityIdentifier("own-add")
                } header: { Text("ボタンに出す飲み物") } footer: { Text("足した飲み物は、左にスワイプすると消せます。これまでの記録は残ります。") }

                Section {
                    Toggle("妊娠中・授乳中", isOn: $keeper.book.expecting)
                } footer: { Text("1日の上のめやすを 400mg から 200mg にかえます（欧州食品安全機関の意見による）。減らし方は、かかりつけの医師と相談してください。") }

                Section {
                    Link("食品中のカフェイン（食品安全委員会）", destination: URL(string: "https://www.fsc.go.jp/factsheets/index.data/factsheets_caffeine.pdf")!)
                    Link("カフェインの過剰摂取 Q&A（厚生労働省）", destination: URL(string: "https://www.mhlw.go.jp/stf/seisakunitsuite/bunya/0000170477.html")!)
                    Link("カフェインを減らすコツ（コーネル大学・英語）", destination: URL(string: "https://health.cornell.edu/sites/health/files/pdf-library/Tips-for-reducing-caffeine-use.pdf")!)
                } header: { Text("参考にした資料") } footer: {
                    Text("飲み物の量はめやすです。デカフェは90%取り除いたもの、コーラは500mlで約65mgとして計算しています。\n\nこのアプリは記録のためのもので、診断や治療をするものではありません。つらい症状がつづくときは、医師に相談してください。")
                }

                Section {
                    Link("プライバシーポリシー", destination: URL(string: "https://ryomasolid.github.io/privacy-heracafe.html")!)
                    Link("サポート", destination: URL(string: "https://ryomasolid.github.io/support-heracafe.html")!)
                }
            }
            .navigationTitle("設定")
            .sheet(isPresented: $adding) { OwnDrink().presentationDetents([.medium]) }
            .alert("通知がオフになっています", isPresented: $refused) { Button("OK") {} } message: {
                Text("iPhone の「設定」→「通知」→「へらカフェ」で許可してください。")
            }
        }
    }

    private func bell(_ b: Binding<Bool>) -> Binding<Bool> {
        Binding { b.wrappedValue } set: { on in
            b.wrappedValue = on
            guard on else { return }
            Task { @MainActor in
                if await !Keeper.permit() {
                    b.wrappedValue = false
                    refused = true
                }
            }
        }
    }
}

struct OwnDrink: View {
    @Environment(Keeper.self) private var keeper
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var mg = ""

    private var amount: Int? { Int(mg).flatMap { (0...1000).contains($0) ? $0 : nil } }

    var body: some View {
        NavigationStack {
            Form {
                TextField("名前（いつものラテ など）", text: $name).accessibilityIdentifier("own-name")
                HStack {
                    Text("1杯のカフェイン")
                    TextField("80", text: $mg).keyboardType(.numberPad).multilineTextAlignment(.trailing).accessibilityIdentifier("own-mg")
                    Text("mg")
                }
                Text("商品の表示やお店のサイトの量を入れてください（1000mg まで）。").font(.caption).foregroundStyle(.secondary)
            }
            .navigationTitle("飲み物を足す")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("足す") {
                        keeper.book.own.append(Drink(id: UUID().uuidString, name: name.trimmingCharacters(in: .whitespaces), icon: "star.fill", ml: 0, per100: 0, fixed: amount ?? 0))
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || amount == nil)
                }
            }
        }
    }
}
