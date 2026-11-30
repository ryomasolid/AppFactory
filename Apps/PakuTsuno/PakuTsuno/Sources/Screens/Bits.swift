import SwiftUI
import UIKit

/// 色：苔の緑と、カエルのおなかの黄色。地はうすい若草色。
enum Swatch {
    static let leaf = Color(hex: 0x3E8E4E, dark: 0x82CF8F)
    static let belly = Color(hex: 0xE2A72E, dark: 0xF4CB72)
    static let ground = Color(hex: 0xF1F5EC, dark: 0x111511)
    static let panel = Color(hex: 0xFFFFFF, dark: 0x1D231D)
    static let ink = Color(hex: 0x24302A, dark: 0xE5ECE6)
    static let water = Color(hex: 0x3A86B8, dark: 0x86BFE6)
    static let red = Color(hex: 0xC63E3E, dark: 0xF2877F)
    static let mud = Color(hex: 0x8A6A44, dark: 0xCDAE86)

    static func of(_ r: Note.Rank) -> Color {
        switch r {
        case .hint: leaf
        case .warn: belly
        case .stop: red
        }
    }

    static func of(_ e: End) -> Color {
        switch e {
        case .ate: leaf
        case .refused: belly
        case .vomit: red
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

/// 見出しと中身の板。
struct Tile<Content: View>: View {
    var title: String
    var glyph: String
    var tint: Color = Swatch.leaf
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: glyph).foregroundStyle(tint)
                Text(title).font(.headline).foregroundStyle(Swatch.ink)
                Spacer()
            }
            content()
        }
        .padding(16)
        .background(Swatch.panel, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

struct NoteRow: View {
    let note: Note

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(note.title, systemImage: note.rank == .stop ? "xmark.octagon.fill" : note.rank == .warn ? "exclamationmark.bubble.fill" : "leaf.fill")
                .font(.subheadline.bold()).foregroundStyle(Swatch.of(note.rank))
            Text(note.line).font(.footnote).foregroundStyle(Swatch.ink.opacity(0.75)).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Swatch.of(note.rank).opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct Big: View {
    let text: String
    let sub: String
    var color: Color = Swatch.ink

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(text).font(.title3.bold().monospacedDigit()).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.7)
            Text(sub).font(.caption).foregroundStyle(.secondary).lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 1つ選ぶボタンの並び。
struct Choice<T: Hashable>: View {
    let all: [T]
    let title: (T) -> String
    @Binding var picked: T
    let id: String
    var columns = 3
    var tint: Color = Swatch.leaf

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: columns), spacing: 6) {
            ForEach(all, id: \.self) { v in
                let on = v == picked
                Button { picked = v } label: {
                    Text(title(v)).font(.footnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity).padding(.vertical, 9)
                        .background(on ? tint.opacity(0.9) : Swatch.ground, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .foregroundStyle(on ? .white : Swatch.ink)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("\(id)-\(v)")
            }
        }
    }
}

/// 写真がないときの絵：まんまるで口の大きいツノガエル。品種で色を変える。
struct FrogArt: View {
    let line: Line
    var size: CGFloat = 44

    private var paint: (bg: Color, skin: Color, spot: Color, belly: Color) {
        switch line {
        case .bell: (Color(hex: 0xE8F2E2, dark: 0x1C261A), Color(red: 0.45, green: 0.66, blue: 0.3), Color(red: 0.55, green: 0.3, blue: 0.2), Color(red: 0.95, green: 0.9, blue: 0.7))
        case .cranwell: (Color(hex: 0xF2EEDF, dark: 0x27241A), Color(red: 0.62, green: 0.6, blue: 0.35), Color(red: 0.35, green: 0.3, blue: 0.2), Color(red: 0.93, green: 0.88, blue: 0.75))
        case .chaco: (Color(hex: 0xE4EFEA, dark: 0x1A2622), Color(red: 0.36, green: 0.52, blue: 0.4), Color(red: 0.2, green: 0.3, blue: 0.24), Color(red: 0.9, green: 0.88, blue: 0.8))
        case .albino: (Color(hex: 0xF5EDE2, dark: 0x2B241C), Color(red: 0.99, green: 0.84, blue: 0.55), Color(red: 0.95, green: 0.6, blue: 0.4), Color(red: 1, green: 0.95, blue: 0.85))
        case .mint: (Color(hex: 0xE2F2EF, dark: 0x182824), Color(red: 0.5, green: 0.8, blue: 0.62), Color(red: 0.3, green: 0.55, blue: 0.45), Color(red: 0.92, green: 0.96, blue: 0.85))
        case .other: (Color(hex: 0xECEFE6, dark: 0x21251C), Color(red: 0.5, green: 0.6, blue: 0.4), Color(red: 0.4, green: 0.35, blue: 0.25), Color(red: 0.93, green: 0.9, blue: 0.78))
        }
    }

    var body: some View {
        let p = paint
        Canvas { g, sz in
            let s = sz.width
            g.fill(Path(ellipseIn: CGRect(x: 0, y: 0, width: s, height: s)), with: .color(p.bg))
            // からだ（まんまる）
            let body = CGRect(x: s * 0.12, y: s * 0.3, width: s * 0.76, height: s * 0.58)
            g.fill(Path(ellipseIn: body), with: .color(p.skin))
            g.fill(Path(ellipseIn: CGRect(x: s * 0.26, y: s * 0.62, width: s * 0.48, height: s * 0.24)), with: .color(p.belly))
            // もよう
            for (x, y, r) in [(0.22, 0.45, 0.05), (0.74, 0.47, 0.05), (0.5, 0.4, 0.04), (0.3, 0.58, 0.035), (0.7, 0.6, 0.035)] {
                g.fill(Path(ellipseIn: CGRect(x: s * (x - r), y: s * (y - r), width: s * r * 2, height: s * r * 2)), with: .color(p.spot.opacity(0.7)))
            }
            // 目（ツノのような出っぱり）
            for x in [0.32, 0.68] {
                g.fill(Path(ellipseIn: CGRect(x: s * (x - 0.1), y: s * 0.2, width: s * 0.2, height: s * 0.18)), with: .color(p.skin))
                g.fill(Path(ellipseIn: CGRect(x: s * (x - 0.06), y: s * 0.24, width: s * 0.12, height: s * 0.1)), with: .color(Color(red: 0.95, green: 0.85, blue: 0.4)))
                g.fill(Path(CGRect(x: s * (x - 0.05), y: s * 0.28, width: s * 0.1, height: s * 0.025)), with: .color(.black))
            }
            // 大きな口
            var mouth = Path()
            mouth.move(to: CGPoint(x: s * 0.2, y: s * 0.55))
            mouth.addQuadCurve(to: CGPoint(x: s * 0.8, y: s * 0.55), control: CGPoint(x: s * 0.5, y: s * 0.64))
            g.stroke(mouth, with: .color(p.spot), style: StrokeStyle(lineWidth: s * 0.025, lineCap: .round))
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}

struct FrogFace: View {
    let frog: Frog
    var size: CGFloat = 44

    var body: some View {
        if let d = frog.photo, let ui = UIImage(data: d) {
            Image(uiImage: ui).resizable().scaledToFill().frame(width: size, height: size).clipShape(Circle())
        } else {
            FrogArt(line: frog.line, size: size)
        }
    }
}

/// 2匹以上のときの切り替え。
struct FrogBar: View {
    let frogs: [Frog]
    @Binding var focus: String

    var body: some View {
        if frogs.count > 1 {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(frogs) { f in
                        let on = Focus.of(frogs, focus)?.tag == f.tag
                        Button { focus = f.tag.uuidString } label: {
                            HStack(spacing: 6) {
                                FrogFace(frog: f, size: 26)
                                Text(f.name).font(.subheadline.weight(on ? .bold : .regular))
                            }
                            .padding(.leading, 4).padding(.trailing, 12).padding(.vertical, 4)
                            .background(on ? Swatch.leaf.opacity(0.18) : Swatch.panel, in: Capsule())
                            .foregroundStyle(Swatch.ink)
                        }
                        .accessibilityIdentifier("frog-\(f.name)")
                    }
                }
            }
        }
    }
}
