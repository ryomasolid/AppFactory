import SwiftUI
import UIKit

/// 色：南の海の青と、貝殻の砂色。地は白い砂浜。
enum Palette {
    static let sea = Color(hex: 0x1F7FA6, dark: 0x6EC1E2)
    static let coral = Color(hex: 0xE0704F, dark: 0xF4A184)
    static let sand = Color(hex: 0xF6F1E7, dark: 0x16140F)
    static let card = Color(hex: 0xFFFDF8, dark: 0x22201B)
    static let ink = Color(hex: 0x2B2A26, dark: 0xEDEAE2)
    static let mist = Color(hex: 0x4DA7A0, dark: 0x86D3CB)
    static let ochre = Color(hex: 0xC0861E, dark: 0xEFBD61)
    static let danger = Color(hex: 0xC8402F, dark: 0xF28C7C)

    static func of(_ t: Sign.Tone) -> Color {
        switch t {
        case .info: sea
        case .care: ochre
        case .danger: danger
        }
    }

    static func weight(_ w: Int?) -> Color {
        switch w {
        case 0: mist.opacity(0.8)
        case 1: ochre
        case 2: danger
        default: Color.secondary.opacity(0.12)
        }
    }

    static func of(_ b: Bite) -> Color {
        switch b {
        case .pellet: sea
        case .fruit: coral
        case .veggie: Color(hex: 0x5B9A3C, dark: 0x9BD27A)
        case .fish: ochre
        case .nuts: Color(hex: 0x8A6A4A, dark: 0xC9A684)
        case .leaf: Color(hex: 0x7A8F3A, dark: 0xB9CC78)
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

/// 見出しつきの箱。
struct Box<Content: View>: View {
    var head: String
    var icon: String
    var color: Color = Palette.sea
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label {
                Text(head).font(.headline).foregroundStyle(Palette.ink)
            } icon: {
                Image(systemName: icon).foregroundStyle(color)
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Palette.ink.opacity(0.06)))
    }
}

struct SignRow: View {
    let sign: Sign

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: sign.tone == .danger ? "exclamationmark.triangle.fill" : sign.tone == .care ? "exclamationmark.circle.fill" : "info.circle.fill")
                .foregroundStyle(Palette.of(sign.tone))
                .padding(.top, 1)
            VStack(alignment: .leading, spacing: 3) {
                Text(sign.head).font(.subheadline.bold()).foregroundStyle(Palette.ink)
                Text(sign.text).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Palette.of(sign.tone).opacity(0.11), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct Num: View {
    let value: String
    let note: String
    var color: Color = Palette.ink

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.title3.bold().monospacedDigit()).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.7)
            Text(note).font(.caption).foregroundStyle(.secondary).lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 選ぶボタンの並び。
struct Tiles<T: Hashable>: View {
    let values: [T]
    let text: (T) -> String
    let picked: T?
    let tag: String
    var columns = 3
    var color: Color = Palette.sea
    let pick: (T) -> Void

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: columns), spacing: 6) {
            ForEach(values, id: \.self) { v in
                let on = v == picked
                Button { pick(v) } label: {
                    Text(text(v)).font(.footnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                        .background(on ? color : Palette.sand, in: Capsule())
                        .foregroundStyle(on ? .white : Palette.ink)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("\(tag)-\(v)")
            }
        }
    }
}

/// 写真がないときの絵：巻き貝から顔を出すヤドカリ。種類で色を変える。
struct YadoArt: View {
    let kind: Kind
    var size: CGFloat = 44

    private var colors: (bg: Color, shell: Color, line: Color, body: Color) {
        switch kind {
        case .purple: (Color(hex: 0xE4EEF3, dark: 0x1B262B), Color(red: 0.93, green: 0.82, blue: 0.66), Color(red: 0.72, green: 0.55, blue: 0.38), Color(red: 0.55, green: 0.35, blue: 0.62))
        case .crying: (Color(hex: 0xF3ECE2, dark: 0x2A251E), Color(red: 0.96, green: 0.9, blue: 0.82), Color(red: 0.75, green: 0.62, blue: 0.5), Color(red: 0.82, green: 0.45, blue: 0.3))
        case .bigCrying: (Color(hex: 0xE8EFE6, dark: 0x1F271D), Color(red: 0.88, green: 0.78, blue: 0.62), Color(red: 0.62, green: 0.5, blue: 0.35), Color(red: 0.86, green: 0.6, blue: 0.4))
        case .small: (Color(hex: 0xEEE8F2, dark: 0x251F2A), Color(red: 0.98, green: 0.88, blue: 0.86), Color(red: 0.8, green: 0.6, blue: 0.6), Color(red: 0.42, green: 0.32, blue: 0.55))
        case .sakishima: (Color(hex: 0xF5E9E4, dark: 0x2C211D), Color(red: 0.9, green: 0.86, blue: 0.76), Color(red: 0.66, green: 0.6, blue: 0.48), Color(red: 0.88, green: 0.32, blue: 0.28))
        case .other: (Color(hex: 0xECEEEA, dark: 0x22241F), Color(red: 0.92, green: 0.85, blue: 0.72), Color(red: 0.7, green: 0.6, blue: 0.45), Color(red: 0.7, green: 0.45, blue: 0.35))
        }
    }

    var body: some View {
        let c = colors
        Canvas { g, sz in
            let s = sz.width
            g.fill(Path(ellipseIn: CGRect(x: 0, y: 0, width: s, height: s)), with: .color(c.bg))
            // 砂
            g.fill(Path(CGRect(x: 0, y: s * 0.78, width: s, height: s * 0.22)), with: .color(Color(red: 0.93, green: 0.86, blue: 0.7)))
            // 巻き貝
            let shell = CGRect(x: s * 0.36, y: s * 0.2, width: s * 0.5, height: s * 0.52)
            g.fill(Path(ellipseIn: shell), with: .color(c.shell))
            var swirl = Path()
            let cx = shell.midX, cy = shell.midY
            for i in 0..<60 {
                let t = Double(i) / 60 * 2.6 * .pi
                let r = s * 0.2 * (1 - Double(i) / 70)
                let p = CGPoint(x: cx + cos(t) * r, y: cy + sin(t) * r * 0.95)
                if i == 0 { swirl.move(to: p) } else { swirl.addLine(to: p) }
            }
            g.stroke(swirl, with: .color(c.line), style: StrokeStyle(lineWidth: s * 0.03, lineCap: .round))
            // からだ・はさみ・脚
            g.fill(Path(ellipseIn: CGRect(x: s * 0.16, y: s * 0.5, width: s * 0.3, height: s * 0.22)), with: .color(c.body))
            g.fill(Path(ellipseIn: CGRect(x: s * 0.1, y: s * 0.6, width: s * 0.17, height: s * 0.12)), with: .color(c.body.opacity(0.9)))
            for x in [0.2, 0.3, 0.4] {
                var leg = Path()
                leg.move(to: CGPoint(x: s * x, y: s * 0.68))
                leg.addLine(to: CGPoint(x: s * (x - 0.05), y: s * 0.8))
                g.stroke(leg, with: .color(c.body), style: StrokeStyle(lineWidth: s * 0.035, lineCap: .round))
            }
            // 目（柄の先）
            for (x, tilt) in [(0.22, -0.05), (0.32, 0.03)] {
                var stalk = Path()
                stalk.move(to: CGPoint(x: s * (x + 0.02), y: s * 0.53))
                stalk.addLine(to: CGPoint(x: s * (x + tilt), y: s * 0.4))
                g.stroke(stalk, with: .color(c.body), style: StrokeStyle(lineWidth: s * 0.025, lineCap: .round))
                let r = s * 0.035
                g.fill(Path(ellipseIn: CGRect(x: s * (x + tilt) - r, y: s * 0.4 - r, width: r * 2, height: r * 2)), with: .color(.black))
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}

struct YadoFace: View {
    let yado: Yado
    var size: CGFloat = 44

    var body: some View {
        if let d = yado.photo, let ui = UIImage(data: d) {
            Image(uiImage: ui).resizable().scaledToFill().frame(width: size, height: size).clipShape(Circle())
        } else {
            YadoArt(kind: yado.kind, size: size)
        }
    }
}

/// ケースが2つ以上のときの切り替え。
struct HabitatSwitch: View {
    let homes: [Habitat]
    @Binding var current: String

    var body: some View {
        if homes.count > 1 {
            Picker("ケース", selection: Binding(get: { Current.of(homes, current)?.key.uuidString ?? "" }, set: { current = $0 })) {
                ForEach(homes) { Text($0.title).tag($0.key.uuidString) }
            }
            .pickerStyle(.segmented)
        }
    }
}
