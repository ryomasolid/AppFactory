import SwiftUI
import UIKit

/// 色：冷たい水の青緑と、エラの桃色。地はうすい桜色。
enum Tone {
    static let pond = Color(hex: 0x2A8C96, dark: 0x6FCAD2)
    static let gill = Color(hex: 0xD9567A, dark: 0xF39AB4)
    static let paper = Color(hex: 0xF7F1F2, dark: 0x121415)
    static let sheet = Color(hex: 0xFFFFFF, dark: 0x1E2224)
    static let ink = Color(hex: 0x23303A, dark: 0xE6ECEF)
    static let amber = Color(hex: 0xC7841C, dark: 0xF2BE5C)
    static let red = Color(hex: 0xC93A3A, dark: 0xF38A82)
    static let cool = Color(hex: 0x5C8FD6, dark: 0x9CBEF0)

    static func of(_ l: Hint.Level) -> Color {
        switch l {
        case .note: pond
        case .watch: amber
        case .urgent: red
        }
    }

    static func of(level: Int?) -> Color {
        switch level {
        case 0: pond.opacity(0.75)
        case 1: amber
        case 2: red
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

/// 角の丸い白い板。
struct Panel<Content: View>: View {
    var title: String
    var symbol: String
    var accent: Color = Tone.pond
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: symbol).foregroundStyle(accent).font(.subheadline.bold())
                    .frame(width: 30, height: 30).background(accent.opacity(0.14), in: Circle())
                Text(title).font(.headline).foregroundStyle(Tone.ink)
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Tone.sheet, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: Tone.ink.opacity(0.05), radius: 8, y: 3)
    }
}

struct HintRow: View {
    let hint: Hint

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            RoundedRectangle(cornerRadius: 2).fill(Tone.of(hint.level)).frame(width: 4)
            VStack(alignment: .leading, spacing: 3) {
                Text(hint.title).font(.subheadline.bold()).foregroundStyle(Tone.ink)
                Text(hint.body).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Image(systemName: hint.level == .urgent ? "exclamationmark.triangle.fill" : hint.level == .watch ? "eye.fill" : "lightbulb.fill")
                .foregroundStyle(Tone.of(hint.level)).font(.footnote)
        }
        .padding(12)
        .background(Tone.of(hint.level).opacity(0.1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

/// 大きな数字と小さな説明。
struct Stat: View {
    let big: String
    let small: String
    var color: Color = Tone.ink

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(big).font(.title3.bold().monospacedDigit()).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.7)
            Text(small).font(.caption).foregroundStyle(.secondary).lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 選べるボタンを格子に並べる。
struct Pills<T: Hashable>: View {
    let items: [T]
    let name: (T) -> String
    let chosen: T?
    let tag: String
    var across = 2
    var color: Color = Tone.pond
    let tap: (T) -> Void

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: across), spacing: 6) {
            ForEach(items, id: \.self) { item in
                let on = item == chosen
                Button { tap(item) } label: {
                    Text(name(item)).font(.footnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity).padding(.vertical, 9)
                        .background(on ? color : Tone.paper, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .foregroundStyle(on ? .white : Tone.ink)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("\(tag)-\(item)")
            }
        }
    }
}

/// 写真がないときの顔の絵。色の種類で肌とエラの色を変える。
struct UpaArt: View {
    let morph: Morph
    var size: CGFloat = 44

    private var paint: (back: Color, skin: Color, gill: Color, eye: Color) {
        switch morph {
        case .leucistic: (Color(hex: 0xDDF0F1, dark: 0x1A2C2E), Color(red: 1, green: 0.88, blue: 0.9), Color(red: 0.93, green: 0.42, blue: 0.56), .black)
        case .marble: (Color(hex: 0xE3EBDF, dark: 0x202A1D), Color(red: 0.42, green: 0.45, blue: 0.38), Color(red: 0.3, green: 0.32, blue: 0.3), .black)
        case .gold: (Color(hex: 0xE2EEF5, dark: 0x1B2830), Color(red: 0.99, green: 0.84, blue: 0.45), Color(red: 0.98, green: 0.62, blue: 0.35), Color(red: 0.75, green: 0.5, blue: 0.2))
        case .albino: (Color(hex: 0xEDE6F3, dark: 0x251F2B), Color(red: 1, green: 0.96, blue: 0.9), Color(red: 0.97, green: 0.55, blue: 0.6), Color(red: 0.85, green: 0.25, blue: 0.35))
        case .black: (Color(hex: 0xE5EAF0, dark: 0x1D2229), Color(red: 0.2, green: 0.22, blue: 0.26), Color(red: 0.32, green: 0.3, blue: 0.4), Color(red: 0.05, green: 0.05, blue: 0.08))
        case .other: (Color(hex: 0xF1E9E4, dark: 0x2A2320), Color(red: 0.9, green: 0.72, blue: 0.75), Color(red: 0.78, green: 0.4, blue: 0.5), .black)
        }
    }

    var body: some View {
        let p = paint
        Canvas { g, sz in
            let s = sz.width
            g.fill(Path(ellipseIn: CGRect(x: 0, y: 0, width: s, height: s)), with: .color(p.back))
            // エラ：左右に3本ずつ。羽のように小さな房をつける。
            for side in [-1.0, 1.0] {
                for (i, angle) in [-0.55, -0.15, 0.25].enumerated() {
                    let root = CGPoint(x: s * (0.5 + side * 0.26), y: s * (0.44 + Double(i) * 0.06))
                    let len = s * (i == 1 ? 0.24 : 0.2)
                    let dir = CGVector(dx: side * cos(angle), dy: sin(angle) - 0.35)
                    let tip = CGPoint(x: root.x + dir.dx * len, y: root.y + dir.dy * len)
                    var stem = Path()
                    stem.move(to: root)
                    stem.addLine(to: tip)
                    g.stroke(stem, with: .color(p.gill), style: StrokeStyle(lineWidth: s * 0.035, lineCap: .round))
                    for k in 1...4 {
                        let f = Double(k) / 4.6
                        let c = CGPoint(x: root.x + (tip.x - root.x) * f, y: root.y + (tip.y - root.y) * f)
                        let r = s * 0.026
                        g.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(p.gill.opacity(0.85)))
                    }
                }
            }
            // あたま
            let head = CGRect(x: s * 0.2, y: s * 0.3, width: s * 0.6, height: s * 0.46)
            g.fill(Path(ellipseIn: head), with: .color(p.skin))
            // 目
            for x in [0.33, 0.67] {
                let r = s * 0.035
                g.fill(Path(ellipseIn: CGRect(x: s * x - r, y: s * 0.48 - r, width: r * 2, height: r * 2)), with: .color(p.eye))
            }
            // ほっぺ
            for x in [0.29, 0.71] {
                g.fill(Path(ellipseIn: CGRect(x: s * x - s * 0.05, y: s * 0.56, width: s * 0.1, height: s * 0.05)), with: .color(p.gill.opacity(0.35)))
            }
            // くち（にっこり）
            var smile = Path()
            smile.move(to: CGPoint(x: s * 0.38, y: s * 0.58))
            smile.addQuadCurve(to: CGPoint(x: s * 0.62, y: s * 0.58), control: CGPoint(x: s * 0.5, y: s * 0.66))
            g.stroke(smile, with: .color(p.eye.opacity(0.7)), style: StrokeStyle(lineWidth: s * 0.018, lineCap: .round))
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}

struct UpaFace: View {
    let upa: Upa
    var size: CGFloat = 44

    var body: some View {
        if let d = upa.photo, let ui = UIImage(data: d) {
            Image(uiImage: ui).resizable().scaledToFill().frame(width: size, height: size).clipShape(Circle())
        } else {
            UpaArt(morph: upa.morph, size: size)
        }
    }
}

/// 2匹以上のときの切り替え。
struct UpaSwitcher: View {
    let all: [Upa]
    @Binding var chosen: String

    var body: some View {
        if all.count > 1 {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(all) { u in
                        let on = Pick.of(all, chosen)?.uid == u.uid
                        Button { chosen = u.uid.uuidString } label: {
                            HStack(spacing: 6) {
                                UpaFace(upa: u, size: 26)
                                Text(u.name).font(.subheadline.weight(on ? .bold : .regular))
                            }
                            .padding(.leading, 4).padding(.trailing, 12).padding(.vertical, 4)
                            .background(on ? Tone.gill.opacity(0.16) : Tone.sheet, in: Capsule())
                            .overlay(Capsule().stroke(on ? Tone.gill.opacity(0.5) : .clear))
                            .foregroundStyle(Tone.ink)
                        }
                        .accessibilityIdentifier("upa-\(u.name)")
                    }
                }
            }
        }
    }
}
