import SwiftUI

/// 火山灰の砂と、チンチラのブルーグレー。
enum Dust {
    static let back = Color(red: 0.93, green: 0.94, blue: 0.96)
    static let sand = Color(red: 0.88, green: 0.80, blue: 0.69)
    static let slate = Color(red: 0.24, green: 0.31, blue: 0.44)
    static let stone = Color(red: 0.36, green: 0.38, blue: 0.43)
    static let ice = Color(red: 0.42, green: 0.66, blue: 0.82)
    static let mint = Color(red: 0.36, green: 0.66, blue: 0.58)
    static let amber = Color(red: 0.90, green: 0.60, blue: 0.20)
    static let fire = Color(red: 0.80, green: 0.26, blue: 0.24)

    static func color(_ h: Heat) -> Color { [ice, mint, amber, fire][h.rawValue] }
}

struct SlateButton: ButtonStyle {
    var fill = Dust.slate
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 56)
            .background(fill.opacity(configuration.isPressed ? 0.7 : 1), in: RoundedRectangle(cornerRadius: 20))
    }
}

struct Slab<Inside: View>: View {
    @ViewBuilder var inside: Inside
    var body: some View {
        VStack(alignment: .leading, spacing: 10) { inside }.padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(.white, in: RoundedRectangle(cornerRadius: 24))
    }
}

/// 正面を向いたチンチラの顔。
struct ChinFace: View {
    var fur: Fur
    private var coat: Color {
        switch fur {
        case .standard, .other: Color(red: 0.62, green: 0.66, blue: 0.73)
        case .white: Color(red: 0.93, green: 0.93, blue: 0.94)
        case .beige: Color(red: 0.85, green: 0.74, blue: 0.62)
        case .violet: Color(red: 0.70, green: 0.67, blue: 0.79)
        case .ebony: Color(red: 0.31, green: 0.31, blue: 0.35)
        }
    }

    var body: some View {
        Canvas { g, size in
            let k = min(size.width, size.height) / 100
            g.scaleBy(x: k, y: k)
            func oval(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ c: Color) { g.fill(Path(ellipseIn: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h)), with: .color(c)) }
            /// ふちが毛羽だった丸。
            func fluff(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ c: Color, tufts: Int = 30) {
                var p = Path()
                for n in 0...tufts * 2 {
                    let a = Double(n) / Double(tufts) * .pi, r = n % 2 == 0 ? 1.0 : 0.94
                    let q = CGPoint(x: x + cos(a) * w / 2 * r, y: y + sin(a) * h / 2 * r)
                    if n == 0 { p.move(to: q) } else { p.addLine(to: q) }
                }
                g.fill(p, with: .color(c))
                g.stroke(p, with: .color(c), style: StrokeStyle(lineWidth: 2.4, lineJoin: .round))
            }
            // 耳は大きくて縦長、内がわはくすんだ桃色。
            for s in [-1.0, 1.0] {
                var ear = g
                ear.translateBy(x: 50 + s * 29, y: 25)
                ear.rotate(by: .degrees(s * 24))
                ear.fill(Path(ellipseIn: CGRect(x: -17, y: -24, width: 34, height: 50)), with: .color(coat))
                ear.fill(Path(ellipseIn: CGRect(x: -11.5, y: -18, width: 23, height: 39)), with: .color(Color(red: 0.80, green: 0.66, blue: 0.68)))
            }
            fluff(50, 64, 92, 66, coat)
            fluff(50, 85, 60, 24, .white.opacity(0.9), tufts: 22)
            oval(50, 72, 30, 19, .white.opacity(0.45))
            for s in [-1.0, 1.0] { oval(50 + s * 9, 93, 11, 8, Color(red: 0.88, green: 0.72, blue: 0.70)) }
            for s in [-1.0, 1.0] {
                oval(50 + s * 25, 58, 15, 17, Color(red: 0.12, green: 0.11, blue: 0.14))
                oval(50 + s * 25 + 3, 54, 5, 5, .white)
                for n in 0..<3 {
                    var p = Path()
                    p.move(to: CGPoint(x: 50 + s * 11, y: 73 + Double(n) * 2.4))
                    p.addLine(to: CGPoint(x: 50 + s * 45, y: 68 + Double(n) * 7))
                    g.stroke(p, with: .color(Dust.stone.opacity(0.5)), lineWidth: 0.7)
                }
            }
            oval(50, 69, 8, 5.5, Color(red: 0.85, green: 0.55, blue: 0.56))
            var mouth = Path()
            mouth.move(to: CGPoint(x: 44, y: 77))
            mouth.addQuadCurve(to: CGPoint(x: 50, y: 74), control: CGPoint(x: 48, y: 80))
            mouth.addQuadCurve(to: CGPoint(x: 56, y: 77), control: CGPoint(x: 52, y: 80))
            g.stroke(mouth, with: .color(Dust.stone), lineWidth: 1.2)
        }
        .accessibilityHidden(true)
    }
}

/// 半円の暑さメーター。針は「華氏＋湿度」、70〜170 を描く。
struct HeatDial: View {
    var celsius: Double
    var humidity: Double
    private var heat: Heat { .of(celsius, humidity) }
    private var place: Double { min(1, max(0, (Heat.meter(celsius, humidity) - 70) / 100)) }

    var body: some View {
        GeometryReader { g in
            let r = min(g.size.width / 2 - 16, g.size.height - 26)
            let mid = CGPoint(x: g.size.width / 2, y: g.size.height - 8)
            ZStack {
                arc(mid, r, 0, 0.7, Dust.mint)
                arc(mid, r, 0.7, 0.8, Dust.amber)
                arc(mid, r, 0.8, 1, Dust.fire)
                Capsule().fill(Dust.slate).frame(width: 7, height: r * 0.8).offset(y: -r * 0.4)
                    .rotationEffect(.degrees(-90 + 180 * place)).position(mid).animation(.spring(duration: 0.5), value: place)
                Circle().fill(Dust.slate).frame(width: 24, height: 24).position(mid)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("暑さメーター \(heat.title)")
    }

    private func arc(_ mid: CGPoint, _ r: CGFloat, _ from: Double, _ to: Double, _ c: Color) -> some View {
        Path { $0.addArc(center: mid, radius: r, startAngle: .degrees(180 + 180 * from), endAngle: .degrees(180 + 180 * to), clockwise: false) }
            .stroke(c, style: StrokeStyle(lineWidth: 26))
    }
}

func ja(_ date: Date, _ format: String) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "ja_JP")
    f.dateFormat = format
    return f.string(from: date)
}
