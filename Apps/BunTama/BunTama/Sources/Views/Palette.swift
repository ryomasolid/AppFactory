import SwiftData
import SwiftUI
import UIKit

/// 色：文鳥のくちばしの赤と、羽のグレー。地は卵の殻のような生成り。
enum Palette {
    static let beak = Color(light: 0xD23F3F, dark: 0xF2716C)
    static let ink = Color(light: 0x2F3440, dark: 0xECEDEF)
    static let shell = Color(light: 0xF7F3EC, dark: 0x16171A)
    static let paper = Color(light: 0xFFFFFF, dark: 0x25262B)
    static let slate = Color(light: 0x6B7482, dark: 0xA9B1BD)
    static let leaf = Color(light: 0x4E8A52, dark: 0x8CCB8F)
    static let sun = Color(light: 0xD8901C, dark: 0xF3B54A)
    static let night = Color(light: 0x4C5A8C, dark: 0x9AA8DA)

    static func of(_ l: Notice.Level) -> Color {
        switch l {
        case .info: night
        case .watch: sun
        case .urgent: beak
        }
    }

    static func of(_ l: Daylight.Level) -> Color {
        switch l {
        case .fine: leaf
        case .bitLong: sun
        case .long: beak
        }
    }

    static func of(_ l: Heat.Level) -> Color {
        switch l {
        case .calm: leaf
        case .mild: sun
        case .strong: beak
        }
    }
}

extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { t in
            let v = t.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat(v >> 16 & 0xFF) / 255, green: CGFloat(v >> 8 & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: 1)
        })
    }
}

/// 角丸の白い面。
struct Panel<Content: View>: View {
    var title: String?
    var symbol: String?
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title {
                Label {
                    Text(title).font(.headline).foregroundStyle(Palette.ink)
                } icon: {
                    if let symbol { Image(systemName: symbol).foregroundStyle(Palette.beak) }
                }
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.paper, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct NoticeRow: View {
    let notice: Notice

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: notice.symbol)
                .foregroundStyle(Palette.of(notice.level))
                .frame(width: 22)
                .padding(.top, 1)
            VStack(alignment: .leading, spacing: 3) {
                Text(notice.title).font(.subheadline.bold()).foregroundStyle(Palette.ink)
                Text(notice.detail).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Palette.of(notice.level).opacity(0.13), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

/// 大きめの数字と小さな説明。
struct Figure: View {
    let value: String
    let caption: String
    var tint: Color = Palette.ink

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.title3.bold().monospacedDigit()).foregroundStyle(tint)
            Text(caption).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

enum Fmt {
    static func day(_ d: Date) -> String { d.formatted(.dateTime.month().day().weekday(.short)) }
    static func time(_ d: Date) -> String { d.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)) }

    static func clock(_ minutes: Int) -> String { String(format: "%d:%02d", minutes / 60, minutes % 60) }

    static func ago(_ d: Date, now: Date = Date()) -> String {
        switch Days.between(d, now) {
        case 0: "きょう"
        case 1: "きのう"
        case let n: "\(n)日前"
        }
    }
}

/// 写真がないときの文鳥の絵。羽の色でぬり分ける。
struct BirdFace: View {
    let color: Plumage
    var size: CGFloat = 44

    private var tones: (bg: Color, cap: Color, body: Color, cheek: Color) {
        switch color {
        case .sakura, .normal: (Color(light: 0xE9ECF1, dark: 0x3A3F49), Color(white: 0.12), Color(red: 0.55, green: 0.58, blue: 0.63), .white)
        case .white: (Color(light: 0xF4E6E3, dark: 0x4A3B3A), .white, .white, .white)
        case .silver: (Color(light: 0xEDEFF3, dark: 0x3D414A), Color(white: 0.45), Color(white: 0.75), .white)
        case .cinnamon: (Color(light: 0xF4EBE1, dark: 0x4A4036), Color(red: 0.55, green: 0.38, blue: 0.27), Color(red: 0.8, green: 0.68, blue: 0.58), .white)
        case .cream: (Color(light: 0xF6EFE2, dark: 0x4A4536), Color(red: 0.84, green: 0.74, blue: 0.6), Color(red: 0.93, green: 0.88, blue: 0.8), .white)
        case .other: (Color(light: 0xE8F0EA, dark: 0x37453A), Color(white: 0.3), Color(white: 0.6), .white)
        }
    }

    var body: some View {
        let t = tones
        Canvas { ctx, sz in
            let s = sz.width
            ctx.fill(Path(ellipseIn: CGRect(x: 0, y: 0, width: s, height: s)), with: .color(t.bg))
            // からだ
            ctx.fill(Path(ellipseIn: CGRect(x: s * 0.18, y: s * 0.42, width: s * 0.64, height: s * 0.62)), with: .color(t.body))
            // あたま（黒い帽子）とほっぺ
            ctx.fill(Path(ellipseIn: CGRect(x: s * 0.2, y: s * 0.14, width: s * 0.6, height: s * 0.56)), with: .color(t.cap))
            ctx.fill(Path(ellipseIn: CGRect(x: s * 0.22, y: s * 0.38, width: s * 0.56, height: s * 0.32)), with: .color(t.cheek))
            if color == .white {
                ctx.stroke(Path(ellipseIn: CGRect(x: s * 0.2, y: s * 0.14, width: s * 0.6, height: s * 0.56)), with: .color(.black.opacity(0.08)), lineWidth: s * 0.02)
            }
            // 目（赤いアイリング）
            for x in [0.36, 0.64] {
                ctx.fill(Path(ellipseIn: CGRect(x: s * (x - 0.06), y: s * 0.3, width: s * 0.12, height: s * 0.12)), with: .color(Color(red: 0.86, green: 0.25, blue: 0.25)))
                ctx.fill(Path(ellipseIn: CGRect(x: s * (x - 0.035), y: s * 0.325, width: s * 0.07, height: s * 0.07)), with: .color(.black))
            }
            // くちばし
            var beak = Path()
            beak.move(to: CGPoint(x: s * 0.4, y: s * 0.42))
            beak.addQuadCurve(to: CGPoint(x: s * 0.6, y: s * 0.42), control: CGPoint(x: s * 0.5, y: s * 0.34))
            beak.addQuadCurve(to: CGPoint(x: s * 0.4, y: s * 0.42), control: CGPoint(x: s * 0.5, y: s * 0.66))
            ctx.fill(beak, with: .color(Color(red: 0.88, green: 0.24, blue: 0.27)))
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}

struct BirdIcon: View {
    let bird: Bird
    var size: CGFloat = 44

    var body: some View {
        if let data = bird.picture, let img = UIImage(data: data) {
            Image(uiImage: img).resizable().scaledToFill().frame(width: size, height: size).clipShape(Circle())
        } else {
            BirdFace(color: bird.color, size: size)
        }
    }
}

/// 2羽以上のとき、上に並べて切りかえる。
struct BirdSwitch: View {
    let all: [Bird]
    @Binding var current: String

    var body: some View {
        if all.count > 1 {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(all) { b in
                        let on = Current.pick(all, current)?.uid == b.uid
                        Button { current = b.uid.uuidString } label: {
                            HStack(spacing: 6) {
                                BirdIcon(bird: b, size: 26)
                                Text(b.name).font(.subheadline.weight(on ? .bold : .regular))
                            }
                            .padding(.leading, 4).padding(.trailing, 12).padding(.vertical, 4)
                            .background(on ? Palette.beak.opacity(0.16) : Palette.paper, in: Capsule())
                            .foregroundStyle(Palette.ink)
                        }
                        .accessibilityIdentifier("bird-\(b.name)")
                    }
                }
            }
        }
    }
}

/// 記録がふえた・へったときに画面を描き直すための見張り。
/// 子の記録を足しても Bird の配列の変化が SwiftUI に届かないことがあるので、種類ごとに数を見る。
struct Changes: DynamicProperty {
    @Query private var signs: [SignDay]
    @Query private var eggs: [Egg]
    @Query private var sits: [Sitting]
    @Query private var moults: [Moult]
    @Query private var scales: [Scale]

    var stamp: [Int] { [signs.count, eggs.count, sits.count, moults.count, scales.count] }
}
