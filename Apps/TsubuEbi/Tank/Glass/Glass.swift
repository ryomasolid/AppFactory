import SwiftUI

/// 夜の水そう。
enum Glass {
    static let deep = Color(red: 0.03, green: 0.13, blue: 0.17), water = Color(red: 0.06, green: 0.27, blue: 0.32), pane = Color(red: 0.09, green: 0.22, blue: 0.27)
    static let coral = Color(red: 1.0, green: 0.45, blue: 0.38), moss = Color(red: 0.55, green: 0.82, blue: 0.47), foam = Color(red: 0.70, green: 0.85, blue: 0.87), amber = Color(red: 1.0, green: 0.78, blue: 0.36)
    static let sky = LinearGradient(colors: [water, deep], startPoint: .top, endPoint: .bottom)
}

struct CoralButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).foregroundStyle(Glass.deep).frame(maxWidth: .infinity, minHeight: 54).background(Glass.coral, in: RoundedRectangle(cornerRadius: 27)).opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// ガラスの板。
struct Pane<V: View>: View {
    var title: String?
    @ViewBuilder var content: V
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title { Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Glass.foam) }
            content
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading).background(Glass.pane, in: RoundedRectangle(cornerRadius: 20))
        .overlay { RoundedRectangle(cornerRadius: 20).stroke(.white.opacity(0.09)) }
    }
}

struct AlarmPane: View {
    var alarm: Alarm
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            RoundedRectangle(cornerRadius: 3).fill(alarm.strong ? Glass.coral : Glass.amber).frame(width: 5)
            VStack(alignment: .leading, spacing: 5) { Text(alarm.title).font(.headline).foregroundStyle(alarm.strong ? Glass.coral : Glass.amber); Text(alarm.detail).font(.subheadline) }
        }
        .fixedSize(horizontal: false, vertical: true).padding(16).frame(maxWidth: .infinity, alignment: .leading).background(Glass.pane, in: RoundedRectangle(cornerRadius: 20)).accessibilityElement(children: .combine)
    }
}

/// 横向きのエビ。腹に卵をかかえた姿も描ける。
struct ShrimpArt: View {
    var breed: Breed
    var eggs = false
    /// 卵に目が見えている
    var eyed = false

    var body: some View {
        Canvas { c, s in ShrimpArt.draw(&c, CGRect(origin: .zero, size: s), breed, eggs: eggs, eyed: eyed) }.aspectRatio(1.55, contentMode: .fit).accessibilityHidden(true)
    }

    static func draw(_ ctx: inout GraphicsContext, _ r: CGRect, _ breed: Breed, eggs: Bool, eyed: Bool = false, flip: Bool = false) {
        var c = ctx
        let k = min(r.width / 155, r.height / 100)
        c.translateBy(x: r.midX, y: r.midY)
        c.scaleBy(x: flip ? -k : k, y: k)
        c.translateBy(x: -77.5, y: -50)
        let white = Color(red: 0.99, green: 0.97, blue: 0.95)
        let (base, stripe): (Color, Color) = switch breed {
        case .redBee: (white, Color(red: 0.88, green: 0.16, blue: 0.13))
        case .blackBee: (white, Color(red: 0.13, green: 0.12, blue: 0.16))
        case .golden: (Color(red: 1, green: 0.90, blue: 0.72), Color(red: 0.97, green: 0.73, blue: 0.40))
        case .cherry: (Color(red: 0.93, green: 0.27, blue: 0.20), Color(red: 0.76, green: 0.11, blue: 0.10))
        case .minami: (Color(red: 0.67, green: 0.75, blue: 0.62), Color(red: 0.42, green: 0.52, blue: 0.40))
        }
        func line(_ pts: [CGPoint], _ col: Color, _ w: Double) {
            var p = Path(); p.move(to: pts[0])
            if pts.count == 3 { p.addQuadCurve(to: pts[2], control: pts[1]) } else { p.addLine(to: pts[1]) }
            c.stroke(p, with: .color(col), style: StrokeStyle(lineWidth: w, lineCap: .round))
        }
        // ひげ
        line([CGPoint(x: 24, y: 42), CGPoint(x: 4, y: 20), CGPoint(x: 40, y: 3)], stripe.opacity(0.9), 1.6)
        line([CGPoint(x: 24, y: 44), CGPoint(x: -6, y: 40), CGPoint(x: 2, y: 74)], stripe.opacity(0.9), 1.6)
        // 足
        for i in 0..<5 { let x = 40 + Double(i) * 8; line([CGPoint(x: x, y: 60), CGPoint(x: x - 8, y: 74), CGPoint(x: x - 4, y: 88)], base.opacity(0.9), 2.4) }
        // しっぽのうちわ
        for (dx, dy) in [(20.0, -4.0), (22, 7), (15, 17)] {
            var f = Path(); f.move(to: CGPoint(x: 128, y: 66)); f.addQuadCurve(to: CGPoint(x: 128 + dx, y: 66 + dy), control: CGPoint(x: 134 + dx * 0.4, y: 58 + dy)); f.addQuadCurve(to: CGPoint(x: 128, y: 66), control: CGPoint(x: 126 + dx * 0.4, y: 76 + dy))
            c.fill(f, with: .color(stripe))
        }
        // 腹足と卵
        for i in 0..<5 { let x = 78 + Double(i) * 10; line([CGPoint(x: x, y: 62), CGPoint(x: x - 3, y: eggs ? 78 : 74)], base.opacity(0.85), 4) }
        if eggs {
            let col = breed.isBee ? Color(red: 0.62, green: 0.36, blue: 0.22) : Color(red: 0.88, green: 0.78, blue: 0.32)
            for i in 0..<15 {
                let x = 70 + Double(i % 6) * 9 + (i / 6 == 1 ? 4 : 0), y = 63 + Double(i / 6) * 8 - Double(i % 6) * 0.2
                c.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 10, height: 10)), with: .color(col))
                c.fill(Path(ellipseIn: CGRect(x: x + 2, y: y + 2, width: 3, height: 3)), with: .color(.white.opacity(0.6)))
                if eyed { c.fill(Path(ellipseIn: CGRect(x: x + 5, y: y + 4, width: 3, height: 3)), with: .color(.black)) }
            }
        }
        // 体：背中がまるい
        var b = Path()
        b.move(to: CGPoint(x: 18, y: 46))
        b.addCurve(to: CGPoint(x: 84, y: 24), control1: CGPoint(x: 34, y: 30), control2: CGPoint(x: 58, y: 23))
        b.addCurve(to: CGPoint(x: 133, y: 66), control1: CGPoint(x: 112, y: 25), control2: CGPoint(x: 130, y: 42))
        b.addCurve(to: CGPoint(x: 76, y: 66), control1: CGPoint(x: 118, y: 58), control2: CGPoint(x: 100, y: 70))
        b.addCurve(to: CGPoint(x: 18, y: 46), control1: CGPoint(x: 48, y: 72), control2: CGPoint(x: 28, y: 62))
        c.fill(b, with: .color(base))
        var i = c
        i.clip(to: b)
        for (x, w) in [(18.0, 24.0), (66, 22), (104, 20)] {
            var z = Path(); z.move(to: CGPoint(x: x, y: 10)); z.addQuadCurve(to: CGPoint(x: x + 4, y: 90), control: CGPoint(x: x + 12, y: 50)); z.addLine(to: CGPoint(x: x + w + 2, y: 90)); z.addQuadCurve(to: CGPoint(x: x + w, y: 10), control: CGPoint(x: x + w + 12, y: 50)); z.closeSubpath()
            i.fill(z, with: .color(stripe))
        }
        for x in [62.0, 74, 86, 98, 109, 119] { var l = Path(); l.move(to: CGPoint(x: x, y: 20)); l.addQuadCurve(to: CGPoint(x: x - 2, y: 74), control: CGPoint(x: x + 8, y: 48)); i.stroke(l, with: .color(.black.opacity(0.13)), lineWidth: 1.5) }
        i.fill(Path(ellipseIn: CGRect(x: 40, y: 27, width: 60, height: 10)), with: .color(.white.opacity(0.35)))
        // 目
        c.fill(Path(ellipseIn: CGRect(x: 23, y: 34, width: 12, height: 12)), with: .color(Color(red: 0.08, green: 0.06, blue: 0.08)))
        c.fill(Path(ellipseIn: CGRect(x: 25.5, y: 36, width: 4, height: 4)), with: .color(.white))
    }
}

/// 記録している数だけ（多いときは9匹まで）エビがいる水そう。
struct Aquarium: View {
    var breed: Breed
    var count: Int
    var berried: Int
    /// 文字にかくれないよう、群れを上へよせる割合
    var lift = 0.74
    @Environment(\.accessibilityReduceMotion) private var still

    private static let spots: [(Double, Double, Double, Bool)] = [(0.30, 0.80, 1.0, false), (0.72, 0.72, 0.92, true), (0.55, 0.90, 0.78, false), (0.16, 0.56, 0.62, true), (0.84, 0.48, 0.58, false), (0.47, 0.60, 0.66, true), (0.86, 0.91, 0.66, true), (0.12, 0.93, 0.6, false), (0.60, 0.38, 0.5, false)]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 15, paused: still)) { tl in
            Canvas { c, s in
                let t = still ? 0 : tl.date.timeIntervalSinceReferenceDate, w = s.width, h = s.height
                c.fill(Path(CGRect(origin: .zero, size: s)), with: .linearGradient(Gradient(colors: [Color(red: 0.13, green: 0.52, blue: 0.56), Glass.water, Glass.deep]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
                for i in 0..<4 { var p = Path(); let x = w * (0.1 + Double(i) * 0.26); p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x + w * 0.09, y: 0)); p.addLine(to: CGPoint(x: x + w * 0.02, y: h)); p.addLine(to: CGPoint(x: x - w * 0.2, y: h)); c.fill(p, with: .color(.white.opacity(0.05))) }
                // 水草
                for i in 0..<13 {
                    let x = w * (0.03 + Double(i) * 0.079), tall = h * (0.24 + 0.17 * abs(sin(Double(i) * 2.3))), sway = sin(t * 0.8 + Double(i)) * 5
                    var p = Path(); p.move(to: CGPoint(x: x, y: h * 0.93)); p.addQuadCurve(to: CGPoint(x: x + sway + 7, y: h * 0.93 - tall), control: CGPoint(x: x - 13, y: h * 0.93 - tall / 2))
                    c.stroke(p, with: .color(Color(red: 0.24, green: 0.55 + 0.03 * Double(i % 5), blue: 0.34).opacity(0.85)), style: StrokeStyle(lineWidth: 7, lineCap: .round))
                }
                // ソイルと石
                var soil = Path(); soil.move(to: CGPoint(x: 0, y: h * 0.90)); soil.addQuadCurve(to: CGPoint(x: w, y: h * 0.88), control: CGPoint(x: w * 0.5, y: h * 0.84)); soil.addLine(to: CGPoint(x: w, y: h)); soil.addLine(to: CGPoint(x: 0, y: h))
                c.fill(soil, with: .color(Color(red: 0.17, green: 0.12, blue: 0.11)))
                c.fill(Path(ellipseIn: CGRect(x: w * 0.56, y: h * 0.76, width: w * 0.34, height: h * 0.2)), with: .color(Color(red: 0.32, green: 0.38, blue: 0.40)))
                c.fill(Path(ellipseIn: CGRect(x: w * 0.60, y: h * 0.755, width: w * 0.25, height: h * 0.075)), with: .color(Color(red: 0.36, green: 0.62, blue: 0.36)))
                for i in 0..<9 { let y = h * (1 - (t * 0.05 + Double(i) * 0.11).truncatingRemainder(dividingBy: 1)); c.stroke(Path(ellipseIn: CGRect(x: w * 0.93 + sin(t + Double(i) * 2) * 4, y: y, width: 5 + Double(i % 3) * 2, height: 5 + Double(i % 3) * 2)), with: .color(.white.opacity(0.5)), lineWidth: 1.2) }
                let n = min(count, Self.spots.count)
                for i in (0..<n).reversed() {
                    let (x, y, k, f) = Self.spots[i], u = min(w * 0.36, h * 0.52) * k
                    let dx = sin(t * 0.5 + Double(i) * 1.7) * 6, dy = sin(t * 0.9 + Double(i)) * 2.5
                    ShrimpArt.draw(&c, CGRect(x: w * x - u / 2 + dx, y: h * y * lift - u * 0.33 + dy, width: u, height: u * 0.65), breed, eggs: i < berried, flip: f)
                }
            }
        }
        .accessibilityElement(children: .ignore).accessibilityLabel("エビが泳ぐ水そう")
    }
}
