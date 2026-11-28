import SwiftUI
import UIKit

/// 色：葉の緑と、しずくの青。地はうすい若葉色。
enum Leaf {
    static let green = Color(lightHex: 0x3E8E4E, darkHex: 0x7FCB8D)
    static let drop = Color(lightHex: 0x3A86C8, darkHex: 0x82BCEB)
    static let ground = Color(lightHex: 0xF1F6EC, darkHex: 0x121612)
    static let panel = Color(lightHex: 0xFFFFFF, darkHex: 0x222822)
    static let ink = Color(lightHex: 0x24302A, darkHex: 0xE6EDE7)
    static let amber = Color(lightHex: 0xCE8A1B, darkHex: 0xF2B84D)
    static let red = Color(lightHex: 0xC8443A, darkHex: 0xF0857B)
    static let violet = Color(lightHex: 0x7A5BB5, darkHex: 0xB79CEB)

    static func tint(_ l: Hint.Level) -> Color {
        switch l {
        case .info: drop
        case .watch: amber
        case .urgent: red
        }
    }

    static func tint(_ d: Dust) -> Color {
        switch d {
        case .calcium: green
        case .calciumD3: amber
        case .vitamin: violet
        case .none: .secondary
        }
    }
}

extension Color {
    init(lightHex: UInt32, darkHex: UInt32) {
        self.init(uiColor: UIColor { tr in
            let h = tr.userInterfaceStyle == .dark ? darkHex : lightHex
            return UIColor(red: CGFloat(h >> 16 & 0xFF) / 255.0, green: CGFloat(h >> 8 & 0xFF) / 255.0, blue: CGFloat(h & 0xFF) / 255.0, alpha: 1)
        })
    }
}

struct Tile<Inner: View>: View {
    var title: String?
    var symbol: String?
    var color: Color = Leaf.green
    @ViewBuilder var inner: () -> Inner

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title {
                HStack(spacing: 8) {
                    if let symbol { Image(systemName: symbol).foregroundStyle(color) }
                    Text(title).font(.headline).foregroundStyle(Leaf.ink)
                }
            }
            inner()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Leaf.panel, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct HintRow: View {
    let hint: Hint

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: hint.level == .urgent ? "exclamationmark.triangle.fill" : hint.level == .watch ? "eye.fill" : "leaf.fill")
                .foregroundStyle(Leaf.tint(hint.level))
                .padding(.top, 1)
            VStack(alignment: .leading, spacing: 3) {
                Text(hint.title).font(.subheadline.bold()).foregroundStyle(Leaf.ink)
                Text(hint.text).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Leaf.tint(hint.level).opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct Num: View {
    let value: String
    let label: String
    var color: Color = Leaf.ink

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.title3.bold().monospacedDigit()).foregroundStyle(color)
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 選べるチップを横に並べる。
struct ChipRow<T: Hashable>: View {
    let items: [T]
    let label: (T) -> String
    let selected: T?
    let tag: String
    let pick: (T) -> Void

    var body: some View {
        HStack(spacing: 6) {
            ForEach(items, id: \.self) { it in
                let on = it == selected
                Button { pick(it) } label: {
                    Text(label(it)).font(.footnote.bold()).lineLimit(1).minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                        .background(on ? Leaf.green : Leaf.ground, in: RoundedRectangle(cornerRadius: 10))
                        .foregroundStyle(on ? .white : Leaf.ink)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("\(tag)-\(it)")
            }
        }
    }
}

/// 写真がないときのカメレオンの絵。種類で色を変える。
struct ChamArt: View {
    let species: Species
    var size: CGFloat = 44

    private var palette: (bg: Color, body: Color, stripe: Color) {
        switch species {
        case .veiled: (Color(lightHex: 0xE6F2DF, darkHex: 0x24331F), Color(red: 0.33, green: 0.68, blue: 0.32), Color(red: 0.95, green: 0.8, blue: 0.3))
        case .panther: (Color(lightHex: 0xE2ECF6, darkHex: 0x1F2A36), Color(red: 0.2, green: 0.55, blue: 0.75), Color(red: 0.92, green: 0.35, blue: 0.3))
        case .jackson: (Color(lightHex: 0xE9F1E2, darkHex: 0x28301F), Color(red: 0.45, green: 0.7, blue: 0.25), Color(red: 0.3, green: 0.5, blue: 0.2))
        case .other: (Color(lightHex: 0xEEF0E6, darkHex: 0x2C2E24), Color(red: 0.5, green: 0.62, blue: 0.35), Color(red: 0.8, green: 0.7, blue: 0.4))
        }
    }

    var body: some View {
        let p = palette
        Canvas { g, sz in
            let s = sz.width
            g.fill(Path(ellipseIn: CGRect(x: 0, y: 0, width: s, height: s)), with: .color(p.bg))
            // 枝
            g.fill(Path(roundedRect: CGRect(x: 0, y: s * 0.74, width: s, height: s * 0.07), cornerRadius: s * 0.03), with: .color(Color(red: 0.55, green: 0.4, blue: 0.25)))
            // しっぽ（くるん）
            var tail = Path()
            tail.addArc(center: CGPoint(x: s * 0.78, y: s * 0.58), radius: s * 0.1, startAngle: .degrees(180), endAngle: .degrees(520), clockwise: false)
            g.stroke(tail, with: .color(p.body), lineWidth: s * 0.07)
            // からだ
            g.fill(Path(ellipseIn: CGRect(x: s * 0.22, y: s * 0.4, width: s * 0.52, height: s * 0.34)), with: .color(p.body))
            g.fill(Path(ellipseIn: CGRect(x: s * 0.36, y: s * 0.48, width: s * 0.26, height: s * 0.07)), with: .color(p.stripe.opacity(0.8)))
            // あたま（エボシは高いかぶと）
            var head = Path()
            let crest = species == .veiled ? 0.16 : 0.3
            head.move(to: CGPoint(x: s * 0.1, y: s * 0.56))
            head.addLine(to: CGPoint(x: s * 0.28, y: s * crest))
            head.addLine(to: CGPoint(x: s * 0.4, y: s * 0.5))
            head.closeSubpath()
            g.fill(head, with: .color(p.body))
            g.fill(Path(ellipseIn: CGRect(x: s * 0.1, y: s * 0.42, width: s * 0.26, height: s * 0.2)), with: .color(p.body))
            // 目（くるっと）
            g.fill(Path(ellipseIn: CGRect(x: s * 0.19, y: s * 0.43, width: s * 0.11, height: s * 0.11)), with: .color(p.stripe))
            g.fill(Path(ellipseIn: CGRect(x: s * 0.225, y: s * 0.465, width: s * 0.04, height: s * 0.04)), with: .color(.black))
            // 足
            for x in [0.32, 0.56] {
                g.fill(Path(roundedRect: CGRect(x: s * x, y: s * 0.66, width: s * 0.06, height: s * 0.12), cornerRadius: s * 0.02), with: .color(p.body))
            }
            // しずく
            var drop = Path()
            drop.move(to: CGPoint(x: s * 0.62, y: s * 0.12))
            drop.addQuadCurve(to: CGPoint(x: s * 0.62, y: s * 0.32), control: CGPoint(x: s * 0.52, y: s * 0.28))
            drop.addQuadCurve(to: CGPoint(x: s * 0.62, y: s * 0.12), control: CGPoint(x: s * 0.72, y: s * 0.28))
            g.fill(drop, with: .color(Color(red: 0.3, green: 0.6, blue: 0.9)))
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}

struct ChamAvatar: View {
    let cham: Chameleon
    var size: CGFloat = 44

    var body: some View {
        if let d = cham.image, let ui = UIImage(data: d) {
            Image(uiImage: ui).resizable().scaledToFill().frame(width: size, height: size).clipShape(Circle())
        } else {
            ChamArt(species: cham.species, size: size)
        }
    }
}

struct ChamSwitch: View {
    let all: [Chameleon]
    @Binding var selected: String

    var body: some View {
        if all.count > 1 {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(all) { c in
                        let on = Selected.find(all, selected)?.uid == c.uid
                        Button { selected = c.uid.uuidString } label: {
                            HStack(spacing: 6) {
                                ChamAvatar(cham: c, size: 26)
                                Text(c.name).font(.subheadline.weight(on ? .bold : .regular))
                            }
                            .padding(.leading, 4).padding(.trailing, 12).padding(.vertical, 4)
                            .background(on ? Leaf.green.opacity(0.18) : Leaf.panel, in: Capsule())
                            .foregroundStyle(Leaf.ink)
                        }
                        .accessibilityIdentifier("cham-\(c.name)")
                    }
                }
            }
        }
    }
}
