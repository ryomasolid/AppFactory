import SwiftUI

/// 森の色と、どんぐりの部品。
enum Twig {
    static let moss = Color(red: 0.24, green: 0.38, blue: 0.25), fern = Color(red: 0.49, green: 0.63, blue: 0.36), bark = Color(red: 0.29, green: 0.19, blue: 0.12)
    static let paper = Color(red: 0.95, green: 0.95, blue: 0.88), leaf = Color(red: 0.86, green: 0.89, blue: 0.76), acorn = Color(red: 0.74, green: 0.44, blue: 0.18)
    static let maple = Color(red: 0.80, green: 0.27, blue: 0.14), gold = Color(red: 0.91, green: 0.66, blue: 0.20), dim = Color(red: 0.42, green: 0.40, blue: 0.30), frost = Color(red: 0.22, green: 0.44, blue: 0.62)

    static func of(_ m: Mood) -> Color { [Color(red: 0.93, green: 0.60, blue: 0.62), fern, gold, maple][m.rawValue] }
    static func of(_ r: SeasonRing.Room) -> Color {
        switch r { case .danger, .chilly: frost; case .coolish: Color(red: 0.36, green: 0.58, blue: 0.60); case .comfy: moss; case .warm: acorn; case .hot: maple }
    }
}

/// 葉っぱのような、左上と右下だけ丸い面。
struct Leaf: ViewModifier {
    var fill = Color.white
    func body(content: Content) -> some View {
        content.padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(fill, in: UnevenRoundedRectangle(topLeadingRadius: 34, bottomLeadingRadius: 10, bottomTrailingRadius: 34, topTrailingRadius: 10))
    }
}
extension View {
    func leaf(_ fill: Color = .white) -> some View { modifier(Leaf(fill: fill)) }
    func heading() -> some View { font(.system(.headline, design: .serif, weight: .bold)).foregroundStyle(Twig.moss) }
}

struct BigLeafButton: ButtonStyle {
    func makeBody(configuration c: Configuration) -> some View {
        c.label.font(.title3.bold()).foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 60)
            .background(Twig.moss, in: UnevenRoundedRectangle(topLeadingRadius: 30, bottomLeadingRadius: 10, bottomTrailingRadius: 30, topTrailingRadius: 10)).opacity(c.isPressed ? 0.8 : 1)
    }
}

/// 5本の しま模様の しっぽを巻いた リス。
struct Squirrel: View {
    var mood: Mood
    var asleep = false
    var body: some View {
        Canvas { g, s in
            let u = min(s.width, s.height) / 100
            g.translateBy(x: (s.width - 100 * u) / 2 + 9 * u, y: (s.height - 100 * u) / 2 + 4 * u); g.scaleBy(x: u * 0.92, y: u * 0.92)
            let fur = Color(red: 0.78, green: 0.52, blue: 0.27), dark = Twig.bark, cream = Color(red: 0.98, green: 0.91, blue: 0.76)
            // しっぽ
            var t = Path(); t.move(to: CGPoint(x: 30, y: 84)); t.addCurve(to: CGPoint(x: 26, y: 22), control1: CGPoint(x: -4, y: 82), control2: CGPoint(x: 2, y: 34))
            g.stroke(t, with: .color(dark), style: StrokeStyle(lineWidth: mood == .wild ? 25 : 20, lineCap: .round))
            g.stroke(t, with: .color(fur), style: StrokeStyle(lineWidth: 12, lineCap: .round))
            g.stroke(t, with: .color(cream), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            // 体としま
            let body = Path(ellipseIn: CGRect(x: 24, y: 42, width: 46, height: 50))
            g.fill(body, with: .color(fur))
            var c = g; c.clip(to: body)
            for i in 0..<5 {
                var p = Path(); let x = 25 + CGFloat(i) * 6; p.move(to: CGPoint(x: x + 14, y: 38)); p.addQuadCurve(to: CGPoint(x: x + 2, y: 94), control: CGPoint(x: x - 6, y: 62))
                c.stroke(p, with: .color(i % 2 == 0 ? dark : cream), lineWidth: 3.6)
            }
            g.fill(Path(ellipseIn: CGRect(x: 48, y: 54, width: 22, height: 34)), with: .color(cream))
            g.fill(Path(ellipseIn: CGRect(x: 40, y: 85, width: 32, height: 9)), with: .color(fur))
            // 頭
            for x in [48.0, 68.0] { g.fill(Path(ellipseIn: CGRect(x: x, y: 8, width: 14, height: 17)), with: .color(dark)); g.fill(Path(ellipseIn: CGRect(x: x + 3, y: 11, width: 8, height: 11)), with: .color(cream)) }
            g.fill(Path(ellipseIn: CGRect(x: 40, y: 14, width: 48, height: 40)), with: .color(fur))
            g.fill(Path(ellipseIn: CGRect(x: 62, y: 31, width: 30, height: 23)), with: .color(cream))
            g.fill(Path(ellipseIn: CGRect(x: 38, y: 33, width: 22, height: 19)), with: .color(cream))
            var band = Path(); band.move(to: CGPoint(x: 44, y: 31)); band.addQuadCurve(to: CGPoint(x: 84, y: 30), control: CGPoint(x: 63, y: 18))
            g.stroke(band, with: .color(dark), style: StrokeStyle(lineWidth: 3.4, lineCap: .round))
            for x in [55.0, 75.0] {
                if asleep {
                    var e = Path(); e.addArc(center: CGPoint(x: x, y: 32), radius: 4, startAngle: .degrees(20), endAngle: .degrees(160), clockwise: false); g.stroke(e, with: .color(.black), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                } else {
                    g.fill(Path(ellipseIn: CGRect(x: x - 4, y: 27, width: 8, height: 9)), with: .color(.black)); g.fill(Path(ellipseIn: CGRect(x: x - 1.8, y: 28.5, width: 3, height: 3)), with: .color(.white))
                    if mood.rawValue >= 2 { var b = Path(); let k = x < 60 ? 1.0 : -1.0; b.move(to: CGPoint(x: x - 5 * k, y: 22)); b.addLine(to: CGPoint(x: x + 4 * k, y: 26)); g.stroke(b, with: .color(dark), style: StrokeStyle(lineWidth: 2.6, lineCap: .round)) }
                }
            }
            g.fill(Path(ellipseIn: CGRect(x: 63, y: 37, width: 6, height: 4.5)), with: .color(dark))
            if mood == .sweet && !asleep { for x in [47.0, 78.0] { g.fill(Path(ellipseIn: CGRect(x: x, y: 39, width: 8, height: 5)), with: .color(Color.pink.opacity(0.45))) } }
            // どんぐり
            g.fill(Path(ellipseIn: CGRect(x: 60, y: 60, width: 15, height: 19)), with: .color(Twig.acorn)); g.fill(Path(roundedRect: CGRect(x: 58.5, y: 58, width: 18, height: 8), cornerRadius: 4), with: .color(dark))
        }
        .accessibilityHidden(true)
    }
}

/// 年輪のような1年。上が1月、時計まわり。
struct YearRing: View {
    var moods: [Mood?]
    var now: Int?
    var body: some View {
        Canvas { g, s in
            let c = CGPoint(x: s.width / 2, y: s.height / 2), r = min(s.width, s.height) / 2 - 26, w = r * 0.24
            for (i, m) in moods.enumerated() {
                let a: Double = Double(i) * 360 / 52 - 90
                var p = Path(); p.addArc(center: c, radius: r - w / 2, startAngle: .degrees(a + 0.7), endAngle: .degrees(a + 6.2), clockwise: false)
                g.stroke(p, with: .color(m.map(Twig.of) ?? Twig.leaf), lineWidth: w)
                if i == now { var q = Path(); q.addArc(center: c, radius: r + 4, startAngle: .degrees(a + 0.7), endAngle: .degrees(a + 6.2), clockwise: false); g.stroke(q, with: .color(Twig.bark), style: StrokeStyle(lineWidth: 5, lineCap: .round)) }
            }
            for m in 0..<12 {
                let a: Double = (Double(m) + 0.5) * .pi / 6 - .pi / 2
                let far: Double = Double(r) + 16
                let spot = CGPoint(x: Double(c.x) + cos(a) * far, y: Double(c.y) + sin(a) * far)
                g.draw(Text("\(m + 1)月").font(.system(size: 11, weight: .bold)).foregroundStyle(Twig.dim), at: spot)
            }
        }
        .accessibilityElement().accessibilityLabel("1年のきげんの輪。記録のある週は\(moods.compactMap { $0 }.count)週")
    }
}

struct WordCard: View {
    var word: SeasonRing.Word
    var body: some View {
        let urgent = word.weight == .urgent
        VStack(alignment: .leading, spacing: 6) {
            Label(word.title, systemImage: urgent ? "phone.fill" : word.weight == .watch ? "exclamationmark.circle.fill" : "info.circle.fill").font(.headline)
            Text(word.body).font(.subheadline)
        }
        .foregroundStyle(urgent ? .white : Twig.bark).leaf(urgent ? Twig.maple : word.weight == .watch ? Color(red: 0.99, green: 0.90, blue: 0.70) : Twig.leaf)
        .accessibilityElement(children: .combine)
    }
}
