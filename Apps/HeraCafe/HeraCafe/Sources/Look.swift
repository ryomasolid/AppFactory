import SwiftUI

enum Bean {
    static let mint = mix(0x2E8068, 0x7FD0B4)
    static let cream = mix(0xFBF5EA, 0x17120E)
    static let milk = mix(0xFFFFFF, 0x261E18)
    static let foam = mix(0xEEE3D0, 0x3A2F27)
    static let coffee = mix(0x6F4327, 0xC58B5F)
    static let berry = mix(0xC4453C, 0xFF8B7E)
    static let amber = mix(0xC97A12, 0xF0B04E)

    private static func mix(_ l: Int, _ d: Int) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? hex(d) : hex(l) })
    }

    private static func hex(_ v: Int) -> UIColor {
        UIColor(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255, alpha: 1)
    }
}

/// 飲んだぶんだけコーヒーが入るマグ。
struct Mug: View {
    /// 0〜1。1 をこえたらあふれる。
    var fill: Double

    var body: some View {
        Canvas { g, s in
            let k = s.width / 200
            func r(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGRect { CGRect(x: x * k, y: y * k, width: w * k, height: h * k) }
            let handle = Path(roundedRect: r(138, 62, 50, 74), cornerRadius: 26 * k)
            g.stroke(handle, with: .color(Bean.mint), lineWidth: 14 * k)
            let cup = Path(roundedRect: r(20, 34, 134, 142), cornerRadius: 26 * k)
            g.fill(cup, with: .color(Bean.foam))
            g.drawLayer { l in
                l.clip(to: cup)
                let h = 134 * min(1, max(0, fill))
                if h > 0 {
                    l.fill(Path(r(20, 176 - h, 134, h)), with: .color(Color(red: 0.44, green: 0.26, blue: 0.15)))
                    l.fill(Path(r(20, 176 - h, 134, min(9, h))), with: .color(Color(red: 0.72, green: 0.5, blue: 0.32)))
                }
            }
            g.stroke(cup, with: .color(fill > 1 ? Bean.berry : Bean.mint), lineWidth: 8 * k)
            for i in 0..<3 {
                let x = 58.0 + Double(i) * 30
                var p = Path()
                p.move(to: CGPoint(x: x * k, y: 24 * k))
                p.addCurve(to: CGPoint(x: x * k, y: 2 * k), control1: CGPoint(x: (x - 9) * k, y: 16 * k), control2: CGPoint(x: (x + 9) * k, y: 10 * k))
                g.stroke(p, with: .color(Bean.coffee.opacity(fill > 0 ? 0.45 : 0.12)), style: StrokeStyle(lineWidth: 4 * k, lineCap: .round))
            }
        }
        .aspectRatio(200 / 184, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

extension View {
    func tray() -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(Bean.milk, in: .rect(cornerRadius: 16))
    }
}

struct Heading: View {
    var text: String
    init(_ t: String) { text = t }
    var body: some View { Text(text).font(.headline).foregroundStyle(Bean.coffee).accessibilityAddTraits(.isHeader) }
}

/// 4つから1つ選ぶ。もう一度押すと取り消す。
struct FourWay: View {
    var title: String
    var words: [String]
    var value: Int?
    var id: String
    var set: (Int?) -> Void

    var body: some View {
        HStack(spacing: 6) {
            Text(title).font(.subheadline.weight(.medium)).frame(width: 72, alignment: .leading)
            ForEach(words.indices, id: \.self) { i in
                let on = value == i
                Button { set(on ? nil : i) } label: {
                    Text(words[i]).font(.caption.weight(on ? .bold : .regular)).lineLimit(1).minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .foregroundStyle(on ? .white : .primary)
                        .background(on ? [Color(red: 0.18, green: 0.5, blue: 0.41), Color(red: 0.6, green: 0.44, blue: 0.1), Color(red: 0.72, green: 0.36, blue: 0.1), Color(red: 0.72, green: 0.24, blue: 0.2)][i] : Bean.foam, in: .rect(cornerRadius: 9))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(title) \(words[i])")
                .accessibilityAddTraits(on ? .isSelected : [])
                .accessibilityIdentifier("\(id)-\(i)")
            }
        }
    }
}

enum TimeText {
    static func of(_ m: Int) -> String { String(format: "%d:%02d", m / 60, m % 60) }

    static func date(_ b: Binding<Int>) -> Binding<Date> {
        Binding(get: { Calendar.current.startOfDay(for: Date()).addingTimeInterval(Double(b.wrappedValue) * 60) },
                set: { b.wrappedValue = DayNo.minutes($0) })
    }
}
