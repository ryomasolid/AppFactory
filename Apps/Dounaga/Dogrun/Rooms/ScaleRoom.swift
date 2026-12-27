import Charts
import SwiftData
import SwiftUI

/// 体重。理想の帯（±10%）の中にいるかを見る。
struct ScaleRoom: View {
    var pup: Pup
    var today: Int
    @Environment(\.modelContext) private var ctx
    @State private var span = 90
    @State private var asking = false
    @State private var text = ""

    private var all: [Page] { pup.pages.filter { $0.kilos != nil }.sorted { $0.stamp < $1.stamp } }
    private var shown: [Page] { all.filter { Stamp.gap($0.stamp, today) <= span } }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Paper("いまの体重", trailing: all.last.map { Say.day($0.stamp) } ?? "") {
                    if let kg = all.last?.kilos {
                        HStack(alignment: .firstTextBaseline) {
                            Text(String(format: "%.1f", kg)).font(.system(size: 54, weight: .heavy, design: .rounded)); Text("kg").font(.title3.bold())
                            Spacer()
                            if let i = pup.ideal { Text(kg - i >= 0.05 ? "理想より +\(Say.kg(kg - i))" : kg - i <= -0.05 ? "理想より −\(Say.kg(i - kg))" : "理想どおり").font(.subheadline.weight(.bold)) }
                        }
                    } else { Text("「きょう」の記録で体重を入れると、ここに出ます。").foregroundStyle(Paint.latte) }
                    Button { text = pup.ideal.map { String(format: "%g", $0) } ?? ""; asking = true } label: {
                        Label(pup.ideal.map { "理想の体重 \(Say.kg($0))" } ?? "理想の体重を決める", systemImage: "target").font(.subheadline.weight(.bold)).frame(maxWidth: .infinity, minHeight: 44).background(Paint.milk, in: RoundedRectangle(cornerRadius: 12))
                    }
                }
                Paper("うつりかわり") {
                    Picker("期間", selection: $span) { Text("3か月").tag(90); Text("1年").tag(365); Text("3年").tag(1095) }.pickerStyle(.segmented)
                    if shown.count < 2 { Text("2回はかると、線になります。").font(.subheadline).foregroundStyle(Paint.latte).frame(maxWidth: .infinity, minHeight: 160) } else { chart }
                    if pup.ideal != nil { Text("青緑の帯は、理想の体重の ±10%。").font(.caption).foregroundStyle(Paint.latte) }
                }
                Paper("さわって確かめる") {
                    touch("ろっ骨", "うすい脂肪ごしに、指で数えられる")
                    touch("上から見て", "腰に くびれ がある")
                    touch("横から見て", "おなかが 後ろへ 上がっている")
                    Text("標準的なミニチュアダックスは5kg前後。骨格は子によって違うので、理想の体重は獣医さんと決めましょう。").font(.caption).foregroundStyle(Paint.latte)
                }
            }
            .padding(16)
        }
        .background(Paint.milk).navigationTitle("体重").navigationBarTitleDisplayMode(.inline)
        .alert("理想の体重（kg）", isPresented: $asking) {
            TextField("4.8", text: $text).keyboardType(.decimalPad)
            Button("決める") { if let v = Say.number(text) { pup.ideal = v; try? ctx.save() } }
            Button("なしにする", role: .destructive) { pup.ideal = nil; try? ctx.save() }
            Button("やめる", role: .cancel) {}
        }
    }

    private var chart: some View {
        let ks = shown.compactMap(\.kilos) + (pup.ideal.map { [$0 * 0.9, $0 * 1.1] } ?? [])
        return Chart {
            if let i = pup.ideal {
                RectangleMark(xStart: nil, xEnd: nil, yStart: .value("下", i * 0.9), yEnd: .value("上", i * 1.1)).foregroundStyle(Paint.blanket.opacity(0.16))
            }
            ForEach(shown) { p in
                LineMark(x: .value("日", Stamp.date(p.stamp)), y: .value("kg", p.kilos ?? 0)).foregroundStyle(Paint.collar).lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
                PointMark(x: .value("日", Stamp.date(p.stamp)), y: .value("kg", p.kilos ?? 0)).foregroundStyle(Paint.collar)
            }
        }
        .chartYScale(domain: (ks.min()! - 0.2)...(ks.max()! + 0.2)).frame(height: 230)
        .environment(\.locale, Locale(identifier: "ja_JP"))
    }

    private func touch(_ a: String, _ b: String) -> some View {
        HStack(alignment: .top) { Text(a).font(.subheadline.weight(.bold)).frame(width: 92, alignment: .leading); Text(b).font(.subheadline); Spacer(minLength: 0) }
    }
}
