import Charts
import SwiftUI

/// 体重と温度のうつりかわり。
struct BodyScreen: View {
    var dragon: Dragon
    @State private var span = 90

    struct Dot: Identifiable { var id: Int; var date: Date; var value: Double }

    private func dots(_ key: KeyPath<Day, Double?>) -> [Dot] {
        let from = Stamp.back(span)
        return dragon.sorted.reversed().compactMap { d in d.stamp > from ? d[keyPath: key].map { Dot(id: d.stamp, date: Stamp.date(d.stamp), value: $0) } : nil }
    }

    var body: some View {
        let weights = dots(\.weight), hots = dots(\.hot), cools = dots(\.cool)
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Picker("期間", selection: $span) { Text("30日").tag(30); Text("90日").tag(90); Text("1年").tag(365) }.pickerStyle(.segmented)
                    Slab(tag: "体重") {
                        if let last = weights.last {
                            HStack(alignment: .firstTextBaseline) {
                                Text("\(last.value.short)g").font(.system(size: 38, weight: .black))
                                if weights.count > 1 { let d = last.value - weights[0].value; Text("\(d >= 0 ? "+" : "−")\(abs(d).short)g").font(.headline).foregroundStyle(Desert.faint) }
                            }
                            Chart(weights) {
                                LineMark(x: .value("日", $0.date), y: .value("g", $0.value)).foregroundStyle(Desert.clay).lineStyle(StrokeStyle(lineWidth: 4, lineCap: .round))
                                PointMark(x: .value("日", $0.date), y: .value("g", $0.value)).foregroundStyle(Desert.clay)
                            }
                            .chartYScale(domain: .automatic(includesZero: false)).frame(height: 190)
                        } else { none }
                    }
                    Slab(tag: "温度") {
                        if hots.isEmpty && cools.isEmpty { none } else {
                            Chart {
                                RectangleMark(yStart: .value("下", 38), yEnd: .value("上", 43)).foregroundStyle(Desert.sun.opacity(0.28))
                                RectangleMark(yStart: .value("下", 21), yEnd: .value("上", 29)).foregroundStyle(Desert.sky.opacity(0.15))
                                ForEach(hots) { LineMark(x: .value("日", $0.date), y: .value("℃", $0.value), series: .value("場所", "ひなた")).foregroundStyle(Desert.clay) }
                                ForEach(cools) { LineMark(x: .value("日", $0.date), y: .value("℃", $0.value), series: .value("場所", "すずしい側")).foregroundStyle(Desert.sky) }
                            }
                            .chartYScale(domain: 15...50).frame(height: 210)
                            HStack(spacing: 16) { key("バスキング", Desert.clay); key("すずしい側", Desert.sky); Text("帯はめやす").foregroundStyle(Desert.faint) }.font(.caption.weight(.bold))
                        }
                    }
                    let shed = dragon.sorted.filter { $0.marks.contains(.shed) }
                    Slab(tag: "脱皮") {
                        if let s = shed.first { Text("さいごの脱皮は \(Stamp.text(s.stamp))").font(.headline); Text("これまでに \(shed.count)日 記録しました。").font(.subheadline).foregroundStyle(Desert.faint) } else { Text("記録で「脱皮中」をえらぶと、ここに残ります。").font(.subheadline).foregroundStyle(Desert.faint) }
                    }
                }
                .padding(16)
            }
            .background(Desert.sand).navigationTitle("からだ")
        }
    }

    private var none: some View { Text("この期間の記録はありません。").font(.subheadline).foregroundStyle(Desert.faint).frame(maxWidth: .infinity, minHeight: 80) }
    private func key(_ t: String, _ c: Color) -> some View { HStack(spacing: 5) { Capsule().fill(c).frame(width: 18, height: 5); Text(t) } }
}
