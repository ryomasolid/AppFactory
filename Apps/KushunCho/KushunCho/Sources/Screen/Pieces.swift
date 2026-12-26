import SwiftUI

enum Hue {
    static let sea = dyn(0x1F7A8C, 0x6CC5D6)
    static let paper = dyn(0xF1F6F5, 0x101617)
    static let card = dyn(0xFFFFFF, 0x1C2526)
    static let pollen = dyn(0xE0A100, 0xF2C230)
    static let blush = dyn(0xD9534A, 0xFF8579)
    static let faint = dyn(0xE1EAE9, 0x2C3839)

    /// 段階の色（0〜4）。-1 は記録なし。
    static func step(_ b: Int) -> Color {
        switch b {
        case 0: dyn(0xBFE3D8, 0x2F5B50)
        case 1: dyn(0xF7E3A1, 0x7A6A2A)
        case 2: dyn(0xF4BE5A, 0xB07F1F)
        case 3: dyn(0xEC8A52, 0xC9652F)
        case 4: dyn(0xD9534A, 0xE05A50)
        default: faint
        }
    }

    private static func dyn(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(UIColor { t in
            let v = t.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat(v >> 16 & 255) / 255, green: CGFloat(v >> 8 & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1)
        })
    }
}

/// 鼻が赤くなっていく顔。
struct Sneezer: View {
    var level: Int

    var body: some View {
        Canvas { g, size in
            let u = size.width / 100
            func oval(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> Path {
                Path(ellipseIn: CGRect(x: (x - w / 2) * u, y: (y - h / 2) * u, width: w * u, height: h * u))
            }
            func line(_ pts: [(Double, Double)]) -> Path {
                Path { p in
                    p.move(to: CGPoint(x: pts[0].0 * u, y: pts[0].1 * u))
                    p.addQuadCurve(to: CGPoint(x: pts[2].0 * u, y: pts[2].1 * u), control: CGPoint(x: pts[1].0 * u, y: pts[1].1 * u))
                }
            }
            let ink = Color(red: 0.2, green: 0.22, blue: 0.24)
            let pen = StrokeStyle(lineWidth: 3.4 * u, lineCap: .round)
            g.fill(oval(50, 52, 88, 84), with: .color(Color(red: 1, green: 0.89, blue: 0.78)))
            if level >= 3 {
                g.stroke(line([(24, 44), (31, 50), (38, 44)]), with: .color(ink), style: pen)
                g.stroke(line([(62, 44), (69, 50), (76, 44)]), with: .color(ink), style: pen)
                g.fill(oval(24, 55, 5, 8), with: .color(.cyan.opacity(0.7)))
            } else {
                g.fill(oval(32, 44, 7, 9), with: .color(ink))
                g.fill(oval(68, 44, 7, 9), with: .color(ink))
            }
            let red = [0.0, 0.25, 0.5, 0.8, 1.0][max(0, min(4, level))]
            g.fill(oval(50, 58, 20, 16), with: .color(Color(red: 0.97, green: 0.72 - 0.38 * red, blue: 0.6 - 0.3 * red)))
            if level >= 2 { g.fill(oval(44, 69, 5, 8), with: .color(.cyan.opacity(0.6))) }
            switch level {
            case ..<2: g.stroke(line([(42, 76), (50, 83), (58, 76)]), with: .color(ink), style: pen)
            case 2: g.stroke(line([(44, 79), (50, 79), (56, 79)]), with: .color(ink), style: pen)
            default: g.fill(oval(50, 81, 13, 11), with: .color(ink))
            }
        }
        .accessibilityHidden(true)
    }
}

struct Sheetlet<Content: View>: View {
    var title: String?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title { Text(title).font(.system(.headline, design: .rounded)) }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Hue.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

/// 0〜4 の5段階を選ぶ帯。もう一度押すと消える。
struct StepBar: View {
    var title: String
    var labels: [String]
    var value: Int
    var tag: String
    var pick: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.subheadline.weight(.semibold))
                Spacer()
                Text(value >= 0 ? labels[value] : "未記録").font(.subheadline).foregroundStyle(value >= 0 ? .primary : .secondary)
            }
            HStack(spacing: 5) {
                ForEach(0..<5) { i in
                    Button { pick(value == i ? -1 : i) } label: {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(value >= i ? Hue.step(value) : Hue.faint)
                            .overlay { Text("\(i)").font(.footnote.bold()).foregroundStyle(value == i ? Color.primary : .secondary) }
                            .frame(height: 38)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(title) \(labels[i])")
                    .accessibilityAddTraits(value == i ? .isSelected : [])
                    .accessibilityIdentifier("\(tag)-\(i)")
                }
            }
        }
    }
}

struct HintCard: View {
    var hint: Hint

    var body: some View {
        let c: Color = switch hint.weight { case .strong: Hue.blush; case .soft: Hue.pollen; case .info: Hue.sea }
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: hint.weight == .info ? "calendar.badge.clock" : "exclamationmark.circle.fill").foregroundStyle(c).font(.title3)
            VStack(alignment: .leading, spacing: 4) {
                Text(hint.title).font(.subheadline.bold())
                Text(hint.body).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(c.opacity(0.12), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

extension Remedy {
    var fact: RemedyFact {
        RemedyFact(id: ident.uuidString, name: name, daysLeft: daysLeft, constrictor: constrictor, usedKeys: Set(doses.map(\.key)))
    }
}

enum Clock {
    static func binding(_ minutes: Binding<Int>) -> Binding<Date> {
        Binding {
            Ymd.cal.date(bySettingHour: minutes.wrappedValue / 60, minute: minutes.wrappedValue % 60, second: 0, of: Date()) ?? Date()
        } set: {
            let c = Ymd.cal.dateComponents([.hour, .minute], from: $0)
            minutes.wrappedValue = c.hour! * 60 + c.minute!
        }
    }
}
