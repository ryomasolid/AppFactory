import SwiftUI
import UIKit

/// 色。木の皮の茶色と、菌糸の白、葉の緑。ダークモードは夜の森の色。
enum Palette {
    static let bark = Color(day: 0x7A4E2D, night: 0xD9A877)
    static let leaf = Color(day: 0x4F7D3A, night: 0x93C47D)
    static let floor = Color(day: 0xF3EEE6, night: 0x14120F)
    static let sheet = Color(day: 0xFFFDF9, night: 0x24201B)
    static let soil = Color(day: 0x3B2A1E, night: 0xEDE3D6)
    static let amber = Color(day: 0xCF8A12, night: 0xF0B34A)
    static let red = Color(day: 0xB8402F, night: 0xF0806B)
    static let blue = Color(day: 0x3F7FA6, night: 0x7CB5D8)

    static func of(_ w: Notice.Weight) -> Color {
        switch w {
        case .tip: blue
        case .check: amber
        case .now: red
        }
    }

    static func stage(_ s: Stage) -> Color {
        switch s {
        case .egg, .l1, .l2, .l3: leaf
        case .prepupa, .pupa: amber
        case .adult: bark
        case .gone: .secondary
        }
    }
}

extension Color {
    init(day: UInt32, night: UInt32) {
        self.init(uiColor: UIColor { trait in
            let c = trait.userInterfaceStyle == .dark ? night : day
            return UIColor(red: CGFloat((c >> 16) & 0xFF) / 255, green: CGFloat((c >> 8) & 0xFF) / 255, blue: CGFloat(c & 0xFF) / 255, alpha: 1)
        })
    }
}

/// 角丸のカード。
struct Card<Body: View>: View {
    var title: String?
    var systemImage: String?
    @ViewBuilder var body_: Body

    init(_ title: String? = nil, systemImage: String? = nil, @ViewBuilder content: () -> Body) {
        self.title = title
        self.systemImage = systemImage
        self.body_ = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title {
                HStack(spacing: 6) {
                    if let systemImage { Image(systemName: systemImage).foregroundStyle(Palette.bark) }
                    Text(title).font(.headline).foregroundStyle(Palette.soil)
                }
            }
            body_
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.sheet, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct NoticeLine: View {
    let notice: Notice

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: notice.weight == .now ? "exclamationmark.octagon.fill" : notice.weight == .check ? "exclamationmark.circle.fill" : "lightbulb.fill")
                .foregroundStyle(Palette.of(notice.weight))
            VStack(alignment: .leading, spacing: 2) {
                Text(notice.headline).font(.subheadline.bold()).foregroundStyle(Palette.soil)
                Text(notice.body).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Palette.of(notice.weight).opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// 「あと3日」「きょう」「5日すぎ」の札。
struct DueBadge: View {
    let days: Int

    var body: some View {
        Text(text)
            .font(.caption.bold().monospacedDigit())
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(color.opacity(0.16), in: Capsule())
            .foregroundStyle(color)
    }

    private var text: String {
        if days < 0 { return "\(-days)日すぎ" }
        if days == 0 { return "きょう" }
        return "あと\(days)日"
    }

    private var color: Color {
        days < 0 ? Palette.red : days <= 7 ? Palette.amber : Palette.leaf
    }
}

enum Dates {
    static func short(_ d: Date) -> String { d.formatted(.dateTime.month().day()) }
    static func full(_ d: Date) -> String { d.formatted(.dateTime.year().month().day()) }

    static func months(from: Date, to: Date = Date()) -> Int {
        max(Calendar.current.dateComponents([.month], from: from, to: to).month ?? 0, 0)
    }
}
