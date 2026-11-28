import SwiftUI
import UIKit

/// 色：水の藍と、ベタの紅。地はうすい水色。
enum Pond {
    static let water = Color(hex: 0x2F6FA8, dark: 0x7FB3E3)
    static let fin = Color(hex: 0xC23B5A, dark: 0xF08AA0)
    static let bubble = Color(hex: 0x5DB7C9, dark: 0x8FD6E3)
    static let backdrop = Color(hex: 0xEEF4F8, dark: 0x0F1418)
    static let card = Color(hex: 0xFFFFFF, dark: 0x1D252C)
    static let text = Color(hex: 0x1F2A35, dark: 0xE4ECF2)
    static let gold = Color(hex: 0xC98A1A, dark: 0xF0BC55)
    static let warn = Color(hex: 0xCC3F36, dark: 0xF2867D)

    static func of(_ w: Notice.Weight) -> Color {
        switch w {
        case .tip: water
        case .caution: gold
        case .alert: warn
        }
    }

    static func of(_ f: Food) -> Color {
        switch f {
        case .pellet: water
        case .bloodworm: fin
        case .brine: gold
        case .flake: bubble
        case .fast: .secondary
        }
    }
}

extension Color {
    init(hex: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { t in
            let v = t.userInterfaceStyle == .dark ? dark : hex
            return UIColor(red: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: 1)
        })
    }
}

struct Card<Content: View>: View {
    var title: String?
    var icon: String?
    var accent: Color = Pond.water
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title {
                Label {
                    Text(title).font(.headline).foregroundStyle(Pond.text)
                } icon: {
                    if let icon { Image(systemName: icon).foregroundStyle(accent) }
                }
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Pond.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

struct NoticeRow: View {
    let notice: Notice

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: notice.weight == .alert ? "exclamationmark.octagon.fill" : notice.weight == .caution ? "exclamationmark.circle.fill" : "bubbles.and.sparkles.fill")
                .foregroundStyle(Pond.of(notice.weight))
                .padding(.top, 1)
            VStack(alignment: .leading, spacing: 3) {
                Text(notice.head).font(.subheadline.bold()).foregroundStyle(Pond.text)
                Text(notice.detail).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Pond.of(notice.weight).opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct Figure: View {
    let value: String
    let caption: String
    var tint: Color = Pond.text

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.title3.bold().monospacedDigit()).foregroundStyle(tint).lineLimit(1).minimumScaleFactor(0.7)
            Text(caption).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 2列〜3列で折り返すチップ。
struct Chips<T: Hashable>: View {
    let options: [T]
    let title: (T) -> String
    let current: T?
    let key: String
    var columns = 3
    let choose: (T) -> Void

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: columns), spacing: 6) {
            ForEach(options, id: \.self) { o in
                let on = o == current
                Button { choose(o) } label: {
                    Text(title(o)).font(.footnote.bold()).lineLimit(1).minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity).padding(.vertical, 9)
                        .background(on ? Pond.water : Pond.backdrop, in: Capsule())
                        .foregroundStyle(on ? .white : Pond.text)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("\(key)-\(o)")
            }
        }
    }
}

/// 写真がないときのベタの絵。品種でヒレの形と色を変える。
struct BettaArt: View {
    let strain: Strain
    var size: CGFloat = 44

    private var colors: (back: Color, body: Color, edge: Color) {
        switch strain {
        case .halfmoon: (Color(hex: 0xE3EEF7, dark: 0x1A2733), Color(red: 0.78, green: 0.2, blue: 0.3), Color(red: 0.95, green: 0.55, blue: 0.5))
        case .plakat: (Color(hex: 0xE6F0F2, dark: 0x1B2A2D), Color(red: 0.2, green: 0.42, blue: 0.78), Color(red: 0.45, green: 0.75, blue: 0.95))
        case .crowntail: (Color(hex: 0xEDE7F5, dark: 0x251E31), Color(red: 0.45, green: 0.25, blue: 0.7), Color(red: 0.8, green: 0.55, blue: 0.95))
        case .doubletail: (Color(hex: 0xF5EEE2, dark: 0x2E271B), Color(red: 0.88, green: 0.5, blue: 0.15), Color(red: 0.98, green: 0.8, blue: 0.4))
        case .veiltail: (Color(hex: 0xF3E6EA, dark: 0x2F1E23), Color(red: 0.7, green: 0.15, blue: 0.4), Color(red: 0.9, green: 0.45, blue: 0.65))
        case .other: (Color(hex: 0xE8EEF0, dark: 0x20282B), Color(red: 0.3, green: 0.55, blue: 0.55), Color(red: 0.6, green: 0.85, blue: 0.8))
        }
    }

    var body: some View {
        let c = colors
        Canvas { g, sz in
            let s = sz.width
            g.fill(Path(ellipseIn: CGRect(x: 0, y: 0, width: s, height: s)), with: .color(c.back))
            // あわ（泡巣）
            for (x, y, r) in [(0.14, 0.18, 0.05), (0.24, 0.13, 0.04), (0.2, 0.25, 0.035), (0.32, 0.2, 0.03)] {
                g.stroke(Path(ellipseIn: CGRect(x: s * (x - r), y: s * (y - r), width: s * r * 2, height: s * r * 2)), with: .color(Color.white.opacity(0.9)), lineWidth: s * 0.012)
            }
            // 尾びれ
            var tail = Path()
            let reach = strain == .plakat ? 0.2 : 0.34
            tail.move(to: CGPoint(x: s * 0.6, y: s * 0.52))
            if strain == .doubletail {
                tail.addQuadCurve(to: CGPoint(x: s * (0.6 + reach), y: s * 0.22), control: CGPoint(x: s * 0.82, y: s * 0.3))
                tail.addLine(to: CGPoint(x: s * 0.78, y: s * 0.52))
                tail.addLine(to: CGPoint(x: s * (0.6 + reach), y: s * 0.82))
                tail.addQuadCurve(to: CGPoint(x: s * 0.6, y: s * 0.52), control: CGPoint(x: s * 0.82, y: s * 0.74))
            } else {
                tail.addQuadCurve(to: CGPoint(x: s * (0.6 + reach), y: s * 0.2), control: CGPoint(x: s * 0.78, y: s * 0.22))
                if strain == .crowntail {
                    for i in 0..<5 {
                        let y = 0.28 + Double(i) * 0.12
                        tail.addLine(to: CGPoint(x: s * (0.6 + reach - 0.06), y: s * (y - 0.02)))
                        tail.addLine(to: CGPoint(x: s * (0.6 + reach), y: s * (y + 0.04)))
                    }
                } else {
                    tail.addQuadCurve(to: CGPoint(x: s * (0.6 + reach), y: s * 0.84), control: CGPoint(x: s * (0.66 + reach), y: s * 0.52))
                }
                tail.addQuadCurve(to: CGPoint(x: s * 0.6, y: s * 0.52), control: CGPoint(x: s * 0.78, y: s * 0.8))
            }
            g.fill(tail, with: .linearGradient(Gradient(colors: [c.body, c.edge]), startPoint: CGPoint(x: s * 0.6, y: s * 0.5), endPoint: CGPoint(x: s * 0.98, y: s * 0.5)))
            // 背びれ・しりびれ
            var top = Path()
            top.move(to: CGPoint(x: s * 0.42, y: s * 0.44))
            top.addQuadCurve(to: CGPoint(x: s * 0.66, y: s * 0.46), control: CGPoint(x: s * 0.6, y: s * (strain == .plakat ? 0.32 : 0.24)))
            top.closeSubpath()
            g.fill(top, with: .color(c.edge))
            var under = Path()
            under.move(to: CGPoint(x: s * 0.36, y: s * 0.58))
            under.addQuadCurve(to: CGPoint(x: s * 0.66, y: s * 0.58), control: CGPoint(x: s * 0.52, y: s * (strain == .plakat ? 0.72 : 0.84)))
            under.closeSubpath()
            g.fill(under, with: .color(c.body.opacity(0.85)))
            // からだ
            g.fill(Path(ellipseIn: CGRect(x: s * 0.16, y: s * 0.4, width: s * 0.52, height: s * 0.22)), with: .color(c.body))
            // 目
            g.fill(Path(ellipseIn: CGRect(x: s * 0.23, y: s * 0.45, width: s * 0.08, height: s * 0.08)), with: .color(.white))
            g.fill(Path(ellipseIn: CGRect(x: s * 0.25, y: s * 0.47, width: s * 0.04, height: s * 0.04)), with: .color(.black))
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}

struct BettaFace: View {
    let betta: Betta
    var size: CGFloat = 44

    var body: some View {
        if let d = betta.photo, let ui = UIImage(data: d) {
            Image(uiImage: ui).resizable().scaledToFill().frame(width: size, height: size).clipShape(Circle())
        } else {
            BettaArt(strain: betta.strain, size: size)
        }
    }
}

/// 2匹以上のときの切り替え。
struct BettaPicker: View {
    let all: [Betta]
    @Binding var current: String

    var body: some View {
        if all.count > 1 {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(all) { b in
                        let on = Focus.pick(all, current)?.uid == b.uid
                        Button { current = b.uid.uuidString } label: {
                            HStack(spacing: 6) {
                                BettaFace(betta: b, size: 26)
                                Text(b.name).font(.subheadline.weight(on ? .bold : .regular))
                            }
                            .padding(.leading, 4).padding(.trailing, 12).padding(.vertical, 4)
                            .background(on ? Pond.water.opacity(0.16) : Pond.card, in: Capsule())
                            .foregroundStyle(Pond.text)
                        }
                        .accessibilityIdentifier("betta-\(b.name)")
                    }
                }
            }
        }
    }
}
