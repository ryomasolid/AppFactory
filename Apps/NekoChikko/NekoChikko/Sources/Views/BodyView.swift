import Charts
import SwiftData
import SwiftUI

/// 「水・体重」タブ：飲水量（体重1kgあたり）と体重の変化。
struct BodyView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Cat.order) private var cats: [Cat]
    @AppStorage(Picked.key) private var selected = ""
    @State private var kgText = ""
    @FocusState private var typing: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                if let cat = Picked.cat(cats, selected) {
                    VStack(alignment: .leading, spacing: 14) {
                        CatPicker(cats: cats, selected: $selected)
                        let points = (cat.weights ?? []).map { (on: $0.on, kg: $0.kg) }
                        ForEach(BodyCheck.weightFlags(points)) { FlagCard(flag: $0) }
                        waterChart(cat)
                        weight(cat, points: points)
                    }
                    .padding(16)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Look.sand.ignoresSafeArea())
            .navigationTitle("水・体重")
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("閉じる") { typing = false }
                }
            }
        }
    }

    private func waterChart(_ cat: Cat) -> some View {
        let from = Calendar.current.date(byAdding: .day, value: -14, to: Calendar.current.startOfDay(for: Date()))!
        let rows = (cat.water ?? []).filter { $0.day >= from }.sorted { $0.day < $1.day }
        let kg = cat.latestKg
        return Tile(label: "飲んだ水（14日）", icon: "drop") {
            if rows.isEmpty {
                Text("「きょう」タブで飲んだ量を入れると、ここにグラフが出ます。").font(.subheadline).foregroundStyle(.secondary)
            } else {
                Chart {
                    ForEach(rows) { r in
                        BarMark(x: .value("日", r.day, unit: .day), y: .value("ml", kg.map { r.ml / $0 } ?? r.ml))
                            .foregroundStyle(Look.water.gradient)
                    }
                    if kg != nil {
                        RuleMark(y: .value("目安", cat.diet.thirstLimit))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                            .foregroundStyle(Look.honey)
                            .annotation(position: .top, alignment: .leading) { Text("目安 \(Int(cat.diet.thirstLimit))").font(.caption2).foregroundStyle(Look.honey) }
                    }
                }
                .frame(height: 180)
                Text(kg == nil ? "体重を入れると、体重1kgあたりで表示します。" : "体重1kgあたりの量（ml/kg）。\(cat.diet.label)の目安は\(Int(cat.diet.thirstLimit))ml/kg まで。")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func weight(_ cat: Cat, points: [(on: Date, kg: Double)]) -> some View {
        let sorted = points.sorted { $0.on < $1.on }
        return Tile(label: "体重", icon: "scalemass") {
            HStack(spacing: 8) {
                TextField(sorted.last.map { Fmt.n($0.kg, 2) } ?? "4.20", text: $kgText)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                    .focused($typing)
                    .accessibilityIdentifier("weight-kg")
                Text("kg")
                Button("記録") {
                    guard let kg = Fmt.number(kgText), kg > 0 else { return }
                    context.insert(BodyWeight(on: Date(), kg: kg, cat: cat))
                    kgText = ""
                    typing = false
                }
                .buttonStyle(.borderedProminent)
                .disabled((Fmt.number(kgText) ?? 0) <= 0)
                .accessibilityIdentifier("save-weight")
            }
            if sorted.count >= 2 {
                let lo = (sorted.map(\.kg).min() ?? 0) - 0.2, hi = (sorted.map(\.kg).max() ?? 1) + 0.2
                Chart {
                    ForEach(sorted, id: \.on) { p in
                        LineMark(x: .value("日", p.on), y: .value("kg", p.kg)).foregroundStyle(Look.rose)
                        PointMark(x: .value("日", p.on), y: .value("kg", p.kg)).foregroundStyle(Look.rose)
                    }
                }
                .chartYScale(domain: lo...hi)
                .frame(height: 160)
            }
            if let pct = BodyCheck.quarterChange(points) {
                Text("3か月前とくらべて \(pct >= 0 ? "+" : "−")\(Fmt.n(abs(pct)))%").font(.subheadline.monospacedDigit()).foregroundStyle(Look.text)
            }
            Text("月に1回。抱っこして量り、自分の体重を引く方法でも大丈夫です。").font(.caption).foregroundStyle(.secondary)
        }
    }
}
