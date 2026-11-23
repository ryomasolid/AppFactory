import SwiftUI
import UIKit

/// 色：どんぐりの茶色とクリーム。温度はつめたい青〜あつい赤。
enum Palette {
    static let acorn = Color(light: 0xA0643C, dark: 0xE0A877)
    static let cream = Color(light: 0xFAF5EC, dark: 0x1A1714)
    static let panel = Color(light: 0xFFFFFF, dark: 0x2A2521)
    static let ink = Color(light: 0x40342B, dark: 0xF1E9E0)
    static let frost = Color(light: 0x3E7FC1, dark: 0x86B8EA)
    static let leaf = Color(light: 0x5A9A4E, dark: 0x93CF86)
    static let amber = Color(light: 0xCC8414, dark: 0xF2B650)
    static let ember = Color(light: 0xC8432F, dark: 0xF2836F)

    static func of(_ level: Notice.Level) -> Color {
        switch level {
        case .hint: frost
        case .caution: amber
        case .urgent: ember
        }
    }

    static func of(_ band: TempBand) -> Color {
        switch band {
        case .torpor: frost
        case .cool: Color(light: 0x5FA0C8, dark: 0x9CCBE6)
        case .good: leaf
        case .warm: amber
        case .heat: ember
        }
    }
}

extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        })
    }
}

/// 白いカード。
struct Panel<Body: View>: View {
    var title: String?
    var symbol: String?
    @ViewBuilder var inside: () -> Body

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title {
                Label {
                    Text(title).font(.headline).foregroundStyle(Palette.ink)
                } icon: {
                    if let symbol { Image(systemName: symbol).foregroundStyle(Palette.acorn) }
                }
            }
            inside()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.panel, in: .rect(cornerRadius: 20))
    }
}

struct NoticeRow: View {
    let notice: Notice

    private var symbol: String {
        switch notice.level {
        case .urgent: "exclamationmark.triangle.fill"
        case .caution: "exclamationmark.circle.fill"
        case .hint: "lightbulb.fill"
        }
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: symbol).foregroundStyle(Palette.of(notice.level))
            VStack(alignment: .leading, spacing: 4) {
                Text(notice.headline).font(.subheadline.weight(.semibold)).foregroundStyle(Palette.ink)
                Text(notice.detail).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Palette.of(notice.level).opacity(0.13), in: .rect(cornerRadius: 14))
    }
}

/// 数字の表示と入力の読みとり。
enum Fmt {
    static func c(_ v: Double) -> String { "\(v.formatted(.number.precision(.fractionLength(1))))℃" }
    static func g(_ v: Double) -> String { "\(v.formatted(.number.precision(.fractionLength(0...1))))g" }

    static func ago(_ hours: Double) -> String {
        switch hours {
        case ..<1: "\(max(Int(hours * 60), 0))分"
        case ..<36: "\(Int(hours))時間"
        default: "\(Int(hours / 24))日"
        }
    }

    /// 全角やカンマが混じっても数として読む。
    static func parse(_ text: String) -> Double? {
        let half = text.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? text
        return Double(half.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespacesAndNewlines))
    }

    static func day(_ d: Date) -> String { d.formatted(.dateTime.month().day().weekday(.short)) }
}
