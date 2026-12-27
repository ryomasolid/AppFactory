import SwiftUI

/// 夜の土の中。灯りのような琥珀色と、草の緑。
enum Soil {
    static let deep = Color(red: 0.16, green: 0.10, blue: 0.08), mid = Color(red: 0.25, green: 0.16, blue: 0.12), light = Color(red: 0.36, green: 0.24, blue: 0.17)
    static let room = Color(red: 0.62, green: 0.44, blue: 0.29), amber = Color(red: 1.0, green: 0.75, blue: 0.31), grass = Color(red: 0.55, green: 0.76, blue: 0.40), cream = Color(red: 1.0, green: 0.95, blue: 0.86)
    static let quiet = Color(red: 0.82, green: 0.72, blue: 0.62), red = Color(red: 1.0, green: 0.50, blue: 0.38), ice = Color(red: 0.62, green: 0.82, blue: 0.95)
}

/// 数えた数が、そのまま住む巣。部屋は上から、働きアリ・卵・幼虫・まゆ・女王。
struct NestView: View {
    var count: Count
    var asleep: Bool
    var species: Species

    private struct Rng { var s: UInt64; mutating func next() -> Double { s = s &* 6364136223846793005 &+ 1442695040888963407; return Double(s >> 33) / Double(1 << 31) } }

    var body: some View {
        Canvas { g, z in
            let w = z.width, h = z.height, top = h * 0.17
            // 空と地面
            g.fill(Path(CGRect(x: 0, y: 0, width: w, height: top + 8)), with: .linearGradient(Gradient(colors: asleep ? [Color(red: 0.35, green: 0.48, blue: 0.62), Color(red: 0.78, green: 0.85, blue: 0.90)] : [Color(red: 0.36, green: 0.58, blue: 0.66), Color(red: 0.98, green: 0.84, blue: 0.62)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: top)))
            g.fill(Path(CGRect(x: 0, y: top, width: w, height: h - top)), with: .linearGradient(Gradient(colors: [Soil.light, Soil.mid, Soil.deep]), startPoint: CGPoint(x: 0, y: top), endPoint: CGPoint(x: 0, y: h)))
            var r = Rng(s: 7)
            for _ in 0..<70 { let q = 1.5 + r.next() * 4; g.fill(Path(ellipseIn: CGRect(x: r.next() * w, y: top + 12 + r.next() * (h - top), width: q * 1.5, height: q)), with: .color(.black.opacity(0.18))) }
            for i in 0..<46 { let x = Double(i) / 45 * w; var p = Path(); p.move(to: CGPoint(x: x, y: top + 3)); p.addQuadCurve(to: CGPoint(x: x + 5 * (r.next() - 0.5), y: top - 5 - r.next() * 9), control: CGPoint(x: x + 2, y: top - 4)); g.stroke(p, with: .color(asleep ? .white : Soil.grass), style: StrokeStyle(lineWidth: 2.6, lineCap: .round)) }

            // 部屋の場所（x, y, 半径）。女王の部屋はいつも一番下。
            let all: [(Double, Double, Double)] = [(0.27, 0.35, 0.155), (0.74, 0.40, 0.135), (0.30, 0.60, 0.125), (0.76, 0.655, 0.13), (0.42, 0.86, 0.15), (0.90, 0.88, 0.09), (0.11, 0.80, 0.085)]
            let n = Foreman.rooms(workers: count.workers)
            // 女王(4) と 子ども部屋(2) は はじめから。あとは大きくなるほど足す
            let open = Array([4, 2, 0, 1, 3, 6, 5].prefix(n))
            func rect(_ i: Int) -> CGRect { let a = all[i]; return CGRect(x: a.0 * w - a.2 * w, y: a.1 * h - a.2 * w * 0.62, width: a.2 * w * 2, height: a.2 * w * 1.24) }
            func mid(_ i: Int) -> CGPoint { CGPoint(x: rect(i).midX, y: rect(i).midY) }
            // 通り道
            let gate = CGPoint(x: w * 0.52, y: top)
            for i in open {
                var p = Path(); p.move(to: gate); p.addCurve(to: mid(i), control1: CGPoint(x: w * 0.54, y: h * 0.45), control2: CGPoint(x: w * 0.52, y: mid(i).y))
                g.stroke(p, with: .color(Soil.room), style: StrokeStyle(lineWidth: w * 0.034, lineCap: .round))
            }
            var hill = Path(); hill.move(to: CGPoint(x: w * 0.40, y: top + 7)); hill.addQuadCurve(to: CGPoint(x: w * 0.64, y: top + 7), control: CGPoint(x: w * 0.52, y: top - 22)); g.fill(hill, with: .color(Soil.light)); g.fill(Path(ellipseIn: CGRect(x: w * 0.497, y: top - 10, width: w * 0.046, height: 8)), with: .color(Soil.deep))
            for i in open {
                let q = rect(i); g.fill(Path(ellipseIn: q), with: .radialGradient(Gradient(colors: [Color(red: 0.80, green: 0.60, blue: 0.40), Soil.room]), center: CGPoint(x: q.midX, y: q.minY + q.height * 0.35), startRadius: 2, endRadius: q.width * 0.6))
            }
            // 中のもの
            func spots(_ i: Int, _ k: Int, _ seed: Double, low: Double = 0.55) -> [CGPoint] {
                let q = rect(i)
                return (0..<k).map { j in
                    // 黄金比でずらすと、かたまらずに散らばる
                    let x = k < 6 ? 0.2 + 0.6 * (Double(j) + 0.5) / Double(k) : 0.15 + 0.7 * (seed * 0.37 + Double(j) * 0.618034).truncatingRemainder(dividingBy: 1)
                    let v = (seed * 0.53 + Double(j) * 0.754878).truncatingRemainder(dividingBy: 1) - 0.5
                    return CGPoint(x: q.minX + q.width * x, y: q.minY + q.height * (low + v * 0.42 * (1 - abs(x - 0.5) * 1.5)))
                }
            }
            let brood = 2, larvaRoom = open.contains(3) ? 3 : 2, pupaRoom = open.contains(1) ? 1 : 2
            for p in spots(brood, min(24, count.eggs), 11, low: 0.72) { g.fill(Path(ellipseIn: CGRect(x: p.x - 2.6, y: p.y - 1.8, width: 5.2, height: 3.6)), with: .color(.white)) }
            for p in spots(larvaRoom, min(20, count.larvae), 23, low: larvaRoom == 2 ? 0.5 : 0.66) { var b = Path(); b.addArc(center: p, radius: 4, startAngle: .degrees(150), endAngle: .degrees(20), clockwise: false); g.stroke(b, with: .color(Color(red: 1, green: 0.94, blue: 0.78)), style: StrokeStyle(lineWidth: 4, lineCap: .round)) }
            for p in spots(pupaRoom, min(14, count.pupae), 37, low: pupaRoom == 2 ? 0.34 : 0.7) { let q = CGRect(x: p.x - 7, y: p.y - 4, width: 14, height: 8); g.fill(Path(ellipseIn: q), with: .color(Color(red: 0.93, green: 0.80, blue: 0.56))); g.stroke(Path(ellipseIn: q), with: .color(Color(red: 0.62, green: 0.44, blue: 0.24)), lineWidth: 0.8) }
            let shown = min(46, count.workers)
            let homes = asleep ? [4, 4, 4, 0].filter(open.contains) : open
            for j in 0..<shown { let i = homes[j % homes.count]; let p = spots(i, 14, Double(3 + i), low: 0.6)[j / homes.count % 14]; ant(g, at: p, size: 11, flip: j % 2 == 0, queen: false) }
            if !asleep { for j in 0..<min(5, count.workers / 6) { ant(g, at: CGPoint(x: w * (0.14 + Double(j) * 0.17), y: top - 5), size: 12, flip: j % 2 == 0, queen: false) } }
            if count.queens > 0 { ant(g, at: CGPoint(x: mid(4).x, y: mid(4).y + 2), size: 27, flip: false, queen: true) }
        }
        .accessibilityElement().accessibilityLabel("巣の絵。女王\(count.queens)、働きアリ\(count.workers)、卵\(count.eggs)、幼虫\(count.larvae)、まゆ\(count.pupae)")
    }

    private func ant(_ g: GraphicsContext, at p: CGPoint, size s: CGFloat, flip: Bool, queen: Bool) {
        var g = g; g.translateBy(x: p.x, y: p.y); g.scaleBy(x: flip ? -s / 10 : s / 10, y: s / 10)
        let black = Color(red: 0.10, green: 0.07, blue: 0.06), chest = species == .muneaka ? Color(red: 0.62, green: 0.18, blue: 0.10) : species == .tobiiro ? Color(red: 0.35, green: 0.21, blue: 0.12) : black
        for x in [-1.6, 0.4, 2.2] { var l = Path(); l.move(to: CGPoint(x: x * 0.7, y: 0)); l.addLine(to: CGPoint(x: x * 1.6 - 0.3, y: 2.4)); l.addLine(to: CGPoint(x: x * 2, y: 4.2)); g.stroke(l, with: .color(black), lineWidth: 0.7) }
        g.fill(Path(ellipseIn: CGRect(x: queen ? -11 : -7.6, y: queen ? -3 : -2.2, width: queen ? 9.6 : 5.8, height: queen ? 6 : 4.4)), with: .color(species == .tobiiro ? chest : black))
        g.fill(Path(ellipseIn: CGRect(x: -2.4, y: -1.6, width: 5, height: 3)), with: .color(chest))
        g.fill(Path(ellipseIn: CGRect(x: 2.2, y: -2, width: 4, height: 3.7)), with: .color(species == .tobiiro ? chest : black))
        var a = Path(); a.move(to: CGPoint(x: 5.2, y: -1.4)); a.addLine(to: CGPoint(x: 6.8, y: -3.8)); a.addLine(to: CGPoint(x: 9, y: -2.8)); g.stroke(a, with: .color(black), lineWidth: 0.6)
        if queen { for x in [-9.0, -6.8, -4.8] { var b = Path(); b.move(to: CGPoint(x: x, y: -2.3)); b.addQuadCurve(to: CGPoint(x: x, y: 2.3), control: CGPoint(x: x + 1, y: 0)); g.stroke(b, with: .color(Soil.amber.opacity(0.8)), lineWidth: 0.5) }
            var c = Path(); c.move(to: CGPoint(x: 2.6, y: -2.2)); for (x, y) in [(2.4, -4.4), (3.5, -3.2), (4.3, -4.9), (5.0, -3.2), (6.1, -4.3), (5.8, -2.1)] { c.addLine(to: CGPoint(x: x, y: y)) }; c.closeSubpath(); g.fill(c, with: .color(Soil.amber)) }
    }
}

struct Chamber<V: View>: View {
    var title: String?
    var side: String?
    let inner: V
    init(_ title: String? = nil, side: String? = nil, @ViewBuilder _ v: () -> V) { self.title = title; self.side = side; inner = v() }
    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            if let title { HStack { Text(title).font(.headline.weight(.heavy)).foregroundStyle(Soil.amber); Spacer(); if let side { Text(side).font(.footnote.weight(.bold)).foregroundStyle(Soil.quiet) } } }
            inner
        }.padding(17).frame(maxWidth: .infinity, alignment: .leading).background(Soil.mid, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

struct AmberButton: ButtonStyle {
    @Environment(\.isEnabled) private var ok
    func makeBody(configuration c: Configuration) -> some View {
        c.label.font(.headline.weight(.heavy)).foregroundStyle(Soil.deep).frame(maxWidth: .infinity, minHeight: 56).background(Soil.amber.opacity(!ok ? 0.4 : c.isPressed ? 0.7 : 1), in: Capsule())
    }
}
