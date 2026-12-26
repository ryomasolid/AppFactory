import SwiftUI

/// ごはん。野菜と虫の割合を、年齢のめやすとくらべる。
struct MealScreen: View {
    var dragon: Dragon

    var body: some View {
        let facts = dragon.days.map(\.fact)
        let ideal = Plate.ideal(months: dragon.months())
        let share = Plate.week(facts)
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Slab(tag: "この7日間のお皿") {
                        HStack(spacing: 18) {
                            Dish(greens: share, ideal: ideal.greens).frame(width: 156, height: 156)
                            VStack(alignment: .leading, spacing: 10) {
                                if let share {
                                    ratio("野菜", share, Desert.leaf)
                                    ratio("虫", 1 - share, Desert.bug)
                                } else { Text("食べた日が3日たまると、割合が出ます。").font(.subheadline).foregroundStyle(Desert.faint) }
                            }
                        }
                        Text(verdict(share, ideal)).font(.headline)
                        Text("白い線が \(ideal.title)のめやす（野菜 \(Int(ideal.greens * 100))%）です。").font(.caption).foregroundStyle(Desert.faint)
                    }
                    Slab(tag: "1日ごと") { strip(facts) }
                    Slab(tag: "年齢のめやす") {
                        ForEach([Plate.ideal(months: 0), Plate.ideal(months: 8), Plate.ideal(months: 24)], id: \.title) { p in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack { Text(p.title).font(.subheadline.weight(p.title == ideal.title ? .black : .semibold)); if p.title == ideal.title { Text("いまここ").font(.caption2.weight(.heavy)).foregroundStyle(.white).padding(.horizontal, 8).padding(.vertical, 3).background(Desert.clay, in: Capsule()) } }
                                GeometryReader { g in HStack(spacing: 3) { Desert.leaf.frame(width: g.size.width * p.greens); Desert.bug }.clipShape(Capsule()) }.frame(height: 14)
                            }
                            .accessibilityElement(children: .ignore).accessibilityLabel("\(p.title) 野菜 \(Int(p.greens * 100))パーセント")
                        }
                        Text("緑が野菜、茶が虫。割合は資料によって幅があり、中間の値を使っています。生まれた日は「設定」から入れられます。").font(.caption).foregroundStyle(Desert.faint)
                    }
                }
                .padding(16)
            }
            .background(Desert.sand).navigationTitle("ごはん")
        }
    }

    private func ratio(_ name: String, _ v: Double, _ c: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) { Circle().fill(c).frame(width: 12); Text(name).font(.headline); Text("\(Int((v * 100).rounded()))%").font(.system(size: 28, weight: .black)).foregroundStyle(c) }
    }

    private func verdict(_ s: Double?, _ p: Plate) -> String {
        guard let s else { return "まずは3日、つけてみましょう" }
        return s < p.greens - 0.25 ? "虫が多めです" : s > p.greens + 0.25 ? "野菜が多めです" : "いいバランスです"
    }

    private func strip(_ facts: [Fact]) -> some View {
        HStack(alignment: .bottom, spacing: 6) {
            ForEach((0..<7).reversed(), id: \.self) { n in
                let s = Stamp.back(n), f = facts.first { $0.stamp == s }
                VStack(spacing: 3) {
                    ForEach(0..<(f?.bugs ?? 0), id: \.self) { _ in Image(systemName: "ant.fill").foregroundStyle(Desert.bug) }
                    ForEach(0..<(f?.greens ?? 0), id: \.self) { _ in Image(systemName: "leaf.fill").foregroundStyle(Desert.leaf) }
                    if f == nil || f!.bugs + f!.greens == 0 { Text("–").foregroundStyle(Desert.faint) }
                    Circle().fill(f?.calcium == true ? Desert.sun : .clear).stroke(Desert.sun, lineWidth: f?.calcium == true ? 0 : 1).frame(width: 9, height: 9).padding(.top, 3)
                    Text(Stamp.text(s, "E")).font(.caption.weight(.bold))
                }
                .font(.subheadline).frame(maxWidth: .infinity).accessibilityElement(children: .ignore)
                .accessibilityLabel("\(Stamp.text(s)) 野菜\(f?.greens ?? 0) 虫\(f?.bugs ?? 0) カルシウム\(f?.calcium == true ? "あり" : "なし")")
            }
        }
        .frame(minHeight: 120, alignment: .bottom)
        .overlay(alignment: .topTrailing) { HStack(spacing: 4) { Circle().fill(Desert.sun).frame(width: 9); Text("カルシウム").font(.caption2) }.offset(y: -34) }
    }
}

/// 上から見たお皿。緑＝野菜、茶＝虫。
struct Dish: View {
    var greens: Double?
    var ideal: Double
    var body: some View {
        Canvas { c, s in
            let mid = CGPoint(x: s.width / 2, y: s.height / 2), r = min(s.width, s.height) / 2
            func slice(_ a: Double, _ b: Double, _ col: Color) {
                var p = Path(); p.move(to: mid)
                p.addArc(center: mid, radius: r * 0.82, startAngle: .degrees(a * 360 - 90), endAngle: .degrees(b * 360 - 90), clockwise: false); p.closeSubpath()
                c.fill(p, with: .color(col))
            }
            c.fill(Path(ellipseIn: CGRect(x: mid.x - r, y: mid.y - r, width: r * 2, height: r * 2)), with: .color(Desert.dune))
            if let greens { slice(0, greens, Desert.leaf); slice(greens, 1, Desert.bug) } else { slice(0, 0.9999, Desert.sand) }
            let a = (ideal * 360 - 90) * .pi / 180
            var line = Path(); line.move(to: mid); line.addLine(to: CGPoint(x: mid.x + cos(a) * r, y: mid.y + sin(a) * r))
            c.stroke(line, with: .color(.white), style: StrokeStyle(lineWidth: 5, lineCap: .round))
        }
        .accessibilityHidden(true)
    }
}
