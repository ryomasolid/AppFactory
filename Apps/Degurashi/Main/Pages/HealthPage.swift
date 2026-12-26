import Charts
import SwiftUI

/// 歯と体重。3匹いても1画面でくらべられる。
struct HealthPage: View {
    @EnvironmentObject private var binder: Binder
    @State private var span = 60

    private struct Dot: Identifiable { var id: String { name + key }; var name: String; var key: String; var date: Date; var grams: Int }

    var body: some View {
        let today = DayKey.of(Date())
        let leaves = binder.sorted.reversed().filter { (0..<span).contains(DayKey.gap($0.key, today)) }
        let dots = binder.degus.flatMap { d in leaves.compactMap { l in l.checks[d.id]?.grams.map { Dot(name: d.name, key: l.key, date: DayKey.date(l.key)!, grams: $0) } } }
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Picker("期間", selection: $span) { Text("2か月").tag(60); Text("半年").tag(180); Text("1年").tag(365) }.pickerStyle(.segmented)
                    Block(title: "歯の色のうつりかわり", icon: "mouth.fill") {
                        ForEach(binder.degus) { d in
                            let teeth = leaves.compactMap { l in l.checks[d.id]?.tooth.map { (l.key, $0) } }
                            VStack(alignment: .leading, spacing: 6) {
                                HStack { Text(d.name).font(.headline); Spacer(); Text(teeth.last?.1.name ?? "まだ記録なし").font(.subheadline).foregroundStyle(Wood.soft) }
                                if !teeth.isEmpty {
                                    HStack(spacing: 2) {
                                        ForEach(teeth.suffix(24), id: \.0) { t in RoundedRectangle(cornerRadius: 3).fill(t.1.color).stroke(Wood.line, lineWidth: 0.8).frame(maxWidth: 26, minHeight: 30) }
                                        Spacer(minLength: 0)
                                    }
                                    .accessibilityElement().accessibilityLabel("さいきんの歯の色：" + teeth.suffix(5).map(\.1.name).joined(separator: "、"))
                                }
                            }
                        }
                        Text("左が古く、右が新しい記録です。白っぽくなってきたら病院に相談しましょう。").font(.caption).foregroundStyle(Wood.soft)
                    }
                    Block(title: "体重", icon: "scalemass.fill") {
                        if dots.isEmpty { Text("「きょう」のチェックで体重を入れると、ここに出ます。").font(.subheadline).foregroundStyle(Wood.soft) } else {
                            let g = dots.map(\.grams)
                            Chart(dots) { p in
                                LineMark(x: .value("日", p.date), y: .value("g", p.grams)).foregroundStyle(by: .value("名前", p.name))
                                PointMark(x: .value("日", p.date), y: .value("g", p.grams)).foregroundStyle(by: .value("名前", p.name)).symbol(by: .value("名前", p.name))
                            }
                            .chartForegroundStyleScale(domain: binder.degus.map(\.name), range: Array([Wood.rust, Wood.moss, Color(red: 0.29, green: 0.42, blue: 0.60), Wood.ink, Color(red: 0.62, green: 0.30, blue: 0.46), Wood.soft].prefix(max(1, min(6, binder.degus.count)))))
                            .chartYScale(domain: (g.min()! - 10)...(g.max()! + 10)).frame(height: 210)
                            ForEach(binder.degus) { d in
                                if let last = dots.last(where: { $0.name == d.name }) { HStack { Text(d.name); Spacer(); Text("\(last.grams)g").bold().monospacedDigit().accessibilityIdentifier("grams-\(d.name)"); Text(title(last.key, "M/d")).font(.caption).foregroundStyle(Wood.soft) } }
                            }
                        }
                    }
                    let water = leaves.compactMap { l in l.waterML.map { (l.key, $0) } }
                    if !water.isEmpty {
                        Block(title: "へったお水", icon: "drop.fill") {
                            Chart(water, id: \.0) { w in BarMark(x: .value("日", DayKey.date(w.0)!, unit: .day), y: .value("mL", w.1)).foregroundStyle(Color(red: 0.45, green: 0.66, blue: 0.78)) }.frame(height: 130)
                        }
                    }
                }
                .padding(16)
            }
            .background(Wood.paper).navigationTitle("歯と体重")
        }
    }
}
