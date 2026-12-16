import SwiftUI
import UIKit

/// 色：牧草の黄緑と、ビタミンCのオレンジ。地はわらのような生成り。
enum Tone {
    static let leaf = Color(rgb: 0x4F8A3C, night: 0x96CF7E)
    static let citrus = Color(rgb: 0xE9822E, night: 0xF6AE6A)
    static let straw = Color(rgb: 0xF6F3EA, night: 0x15140F)
    static let card = Color(rgb: 0xFFFFFF, night: 0x22211B)
    static let ink = Color(rgb: 0x2D2A22, night: 0xEDEAE0)
    static let pellet = Color(rgb: 0xA4774B, night: 0xD6AB80)
    static let tablet = Color(rgb: 0x7A6DB8, night: 0xB3A8EE)
    static let water = Color(rgb: 0x3E86B5, night: 0x86C0E6)
    static let danger = Color(rgb: 0xC94A3A, night: 0xF09184)
    static let caution = Color(rgb: 0xD9A019, night: 0xF2C858)

    static func of(_ w: Notice.Weight) -> Color {
        switch w {
        case .hint: leaf
        case .watch: caution
        case .urgent: danger
        }
    }

    static func cell(_ v: Int?) -> Color {
        switch v {
        case 0: leaf.opacity(0.65)
        case 1: caution
        case 2: danger
        default: Color.secondary.opacity(0.12)
        }
    }

    static func of(_ s: Source) -> Color {
        switch s {
        case .veggie: leaf
        case .pellet: pellet
        case .tablet: tablet
        }
    }
}

extension Color {
    init(rgb: UInt32, night: UInt32) {
        self.init(uiColor: UIColor { t in
            let v = t.userInterfaceStyle == .dark ? night : rgb
            return UIColor(red: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: 1)
        })
    }
}

/// きょうの画面のカード。
struct Card<Content: View>: View {
    var title: String
    var icon: String
    var accent: Color = Tone.leaf
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label {
                Text(title).font(.headline).foregroundStyle(Tone.ink)
            } icon: {
                Image(systemName: icon).foregroundStyle(accent)
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Tone.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct NoticeRow: View {
    let notice: Notice

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            RoundedRectangle(cornerRadius: 2).fill(Tone.of(notice.weight)).frame(width: 4)
            VStack(alignment: .leading, spacing: 3) {
                Text(notice.title).font(.subheadline.bold()).foregroundStyle(Tone.ink)
                Text(notice.body).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Tone.of(notice.weight).opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct Stat: View {
    let value: String
    let caption: String
    var color: Color = Tone.ink

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.title3.bold().monospacedDigit()).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.7)
            Text(caption).font(.caption).foregroundStyle(.secondary).lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 1つだけ選ぶ（もう一度押すと外れる）チップの並び。
struct Choice<T: Hashable>: View {
    let options: [T]
    let title: (T) -> String
    let picked: T?
    let tag: String
    var color: Color = Tone.leaf
    let choose: (T) -> Void

    var body: some View {
        HStack(spacing: 6) {
            ForEach(options, id: \.self) { o in
                let on = o == picked
                Button { choose(o) } label: {
                    Text(title(o)).font(.footnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.6)
                        .frame(maxWidth: .infinity).padding(.vertical, 9)
                        .background(on ? color : Tone.straw, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .foregroundStyle(on ? .white : Tone.ink)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("\(tag)-\(o)")
            }
        }
    }
}

/// 写真がないときの絵：丸いからだに小さな耳のモルモットを横から。毛の色で塗りわける。
struct CavyArt: View {
    let paint: Paint
    var size: CGFloat = 44

    private var colors: (back: Color, a: Color, b: Color) {
        switch paint {
        case .brownWhite: (Color(rgb: 0xEEF4E4, night: 0x1E241A), Color(red: 0.78, green: 0.5, blue: 0.26), Color(red: 0.98, green: 0.96, blue: 0.92))
        case .tricolor: (Color(rgb: 0xF4EEE4, night: 0x26201A), Color(red: 0.2, green: 0.17, blue: 0.15), Color(red: 0.86, green: 0.56, blue: 0.27))
        case .blackWhite: (Color(rgb: 0xE9EEF2, night: 0x1B2026), Color(red: 0.16, green: 0.15, blue: 0.15), Color(red: 0.98, green: 0.97, blue: 0.95))
        case .golden: (Color(rgb: 0xF5EFDF, night: 0x29241A), Color(red: 0.9, green: 0.7, blue: 0.4), Color(red: 0.95, green: 0.82, blue: 0.58))
        case .white: (Color(rgb: 0xECF0EA, night: 0x1F231D), Color(red: 0.97, green: 0.96, blue: 0.94), Color(red: 1, green: 1, blue: 0.99))
        case .other: (Color(rgb: 0xEFEBE5, night: 0x24211D), Color(red: 0.6, green: 0.55, blue: 0.5), Color(red: 0.88, green: 0.84, blue: 0.78))
        }
    }

    var body: some View {
        let p = colors
        Canvas { g, sz in
            let s = sz.width
            g.fill(Path(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerRadius: s * 0.5), with: .color(p.back))
            // からだ（横長のまる）
            let body = CGRect(x: s * 0.12, y: s * 0.3, width: s * 0.78, height: s * 0.5)
            g.fill(Path(ellipseIn: body), with: .color(p.a))
            // ぶち（後ろ半分を別の色に）
            g.clip(to: Path(ellipseIn: body))
            g.fill(Path(CGRect(x: s * 0.12, y: s * 0.3, width: s * 0.36, height: s * 0.5)), with: .color(p.b))
        }
        .overlay {
            Canvas { g, sz in
                let s = sz.width
                // 耳（花びらのような小さな耳）
                g.fill(Path(ellipseIn: CGRect(x: s * 0.62, y: s * 0.27, width: s * 0.13, height: s * 0.1)), with: .color(Color(red: 0.9, green: 0.62, blue: 0.6)))
                // 目
                g.fill(Path(ellipseIn: CGRect(x: s * 0.74, y: s * 0.44, width: s * 0.07, height: s * 0.07)), with: .color(Color(red: 0.1, green: 0.08, blue: 0.08)))
                g.fill(Path(ellipseIn: CGRect(x: s * 0.765, y: s * 0.448, width: s * 0.022, height: s * 0.022)), with: .color(.white))
                // 鼻
                g.fill(Path(ellipseIn: CGRect(x: s * 0.86, y: s * 0.55, width: s * 0.04, height: s * 0.03)), with: .color(Color(red: 0.85, green: 0.55, blue: 0.55)))
                // 牧草
                var hay = Path()
                for i in 0..<5 {
                    let x = s * (0.16 + Double(i) * 0.15)
                    hay.move(to: CGPoint(x: x, y: s * 0.86))
                    hay.addLine(to: CGPoint(x: x + s * 0.06, y: s * 0.76))
                }
                g.stroke(hay, with: .color(Color(red: 0.55, green: 0.7, blue: 0.3)), style: StrokeStyle(lineWidth: s * 0.025, lineCap: .round))
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}

struct CavyFace: View {
    let cavy: Cavy
    var size: CGFloat = 44

    var body: some View {
        if let d = cavy.photo, let ui = UIImage(data: d) {
            Image(uiImage: ui).resizable().scaledToFill().frame(width: size, height: size).clipShape(Circle())
        } else {
            CavyArt(paint: cavy.paint, size: size)
        }
    }
}

/// 2匹以上のときの切り替え。
struct HerdPicker: View {
    let herd: [Cavy]
    @Binding var focus: String

    var body: some View {
        if herd.count > 1 {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(herd) { c in
                        let on = Focus.pick(herd, focus)?.ident == c.ident
                        Button { focus = c.ident.uuidString } label: {
                            HStack(spacing: 6) {
                                CavyFace(cavy: c, size: 26)
                                Text(c.name).font(.subheadline.weight(on ? .bold : .regular))
                            }
                            .padding(.leading, 4).padding(.trailing, 12).padding(.vertical, 4)
                            .background(on ? Tone.leaf.opacity(0.18) : Tone.card, in: Capsule())
                            .foregroundStyle(Tone.ink)
                        }
                        .accessibilityIdentifier("cavy-\(c.name)")
                    }
                }
            }
        }
    }
}

/// 目安に対する棒（ビタミンC のきょうの量）。
struct NeedBar: View {
    let value: Double
    let need: Double

    var body: some View {
        GeometryReader { geo in
            let k = need > 0 ? min(1, value / need) : 0
            ZStack(alignment: .leading) {
                Capsule().fill(Tone.straw)
                Capsule().fill(k >= 1 ? Tone.leaf : Tone.citrus).frame(width: max(8, geo.size.width * k))
            }
        }
        .frame(height: 12)
        .accessibilityElement()
        .accessibilityLabel("目安の\(Fmt.pct(need > 0 ? value / need * 100 : 0))")
    }
}
