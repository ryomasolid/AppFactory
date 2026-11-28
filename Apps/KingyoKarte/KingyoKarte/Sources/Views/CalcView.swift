import SwiftData
import SwiftUI

/// 「塩・薬の計算」：水の量と濃さから塩の g、10Lあたりの量から薬の量、水換えのときに足す量。
struct CalcView: View {
    @Query(sort: \Tank.rank) private var tanks: [Tank]
    @AppStorage("calc.liters") private var liters = "10"
    @AppStorage("calc.percent") private var percent = 0.5
    @AppStorage("calc.dose") private var dose = ""
    @AppStorage("calc.unit") private var unit = "mL"
    @AppStorage("calc.change") private var change = "3"

    var body: some View {
        let l = Dosing.read(liters) ?? 0
        let ch = Dosing.read(change) ?? 0
        let d = Dosing.read(dose) ?? 0
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text("水の量")
                        Spacer()
                        TextField("10", text: $liters).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 80)
                            .accessibilityIdentifier("calc-liters")
                        Text("L")
                    }
                    if !tanks.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack {
                                ForEach(tanks) { t in
                                    Button(t.title) { liters = Dosing.amount(t.liters, "") }.buttonStyle(.bordered).font(.caption)
                                }
                            }
                        }
                    }
                } footer: {
                    Text("水槽の大きさではなく、実際に入っている水の量です（砂利やレイアウトのぶん少なめ）。")
                }

                Section {
                    Picker("濃さ", selection: $percent) {
                        ForEach([0.3, 0.5, 0.6], id: \.self) { Text(Dosing.pct($0)).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    HStack {
                        Text("塩").font(.headline)
                        Spacer()
                        Text(Dosing.g(Dosing.salt(liters: l, percent: percent))).font(.title2.bold().monospacedDigit()).foregroundStyle(Ink.water)
                            .accessibilityIdentifier("salt-grams")
                    }
                    ForEach(Dosing.steps(liters: l, percent: percent), id: \.day) { s in
                        LabeledContent("\(s.day)日目に足す（\(Dosing.pct(s.percent))）", value: Dosing.g(s.addGrams))
                    }
                } header: {
                    Text("塩水浴")
                } footer: {
                    Text("小さじ1杯はおよそ5〜6gです。")
                }

                Section {
                    HStack {
                        Text("10Lあたり")
                        Spacer()
                        TextField("説明書きの量", text: $dose).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 110)
                        Picker("", selection: $unit) {
                            ForEach(["mL", "g", "滴"], id: \.self) { Text($0) }
                        }
                        .labelsHidden().fixedSize()
                    }
                    HStack {
                        Text("入れる量").font(.headline)
                        Spacer()
                        Text(d > 0 ? Dosing.amount(Dosing.medicine(liters: l, per10L: d), unit) : "—")
                            .font(.title2.bold().monospacedDigit()).foregroundStyle(Ink.koi)
                    }
                } header: {
                    Text("薬浴")
                } footer: {
                    Text("量は薬の説明書きにしたがってください。入れすぎは金魚の負担になります。")
                }

                Section {
                    HStack {
                        Text("換える水")
                        Spacer()
                        TextField("3", text: $change).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 80)
                        Text("L")
                    }
                    LabeledContent("足す塩", value: Dosing.g(Dosing.salt(liters: ch, percent: percent)))
                    if d > 0 { LabeledContent("足す薬", value: Dosing.amount(Dosing.medicine(liters: ch, per10L: d), unit)) }
                } header: {
                    Text("治療中の水換え")
                } footer: {
                    Text("新しい水にだけ、同じ濃さになるぶんを溶かして入れます。")
                }

                Section {
                    ForEach(Array(Dosing.taper(from: percent).enumerated()), id: \.offset) { i, v in
                        LabeledContent("\(i + 1)日目（1/3換水）", value: "約 \(Dosing.pct((v * 100).rounded() / 100))")
                    }
                } header: {
                    Text("塩を抜く（もどし）")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Ink.pond.ignoresSafeArea())
            .navigationTitle("塩・薬の計算")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
