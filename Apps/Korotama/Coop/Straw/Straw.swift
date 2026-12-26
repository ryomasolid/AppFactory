import SwiftUI

/// うす緑の朝もやと、紙のたまごトレー。
enum Straw {
    static let mist = Color(red: 0.925, green: 0.945, blue: 0.915)
    static let ink = Color(red: 0.13, green: 0.18, blue: 0.25)
    static let indigo = Color(red: 0.21, green: 0.29, blue: 0.50)
    static let yolk = Color(red: 0.98, green: 0.72, blue: 0.16)
    static let pulp = Color(red: 0.69, green: 0.66, blue: 0.60)
    static let hole = Color(red: 0.56, green: 0.53, blue: 0.48)
    static let quiet = Color(red: 0.38, green: 0.43, blue: 0.47)
    static let red = Color(red: 0.72, green: 0.16, blue: 0.18)
}

struct YolkButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.title3.bold()).foregroundStyle(Straw.ink).frame(maxWidth: .infinity).frame(height: 60)
            .background(Straw.yolk, in: RoundedRectangle(cornerRadius: 18)).overlay(alignment: .bottom) { RoundedRectangle(cornerRadius: 18).stroke(Straw.ink.opacity(0.16), lineWidth: 1) }
            .offset(y: configuration.isPressed ? 2 : 0)
    }
}

struct Sheetlet: ViewModifier {
    func body(content: Content) -> some View { content.padding(16).frame(maxWidth: .infinity, alignment: .leading).background(.white, in: RoundedRectangle(cornerRadius: 16)) }
}
extension View { func sheetlet() -> some View { modifier(Sheetlet()) } }

struct Head: View {
    var text: String
    var body: some View { Text(text).font(.title3.bold()).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 8).accessibilityAddTraits(.isHeader) }
}

struct AdviceCard: View {
    var a: Reckon.Advice
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(a.head, systemImage: a.grave ? "cross.case.fill" : "lightbulb.fill").font(.headline)
            Text(a.body).font(.subheadline)
        }
        .foregroundStyle(a.grave ? .white : Straw.ink).padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(a.grave ? Straw.red : Color(red: 1, green: 0.90, blue: 0.62), in: RoundedRectangle(cornerRadius: 16)).accessibilityElement(children: .combine)
    }
}

/// 1こずつもようのちがう、うずらのたまご。
struct EggArt: View {
    var shell: Shell
    var seed: UInt64
    init(kind: Shell, seed: UInt64) { (shell, self.seed) = (kind, seed) }
    init(_ egg: Egg) { shell = egg.shell; let u = egg.id.uuid; seed = [u.0, u.1, u.2, u.3, u.4, u.5].reduce(17) { $0 &* 257 &+ UInt64($1) } }

    var body: some View {
        Canvas { c, s in
            var r = seed | 1
            func roll() -> Double { r ^= r << 13; r ^= r >> 7; r ^= r << 17; return Double(r % 1000) / 1000 }
            for _ in 0..<4 { _ = roll() }
            let k = shell == .small ? 0.66 : 1.0, w = s.width * k, h = s.height * k
            c.translateBy(x: (s.width - w) / 2, y: s.height - h)
            var p = Path()
            p.move(to: CGPoint(x: w / 2, y: h * 0.02))
            p.addCurve(to: CGPoint(x: w * 0.97, y: h * 0.62), control1: CGPoint(x: w * 0.78, y: h * 0.02), control2: CGPoint(x: w * 0.97, y: h * 0.34))
            p.addCurve(to: CGPoint(x: w / 2, y: h * 0.98), control1: CGPoint(x: w * 0.97, y: h * 0.86), control2: CGPoint(x: w * 0.76, y: h * 0.98))
            p.addCurve(to: CGPoint(x: w * 0.03, y: h * 0.62), control1: CGPoint(x: w * 0.24, y: h * 0.98), control2: CGPoint(x: w * 0.03, y: h * 0.86))
            p.addCurve(to: CGPoint(x: w / 2, y: h * 0.02), control1: CGPoint(x: w * 0.03, y: h * 0.34), control2: CGPoint(x: w * 0.22, y: h * 0.02))
            let base = shell == .soft ? Color(red: 0.99, green: 0.90, blue: 0.80) : Color(red: 0.96, green: 0.92, blue: 0.82)
            c.fill(p, with: .linearGradient(Gradient(colors: [base, Color(red: 0.86, green: 0.79, blue: 0.66)]), startPoint: .zero, endPoint: CGPoint(x: w * 1.1, y: h * 1.2)))
            var i = c
            i.clip(to: p)
            let ink = Color(red: 0.30, green: 0.20, blue: 0.15).opacity(shell == .pale ? 0.18 : shell == .soft ? 0.12 : 0.85)
            for n in 0..<30 {
                let big = n < 8 ? 0.10 + roll() * 0.14 : 0.025 + roll() * 0.05, x = roll() * w, y = h * (0.08 + roll() * 0.9)
                i.fill(Path(ellipseIn: CGRect(x: x, y: y, width: w * big * (0.8 + roll()), height: w * big)), with: .color(ink))
            }
            i.fill(Path(ellipseIn: CGRect(x: w * 0.22, y: h * 0.16, width: w * 0.2, height: h * 0.22)), with: .color(.white.opacity(0.5)))
            if shell == .cracked {
                var z = Path(); z.move(to: CGPoint(x: 0, y: h * 0.5))
                for (j, x) in stride(from: 0.14, through: 1.0, by: 0.14).enumerated() { z.addLine(to: CGPoint(x: w * x, y: h * (j % 2 == 0 ? 0.42 : 0.57))) }
                i.stroke(z, with: .color(Straw.red), lineWidth: max(1.5, w * 0.05))
            }
            if shell == .soft { c.stroke(p, with: .color(Straw.red.opacity(0.8)), style: StrokeStyle(lineWidth: max(1, w * 0.035), dash: [w * 0.09])) }
        }
        .accessibilityLabel("たまご \(shell.label)")
    }
}

/// まんまる横向きのうずら。
struct QuailArt: View {
    var coat: Coat
    var body: some View {
        Canvas { c, s in
            let k = min(s.width, s.height) / 100
            c.translateBy(x: (s.width - 100 * k) / 2, y: s.height - 100 * k)
            c.scaleBy(x: k, y: k)
            let (body, belly, mark): (Color, Color, Color) = switch coat {
            case .wild: (Color(red: 0.62, green: 0.45, blue: 0.29), Color(red: 0.91, green: 0.78, blue: 0.58), Color(red: 0.28, green: 0.18, blue: 0.12))
            case .white: (Color(red: 0.98, green: 0.97, blue: 0.94), .white, Color(red: 0.82, green: 0.79, blue: 0.73))
            case .tuxedo: (Color(red: 0.36, green: 0.26, blue: 0.21), Color(red: 0.98, green: 0.96, blue: 0.92), Color(red: 0.20, green: 0.13, blue: 0.10))
            case .golden: (Color(red: 0.90, green: 0.70, blue: 0.36), Color(red: 0.98, green: 0.88, blue: 0.65), Color(red: 0.62, green: 0.41, blue: 0.16))
            case .silver: (Color(red: 0.68, green: 0.69, blue: 0.71), Color(red: 0.90, green: 0.90, blue: 0.91), Color(red: 0.42, green: 0.43, blue: 0.47))
            }
            let leg = Color(red: 0.93, green: 0.62, blue: 0.42)
            for x in [43.0, 57] {
                var l = Path(); l.move(to: CGPoint(x: x, y: 84)); l.addLine(to: CGPoint(x: x, y: 96)); l.move(to: CGPoint(x: x - 7, y: 97)); l.addLine(to: CGPoint(x: x + 5, y: 97))
                c.stroke(l, with: .color(leg), style: StrokeStyle(lineWidth: 3.4, lineCap: .round))
            }
            // 尾はほとんどない、たまご形の体
            var b = Path()
            b.move(to: CGPoint(x: 26, y: 22))
            b.addCurve(to: CGPoint(x: 97, y: 66), control1: CGPoint(x: 58, y: 8), control2: CGPoint(x: 84, y: 36))
            b.addCurve(to: CGPoint(x: 50, y: 90), control1: CGPoint(x: 90, y: 84), control2: CGPoint(x: 70, y: 90))
            b.addCurve(to: CGPoint(x: 26, y: 22), control1: CGPoint(x: 6, y: 90), control2: CGPoint(x: 4, y: 42))
            c.fill(b, with: .color(body))
            var i = c
            i.clip(to: b)
            i.fill(Path(ellipseIn: CGRect(x: 4, y: 44, width: 58, height: 56)), with: .color(belly))
            // 背中のすじ
            for (n, x) in stride(from: 50.0, through: 86, by: 9).enumerated() {
                var f = Path(); f.move(to: CGPoint(x: x, y: 30 + Double(n) * 5)); f.addQuadCurve(to: CGPoint(x: x + 9, y: 54 + Double(n) * 4), control: CGPoint(x: x + 9, y: 38 + Double(n) * 5))
                i.stroke(f, with: .color(mark), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                var g = Path(); g.move(to: CGPoint(x: x + 4, y: 33 + Double(n) * 5)); g.addQuadCurve(to: CGPoint(x: x + 12, y: 52 + Double(n) * 4), control: CGPoint(x: x + 12, y: 39 + Double(n) * 5))
                i.stroke(g, with: .color(belly), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
            }
            // つばさ
            var w = Path(); w.move(to: CGPoint(x: 46, y: 54)); w.addCurve(to: CGPoint(x: 90, y: 72), control1: CGPoint(x: 62, y: 48), control2: CGPoint(x: 82, y: 56)); w.addCurve(to: CGPoint(x: 46, y: 54), control1: CGPoint(x: 70, y: 84), control2: CGPoint(x: 46, y: 76))
            i.fill(w, with: .color(body)); i.stroke(w, with: .color(mark.opacity(0.6)), lineWidth: 1.6)
            if coat == .wild || coat == .golden || coat == .silver { for (x, y) in [(22.0, 52.0), (30, 56), (24, 60), (34, 64), (28, 68), (20, 66)] { i.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 3.4, height: 4.6)), with: .color(mark.opacity(0.7))) } }
            // 目の上の白いすじ
            if coat != .white {
                for (y, col, lw) in [(24.0, belly, 3.4), (18, mark, 3)] {
                    var e = Path(); e.move(to: CGPoint(x: 15, y: y + 8)); e.addQuadCurve(to: CGPoint(x: 48, y: y + 7), control: CGPoint(x: 30, y: y - 5))
                    i.stroke(e, with: .color(col), style: StrokeStyle(lineWidth: lw, lineCap: .round))
                }
            }
            c.fill(Path(ellipseIn: CGRect(x: 24, y: 30, width: 10, height: 11)), with: .color(Color(red: 0.12, green: 0.09, blue: 0.09)))
            c.fill(Path(ellipseIn: CGRect(x: 26, y: 32, width: 3.4, height: 3.4)), with: .color(.white))
            c.fill(Path(ellipseIn: CGRect(x: 27, y: 43, width: 11, height: 7)), with: .color(Color(red: 0.96, green: 0.60, blue: 0.50).opacity(0.55)))
            var beak = Path(); beak.move(to: CGPoint(x: 15, y: 34)); beak.addQuadCurve(to: CGPoint(x: 5, y: 42), control: CGPoint(x: 7, y: 35)); beak.addLine(to: CGPoint(x: 15, y: 43)); beak.closeSubpath()
            c.fill(beak, with: .color(Color(red: 0.45, green: 0.38, blue: 0.34)))
        }
        .accessibilityHidden(true)
    }
}

/// 紙のトレー。空いた穴を押すと1こ入る。
struct Tray: View {
    var eggs: [Egg]
    var add: () -> Void
    var tap: (Egg) -> Void
    var body: some View {
        let slots = max(10, (eggs.count / 5 + 1) * 5)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 10) {
            ForEach(0..<slots, id: \.self) { i in
                Button { i < eggs.count ? tap(eggs[i]) : add() } label: {
                    ZStack(alignment: .bottom) {
                        Ellipse().fill(Straw.hole).overlay { Ellipse().stroke(.white.opacity(0.35), lineWidth: 2) }.frame(height: 38)
                        if i < eggs.count { EggArt(eggs[i]).frame(width: 46, height: 60).padding(.bottom, 9).transition(.move(edge: .top).combined(with: .opacity)) } else if i == eggs.count { Image(systemName: "plus").font(.headline).foregroundStyle(.white).padding(.bottom, 11) }
                    }
                    .frame(maxWidth: .infinity).frame(height: 74, alignment: .bottom).contentShape(Rectangle())
                }
                .buttonStyle(.plain).accessibilityLabel(i < eggs.count ? "たまご \(eggs[i].shell.label)" : "空いた穴").accessibilityIdentifier(i < eggs.count ? "egg-\(i)" : "hole-\(i)")
            }
        }
        .padding(14).background(Straw.pulp, in: RoundedRectangle(cornerRadius: 24)).overlay { RoundedRectangle(cornerRadius: 24).stroke(Straw.hole.opacity(0.5), lineWidth: 2) }
    }
}
