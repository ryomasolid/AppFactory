import SwiftUI

/// ケージの中。ライトの強さは温度、ひげの色は気分でかわる。
struct Terrarium: View {
    var morph: Morph
    var mood: Mood
    var hot: Double?

    private var glow: Double { hot.map { min(1, max(0.15, ($0 - 28) / 16)) } ?? 0.45 }

    var body: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(colors: [Color(hex: 0xF7A65A), Color(hex: 0xFFD58E), Color(hex: 0xFFEBC4)], startPoint: .top, endPoint: .bottom)
            Canvas { c, s in
                let w = s.width, h = s.height
                // ライトの光
                var beam = Path()
                beam.move(to: CGPoint(x: w * 0.72, y: 0)); beam.addLine(to: CGPoint(x: w * 0.88, y: 0))
                beam.addLine(to: CGPoint(x: w * 0.98, y: h)); beam.addLine(to: CGPoint(x: w * 0.12, y: h)); beam.closeSubpath()
                c.fill(beam, with: .linearGradient(Gradient(colors: [Color.white.opacity(0.75 * glow), Color(hex: 0xFFE27A).opacity(0.1)]), startPoint: CGPoint(x: w * 0.8, y: 0), endPoint: CGPoint(x: w * 0.5, y: h)))
                // 砂丘
                for (y, a, col) in [(0.62, 0.10, 0xEBB56F), (0.74, -0.07, 0xDE9A55)] as [(Double, Double, UInt)] {
                    var p = Path()
                    p.move(to: CGPoint(x: 0, y: h * (y + a)))
                    p.addCurve(to: CGPoint(x: w, y: h * (y - a * 0.4)), control1: CGPoint(x: w * 0.3, y: h * (y - a)), control2: CGPoint(x: w * 0.7, y: h * (y + a)))
                    p.addLine(to: CGPoint(x: w, y: h)); p.addLine(to: CGPoint(x: 0, y: h)); p.closeSubpath()
                    c.fill(p, with: .color(Color(hex: col)))
                }
                // サボテン
                let cactus = Color(hex: 0x5C8A4A), x = w * 0.13, base = h * 0.72
                for r in [CGRect(x: x - 13, y: base - 92, width: 26, height: 100), CGRect(x: x - 38, y: base - 62, width: 17, height: 34), CGRect(x: x - 38, y: base - 40, width: 40, height: 15), CGRect(x: x + 20, y: base - 76, width: 17, height: 36), CGRect(x: x, y: base - 52, width: 37, height: 15)] {
                    c.fill(Path(roundedRect: r, cornerRadius: 13), with: .color(cactus))
                }
                // 岩：あたたまるほど赤い
                c.fill(Path(ellipseIn: CGRect(x: w * 0.13, y: h * 0.80, width: w * 0.80, height: h * 0.42)), with: .color(Color(hex: 0xA9694B)))
                c.fill(Path(ellipseIn: CGRect(x: w * 0.17, y: h * 0.80, width: w * 0.72, height: h * 0.26)), with: .color(Color(red: 0.72 + 0.16 * glow, green: 0.50 - 0.04 * glow, blue: 0.38 - 0.08 * glow)))
            }
            GeometryReader { g in
                DragonArt(morph: morph, mood: mood).frame(width: g.size.width * 0.66, height: g.size.height * 0.70).position(x: g.size.width * 0.53, y: g.size.height * 0.58)
            }
        }
        .accessibilityElement(children: .ignore).accessibilityLabel("ひなたぼっこ中のフトアゴ")
    }
}

/// 正面を向いて岩にのるフトアゴ。
struct DragonArt: View {
    var morph: Morph
    var mood: Mood

    private var skin: (Color, Color, Color) {
        switch morph {
        case .normal: (Color(hex: 0xC79A62), Color(hex: 0xF0D8AC), Color(hex: 0x9A6E40))
        case .red: (Color(hex: 0xD36B42), Color(hex: 0xF6BD94), Color(hex: 0xA3421F))
        case .citrus: (Color(hex: 0xEDB53C), Color(hex: 0xFFE8A6), Color(hex: 0xC98619))
        case .white: (Color(hex: 0xDAD6D2), Color(hex: 0xF7F4F0), Color(hex: 0xAFA8A4))
        }
    }

    var body: some View {
        Canvas { c, s in
            let k = min(s.width / 240, s.height / 200)
            c.translateBy(x: (s.width - 240 * k) / 2, y: s.height - 200 * k)
            c.scaleBy(x: k, y: k)
            let (main, light, dark) = skin
            let eye = Color(hex: 0x2B1A14)
            func oval(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ col: Color) { c.fill(Path(ellipseIn: CGRect(x: x, y: y, width: w, height: h)), with: .color(col)) }
            func spike(_ x: Double, _ y: Double, _ angle: Double, _ len: Double, _ wide: Double, _ col: Color) {
                let a = angle * .pi / 180
                var p = Path()
                p.move(to: CGPoint(x: x + cos(a) * len, y: y + sin(a) * len))
                p.addLine(to: CGPoint(x: x - sin(a) * wide, y: y + cos(a) * wide))
                p.addLine(to: CGPoint(x: x + sin(a) * wide, y: y - cos(a) * wide))
                p.closeSubpath()
                c.fill(p, with: .color(col))
            }
            // しっぽ
            var tail = Path()
            tail.move(to: CGPoint(x: 176, y: 160)); tail.addCurve(to: CGPoint(x: 236, y: 112), control1: CGPoint(x: 214, y: 176), control2: CGPoint(x: 236, y: 146))
            tail.addCurve(to: CGPoint(x: 170, y: 186), control1: CGPoint(x: 240, y: 172), control2: CGPoint(x: 206, y: 196)); tail.closeSubpath()
            c.fill(tail, with: .color(main))
            // 体と、わきのとげ
            for (i, y) in stride(from: 126.0, through: 176, by: 12).enumerated() {
                spike(46 - Double(i) * 3, y, 172, 17, 6, dark); spike(194 + Double(i) * 3, y, 8, 17, 6, dark)
            }
            oval(30, 96, 180, 102, main)
            oval(72, 128, 96, 70, light)
            // 前足
            for (x, flip) in [(38.0, -1.0), (164, 1)] {
                let lift = mood == .wave && flip > 0 ? -58.0 : 0
                if lift < 0 {
                    var arm = Path(); arm.move(to: CGPoint(x: 182, y: 158)); arm.addQuadCurve(to: CGPoint(x: 222, y: 104), control: CGPoint(x: 220, y: 144))
                    c.stroke(arm, with: .color(main), style: StrokeStyle(lineWidth: 18, lineCap: .round))
                }
                let ox = lift < 0 ? 202.0 : x, oy = lift < 0 ? 84.0 : 172.0
                for f in 0..<4 { oval(ox - 2 + Double(f) * 10, oy + (lift < 0 ? -8 : 14), 9, 13, dark) }
                oval(ox, oy, 38, 24, main)
            }
            // ひげ：黒ひげのときだけ黒く広がる
            let beard = mood == .black ? Color(hex: 0x2A2323) : light
            let big = mood == .black ? 8.0 : 0
            for a in stride(from: 12.0, through: 168, by: 13) {
                let r = a * .pi / 180
                spike(120 + cos(r) * (70 + big), 84 + sin(r) * (44 + big), a, 20, 7, mood == .black ? Color(hex: 0x1C1717) : dark)
            }
            oval(50 - big, 46, 140 + big * 2, 86 + big, beard)
            // 頭：三角に近い丸
            var head = Path()
            head.move(to: CGPoint(x: 120, y: 12))
            head.addCurve(to: CGPoint(x: 198, y: 74), control1: CGPoint(x: 160, y: 12), control2: CGPoint(x: 194, y: 42))
            head.addCurve(to: CGPoint(x: 120, y: 110), control1: CGPoint(x: 200, y: 100), control2: CGPoint(x: 160, y: 110))
            head.addCurve(to: CGPoint(x: 42, y: 74), control1: CGPoint(x: 80, y: 110), control2: CGPoint(x: 40, y: 100))
            head.addCurve(to: CGPoint(x: 120, y: 12), control1: CGPoint(x: 46, y: 42), control2: CGPoint(x: 80, y: 12))
            c.fill(head, with: .color(main))
            for (x, a) in [(56.0, 205.0), (46, 190), (184, -25), (194, -10)] { spike(x, x < 120 ? (a > 200 ? 44 : 58) : (a < -20 ? 44 : 58), a, 18, 7, dark) }
            for (x, y) in [(120.0, 22.0), (104, 30), (136, 30), (120, 38), (90, 40), (150, 40)] { oval(x - 4, y - 3, 8, 6, dark.opacity(0.55)) }
            // 目
            for x in [66.0, 148] {
                if mood == .sleepy {
                    var lid = Path(); lid.move(to: CGPoint(x: x, y: 64)); lid.addQuadCurve(to: CGPoint(x: x + 26, y: 64), control: CGPoint(x: x + 13, y: 76))
                    c.stroke(lid, with: .color(eye), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                } else {
                    oval(x - 3, 47, 32, 31, light); oval(x + 1, 50, 24, 25, Color(hex: 0xD98A2B)); oval(x + 5, 53, 16, 19, eye); oval(x + 14, 55, 6, 6, .white)
                }
            }
            for x in [109.0, 126] { oval(x, 78, 5, 4, dark) }
            // 口：大きくにっこり
            var smile = Path()
            smile.move(to: CGPoint(x: 58, y: 82))
            if mood == .black { smile.addQuadCurve(to: CGPoint(x: 182, y: 82), control: CGPoint(x: 120, y: 96)) } else { smile.addQuadCurve(to: CGPoint(x: 182, y: 82), control: CGPoint(x: 120, y: 118)) }
            c.stroke(smile, with: .color(eye.opacity(0.75)), style: StrokeStyle(lineWidth: 4, lineCap: .round))
        }
        .accessibilityHidden(true)
    }
}
