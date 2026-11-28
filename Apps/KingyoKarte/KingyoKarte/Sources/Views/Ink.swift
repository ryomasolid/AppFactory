import SwiftUI
import UIKit

/// 色：金魚の朱と、水の青。地はうすい水色。
enum Ink {
    static let koi = Color(day: 0xE0602A, night: 0xFF8D5C)
    static let water = Color(day: 0x2F7FA8, night: 0x74B9DD)
    static let pond = Color(day: 0xEEF5F6, night: 0x111719)
    static let sheet = Color(day: 0xFFFFFF, night: 0x1F2729)
    static let text = Color(day: 0x22323A, night: 0xE7EEF0)
    static let amber = Color(day: 0xD18A12, night: 0xF2B544)
    static let red = Color(day: 0xC6352B, night: 0xF07A70)
    static let leaf = Color(day: 0x3A8A5A, night: 0x84CFA0)

    static func of(_ t: Alert.Tone) -> Color {
        switch t {
        case .note: water
        case .caution: amber
        case .act: red
        }
    }

    static func of(_ m: Mood) -> Color {
        switch m {
        case .better: leaf
        case .same: water
        case .worse: red
        }
    }
}

extension Color {
    init(day: UInt32, night: UInt32) {
        self.init(uiColor: UIColor { tc in
            let v = tc.userInterfaceStyle == .dark ? night : day
            return UIColor(red: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1)
        })
    }
}

struct Card<Body: View>: View {
    var head: String?
    var icon: String?
    var accent: Color = Ink.koi
    @ViewBuilder var content: () -> Body

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let head {
                HStack(spacing: 8) {
                    if let icon { Image(systemName: icon).foregroundStyle(accent) }
                    Text(head).font(.headline).foregroundStyle(Ink.text)
                }
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Ink.sheet, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct AlertRow: View {
    let alert: Alert

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: alert.tone == .act ? "exclamationmark.octagon.fill" : alert.tone == .caution ? "exclamationmark.triangle.fill" : "drop.circle.fill")
                .foregroundStyle(Ink.of(alert.tone))
                .padding(.top, 1)
            VStack(alignment: .leading, spacing: 3) {
                Text(alert.head).font(.subheadline.bold()).foregroundStyle(Ink.text)
                Text(alert.body).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Ink.of(alert.tone).opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

/// 数字と小さな説明。
struct Stat: View {
    let big: String
    let small: String
    var color: Color = Ink.text

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(big).font(.title3.bold().monospacedDigit()).foregroundStyle(color)
            Text(small).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 小さなラベル。
struct Pill: View {
    let text: String
    var color: Color = Ink.water

    var body: some View {
        Text(text).font(.caption.bold()).foregroundStyle(color)
            .padding(.horizontal, 9).padding(.vertical, 4)
            .background(color.opacity(0.13), in: Capsule())
    }
}

enum Show {
    static func date(_ d: Date) -> String { d.formatted(.dateTime.month().day().weekday(.short)) }

    static func ago(_ d: Date, now: Date = Date()) -> String {
        switch Cal.gap(d, now) {
        case 0: "きょう"
        case 1: "きのう"
        case let n: "\(n)日前"
        }
    }
}

/// 写真がないときの金魚の絵。品種で色と形を変える。
struct FishArt: View {
    let breed: Breed
    var size: CGFloat = 44

    private var colors: (bg: Color, body: Color, belly: Color) {
        switch breed {
        case .wakin, .comet: (Color(day: 0xE3F1F5, night: 0x203238), Color(red: 0.92, green: 0.36, blue: 0.16), Color(red: 1, green: 0.78, blue: 0.55))
        case .demekin: (Color(day: 0xE6ECF2, night: 0x232A33), Color(white: 0.15), Color(white: 0.35))
        case .azuma: (Color(day: 0xE9EEF6, night: 0x252B36), Color(red: 0.35, green: 0.45, blue: 0.7), Color(red: 0.95, green: 0.55, blue: 0.4))
        case .pearl: (Color(day: 0xF4EDE3, night: 0x332D24), Color(red: 0.97, green: 0.85, blue: 0.7), Color.white)
        default: (Color(day: 0xF8E9E2, night: 0x382A24), Color(red: 0.9, green: 0.3, blue: 0.18), Color.white)
        }
    }

    var body: some View {
        let c = colors
        let round = breed.roundBody
        Canvas { g, sz in
            let s = sz.width
            g.fill(Path(ellipseIn: CGRect(x: 0, y: 0, width: s, height: s)), with: .color(c.bg))
            // 尾びれ
            var tail = Path()
            tail.move(to: CGPoint(x: s * 0.62, y: s * 0.5))
            tail.addQuadCurve(to: CGPoint(x: s * 0.94, y: s * 0.24), control: CGPoint(x: s * 0.8, y: s * 0.3))
            tail.addQuadCurve(to: CGPoint(x: s * 0.86, y: s * 0.5), control: CGPoint(x: s * 0.84, y: s * 0.4))
            tail.addQuadCurve(to: CGPoint(x: s * 0.94, y: s * 0.76), control: CGPoint(x: s * 0.84, y: s * 0.6))
            tail.addQuadCurve(to: CGPoint(x: s * 0.62, y: s * 0.5), control: CGPoint(x: s * 0.8, y: s * 0.7))
            g.fill(tail, with: .color(c.body.opacity(0.8)))
            // からだ
            let h = round ? 0.46 : 0.34
            let rect = CGRect(x: s * 0.14, y: s * (0.5 - h / 2), width: s * 0.56, height: s * h)
            g.fill(Path(ellipseIn: rect), with: .color(c.body))
            g.fill(Path(ellipseIn: CGRect(x: s * 0.22, y: s * 0.5, width: s * 0.36, height: s * h * 0.42)), with: .color(c.belly.opacity(0.75)))
            // 目
            let eye = breed == .demekin ? 0.1 : 0.065
            g.fill(Path(ellipseIn: CGRect(x: s * 0.24, y: s * 0.4, width: s * eye, height: s * eye)), with: .color(.white))
            g.fill(Path(ellipseIn: CGRect(x: s * (0.24 + eye * 0.25), y: s * (0.4 + eye * 0.25), width: s * eye * 0.6, height: s * eye * 0.6)), with: .color(.black))
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}

struct FishFace: View {
    let fish: Goldfish
    var size: CGFloat = 44

    var body: some View {
        if let data = fish.photo, let ui = UIImage(data: data) {
            Image(uiImage: ui).resizable().scaledToFill().frame(width: size, height: size).clipShape(Circle())
        } else {
            FishArt(breed: fish.breed, size: size)
        }
    }
}
