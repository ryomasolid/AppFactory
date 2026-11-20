import SwiftUI
import UIKit

/// 色。やわらかいピンクと、砂の色・水の青。ダークモードは夜のグレー。
enum Look {
    static let rose = Color(l: 0xD9667A, d: 0xF29AAA)
    static let sand = Color(l: 0xF6F1EA, d: 0x16151A)
    static let card = Color(l: 0xFFFFFF, d: 0x25242B)
    static let text = Color(l: 0x3D3440, d: 0xEDE8EF)
    static let water = Color(l: 0x3A8CC4, d: 0x7FBDE6)
    static let mint = Color(l: 0x4E9D7B, d: 0x86CDAE)
    static let honey = Color(l: 0xD18B1A, d: 0xF0B552)
    static let alarm = Color(l: 0xC63A3A, d: 0xF07C7C)

    static func of(_ u: Flag.Urgency) -> Color {
        switch u {
        case .fyi: water
        case .watch: honey
        case .vet: alarm
        }
    }
}

extension Color {
    init(l: UInt32, d: UInt32) {
        self.init(uiColor: UIColor { tc in
            let x = tc.userInterfaceStyle == .dark ? d : l
            return UIColor(red: CGFloat((x >> 16) & 0xFF) / 255, green: CGFloat((x >> 8) & 0xFF) / 255, blue: CGFloat(x & 0xFF) / 255, alpha: 1)
        })
    }
}

struct Tile<C: View>: View {
    var label: String?
    var icon: String?
    @ViewBuilder var content: () -> C

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let label {
                HStack(spacing: 6) {
                    if let icon { Image(systemName: icon).foregroundStyle(Look.rose) }
                    Text(label).font(.headline).foregroundStyle(Look.text)
                }
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Look.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct FlagCard: View {
    let flag: Flag

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: flag.urgency == .vet ? "cross.case.fill" : flag.urgency == .watch ? "exclamationmark.circle.fill" : "info.circle.fill")
                .font(.title3)
                .foregroundStyle(Look.of(flag.urgency))
            VStack(alignment: .leading, spacing: 3) {
                Text(flag.title).font(.subheadline.bold()).foregroundStyle(Look.text)
                Text(flag.advice).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Look.of(flag.urgency).opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

enum Fmt {
    static func n(_ v: Double, _ digits: Int = 1) -> String { v.formatted(.number.precision(.fractionLength(0...digits))) }

    static func since(_ hours: Double) -> String {
        if hours < 1 { return "\(max(Int(hours * 60), 0))分" }
        if hours < 48 { return "\(Int(hours))時間" }
        return "\(Int(hours / 24))日"
    }

    static func number(_ s: String) -> Double? {
        let ascii = s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s
        return Double(ascii.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces))
    }
}
