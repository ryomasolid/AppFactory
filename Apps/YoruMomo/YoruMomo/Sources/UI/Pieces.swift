import SwiftUI
import UIKit

/// 色：夜空の藍と、月の黄色。地は夜明け前のうすい藤色。
enum Ink {
    static let moon = Color(hex: 0x4B4FA8, dark: 0xA3A7F0)
    static let glow = Color(hex: 0xE0A93B, dark: 0xF5CD74)
    static let dusk = Color(hex: 0xF2F0F7, dark: 0x111118)
    static let sheet = Color(hex: 0xFFFFFF, dark: 0x1E1E2A)
    static let text = Color(hex: 0x272838, dark: 0xE8E8F2)
    static let berry = Color(hex: 0xD0577E, dark: 0xF295B3)
    static let sprout = Color(hex: 0x4E9A5C, dark: 0x8FD39A)
    static let bug = Color(hex: 0x8A6542, dark: 0xD0AA85)
    static let alarm = Color(hex: 0xC6403C, dark: 0xF28A85)

    static func of(_ l: Flag.Level) -> Color {
        switch l {
        case .tip: moon
        case .mind: glow
        case .act: alarm
        }
    }

    static func level(_ v: Int?) -> Color {
        switch v {
        case 0: moon.opacity(0.7)
        case 1: glow
        case 2: alarm
        default: Color.secondary.opacity(0.12)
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

struct Sheet<Content: View>: View {
    var title: String
    var symbol: String
    var color: Color = Ink.moon
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title).font(.headline).foregroundStyle(Ink.text)
                Spacer()
                Image(systemName: symbol).foregroundStyle(color)
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Ink.sheet, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct FlagRow: View {
    let flag: Flag

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Circle().fill(Ink.of(flag.level)).frame(width: 10, height: 10).padding(.top, 5)
            VStack(alignment: .leading, spacing: 3) {
                Text(flag.title).font(.subheadline.bold()).foregroundStyle(Ink.text)
                Text(flag.detail).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Ink.of(flag.level).opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct Metric: View {
    let value: String
    let label: String
    var color: Color = Ink.text

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.title3.bold().monospacedDigit()).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.7)
            Text(label).font(.caption).foregroundStyle(.secondary).lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// タップで選ぶ（もう一度押すと外れる）ボタンの並び。
struct Toggles<T: Hashable>: View {
    let items: [T]
    let name: (T) -> String
    let on: T?
    let key: String
    var color: Color = Ink.moon
    let tap: (T) -> Void

    var body: some View {
        HStack(spacing: 6) {
            ForEach(items, id: \.self) { item in
                let sel = item == on
                Button { tap(item) } label: {
                    Text(name(item)).font(.footnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.6)
                        .frame(maxWidth: .infinity).padding(.vertical, 9)
                        .background(sel ? color : Ink.dusk, in: Capsule())
                        .foregroundStyle(sel ? .white : Ink.text)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("\(key)-\(item)")
            }
        }
    }
}

/// 写真がないときの絵：大きな目と耳のフクロモモンガ。毛色で色を変える。
struct GliderArt: View {
    let coat: Coat
    var size: CGFloat = 44

    private var paint: (bg: Color, fur: Color, face: Color, stripe: Color) {
        switch coat {
        case .normal: (Color(hex: 0xE6E6F4, dark: 0x1D1D2A), Color(red: 0.62, green: 0.62, blue: 0.66), Color(red: 0.95, green: 0.93, blue: 0.9), Color(red: 0.3, green: 0.28, blue: 0.3))
        case .leucistic: (Color(hex: 0xEEE9F3, dark: 0x26212C), Color(red: 0.98, green: 0.97, blue: 0.95), Color(red: 1, green: 1, blue: 0.98), Color(red: 0.92, green: 0.9, blue: 0.88))
        case .whiteFace: (Color(hex: 0xE4EAF2, dark: 0x1C222A), Color(red: 0.6, green: 0.6, blue: 0.64), Color(red: 1, green: 1, blue: 1), Color(red: 0.4, green: 0.38, blue: 0.4))
        case .platinum: (Color(hex: 0xEAEAF0, dark: 0x22222A), Color(red: 0.82, green: 0.82, blue: 0.84), Color(red: 0.97, green: 0.96, blue: 0.94), Color(red: 0.6, green: 0.58, blue: 0.6))
        case .mosaic: (Color(hex: 0xF0EAE4, dark: 0x2A241F), Color(red: 0.88, green: 0.86, blue: 0.84), Color(red: 0.98, green: 0.97, blue: 0.95), Color(red: 0.45, green: 0.42, blue: 0.42))
        case .other: (Color(hex: 0xEDEAE6, dark: 0x25221F), Color(red: 0.7, green: 0.62, blue: 0.55), Color(red: 0.96, green: 0.93, blue: 0.88), Color(red: 0.38, green: 0.3, blue: 0.25))
        }
    }

    var body: some View {
        let p = paint
        Canvas { g, sz in
            let s = sz.width
            g.fill(Path(ellipseIn: CGRect(x: 0, y: 0, width: s, height: s)), with: .color(p.bg))
            // 耳
            for x in [0.2, 0.62] {
                g.fill(Path(ellipseIn: CGRect(x: s * x, y: s * 0.12, width: s * 0.2, height: s * 0.26)), with: .color(p.fur))
                g.fill(Path(ellipseIn: CGRect(x: s * (x + 0.04), y: s * 0.17, width: s * 0.12, height: s * 0.16)), with: .color(Color(red: 0.96, green: 0.75, blue: 0.78)))
            }
            // 顔
            g.fill(Path(ellipseIn: CGRect(x: s * 0.18, y: s * 0.26, width: s * 0.64, height: s * 0.58)), with: .color(p.fur))
            g.fill(Path(ellipseIn: CGRect(x: s * 0.28, y: s * 0.48, width: s * 0.44, height: s * 0.34)), with: .color(p.face))
            // 黒いすじ（額から鼻へ）
            var stripe = Path()
            stripe.move(to: CGPoint(x: s * 0.5, y: s * 0.27))
            stripe.addLine(to: CGPoint(x: s * 0.5, y: s * 0.58))
            g.stroke(stripe, with: .color(p.stripe), style: StrokeStyle(lineWidth: s * 0.05, lineCap: .round))
            // 大きな目（夜行性）
            for x in [0.37, 0.63] {
                g.fill(Path(ellipseIn: CGRect(x: s * x - s * 0.08, y: s * 0.42, width: s * 0.16, height: s * 0.16)), with: .color(Color(red: 0.08, green: 0.07, blue: 0.1)))
                g.fill(Path(ellipseIn: CGRect(x: s * x - s * 0.02, y: s * 0.44, width: s * 0.05, height: s * 0.05)), with: .color(.white))
            }
            // 鼻
            g.fill(Path(ellipseIn: CGRect(x: s * 0.46, y: s * 0.62, width: s * 0.08, height: s * 0.05)), with: .color(Color(red: 0.9, green: 0.6, blue: 0.65)))
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}

struct GliderFace: View {
    let glider: Glider
    var size: CGFloat = 44

    var body: some View {
        if let d = glider.photo, let ui = UIImage(data: d) {
            Image(uiImage: ui).resizable().scaledToFill().frame(width: size, height: size).clipShape(Circle())
        } else {
            GliderArt(coat: glider.coat, size: size)
        }
    }
}

/// 2匹以上のときの切り替え。
struct GliderSwitch: View {
    let all: [Glider]
    @Binding var chosen: String

    var body: some View {
        if all.count > 1 {
            HStack(spacing: 8) {
                ForEach(all) { g in
                    let on = Chosen.of(all, chosen)?.ident == g.ident
                    Button { chosen = g.ident.uuidString } label: {
                        HStack(spacing: 6) {
                            GliderFace(glider: g, size: 26)
                            Text(g.name).font(.subheadline.weight(on ? .bold : .regular))
                        }
                        .padding(.leading, 4).padding(.trailing, 12).padding(.vertical, 4)
                        .background(on ? Ink.moon.opacity(0.16) : Ink.sheet, in: Capsule())
                        .foregroundStyle(Ink.text)
                    }
                    .accessibilityIdentifier("glider-\(g.name)")
                }
                Spacer()
            }
        }
    }
}
