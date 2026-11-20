import SwiftUI
import UIKit

/// 色。にんじんのオレンジと牧草の緑、地はクリーム。ダークモードはこげ茶。
enum Tone {
    static let carrot = Color(lightHex: 0xE07A2E, darkHex: 0xF29A55)
    static let hay = Color(lightHex: 0x7A9A3A, darkHex: 0xA3C466)
    static let cream = Color(lightHex: 0xFBF5EC, darkHex: 0x1A1613)
    static let card = Color(lightHex: 0xFFFFFF, darkHex: 0x2A241F)
    static let cocoa = Color(lightHex: 0x4A3A2E, darkHex: 0xEFE3D6)
    static let honey = Color(lightHex: 0xD9A21B, darkHex: 0xF2C350)
    static let berry = Color(lightHex: 0xC93A4B, darkHex: 0xF07384)
    static let sky = Color(lightHex: 0x4C8DB5, darkHex: 0x7DB6DA)

    static func of(_ level: Signal.Level) -> Color {
        switch level {
        case .info: sky
        case .watch: honey
        case .hurry: berry
        }
    }

    static func symbol(_ level: Signal.Level) -> String {
        switch level {
        case .info: "info.circle.fill"
        case .watch: "exclamationmark.circle.fill"
        case .hurry: "exclamationmark.triangle.fill"
        }
    }
}

extension Color {
    init(lightHex: UInt32, darkHex: UInt32) {
        self.init(uiColor: UIColor { t in
            let hex = t.userInterfaceStyle == .dark ? darkHex : lightHex
            return UIColor(
                red: CGFloat(hex >> 16 & 0xFF) / 255,
                green: CGFloat(hex >> 8 & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }
}

/// 白い角丸の箱。
struct Box<Inner: View>: View {
    var heading: String? = nil
    var icon: String? = nil
    @ViewBuilder var inner: Inner

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let heading {
                HStack(spacing: 6) {
                    if let icon { Image(systemName: icon).foregroundStyle(Tone.carrot) }
                    Text(heading).font(.headline).foregroundStyle(Tone.cocoa)
                }
            }
            inner
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Tone.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

/// 気をつけることの1行。
struct SignalRow: View {
    let signal: Signal

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: Tone.symbol(signal.level))
                .foregroundStyle(Tone.of(signal.level))
                .font(.title3)
            VStack(alignment: .leading, spacing: 3) {
                Text(signal.title).font(.subheadline.bold()).foregroundStyle(Tone.cocoa)
                Text(signal.detail).font(.footnote).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Tone.of(signal.level).opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

enum Num {
    static func text(_ v: Double, digits: Int = 1) -> String {
        v.formatted(.number.precision(.fractionLength(0...digits)))
    }

    static func grams(_ v: Double) -> String { "\(text(v, digits: 0))g" }

    static func signedGrams(_ v: Double) -> String { (v > 0 ? "+" : v < 0 ? "−" : "±") + text(abs(v), digits: 0) + "g" }

    /// 入力された文字を数にする（全角数字・「,」もうけつける）。
    static func read(_ s: String) -> Double? {
        let ascii = s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s
        return Double(ascii.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: "."))
    }

    static func ago(_ date: Date, now: Date = Date()) -> String {
        let minutes = Int(now.timeIntervalSince(date) / 60)
        if minutes < 60 { return "\(max(minutes, 0))分前" }
        if minutes < 60 * 24 { return "\(minutes / 60)時間前" }
        return "\(minutes / 60 / 24)日前"
    }
}
