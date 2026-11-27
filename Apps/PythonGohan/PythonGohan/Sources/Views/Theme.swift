import SwiftUI
import UIKit

/// 色：ボールパイソンの模様のこげ茶とキャラメル、地は砂色。
enum Theme {
    static let caramel = Color(hex: 0xA86F22, night: 0xE5B062)
    static let bark = Color(hex: 0x3B2F22, night: 0xEFE6D8)
    static let sand = Color(hex: 0xF5F0E4, night: 0x181612)
    static let card = Color(hex: 0xFFFFFF, night: 0x27231D)
    static let moss = Color(hex: 0x5D7F3A, night: 0x9CC478)
    static let sky = Color(hex: 0x4A7FB8, night: 0x8DB6E4)
    static let honey = Color(hex: 0xC9860F, night: 0xF0B847)
    static let rust = Color(hex: 0xBC4A2C, night: 0xF08B6C)

    static func tone(_ w: Sign.Weight) -> Color {
        switch w {
        case .info: sky
        case .watch: honey
        case .act: rust
        }
    }

    static func tone(_ o: Outcome) -> Color {
        switch o {
        case .ate: moss
        case .refused: .secondary
        case .regurgitated: rust
        }
    }
}

extension Color {
    init(hex: UInt32, night: UInt32) {
        self.init(uiColor: UIColor { t in
            let v = t.userInterfaceStyle == .dark ? night : hex
            return UIColor(red: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: 1)
        })
    }
}

/// 白い角丸の箱。
struct Box<Content: View>: View {
    var title: String?
    var icon: String?
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title {
                HStack(spacing: 8) {
                    if let icon { Image(systemName: icon).foregroundStyle(Theme.caramel) }
                    Text(title).font(.headline).foregroundStyle(Theme.bark)
                }
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct SignRow: View {
    let sign: Sign

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: sign.weight == .act ? "exclamationmark.triangle.fill" : sign.weight == .watch ? "eye.fill" : "info.circle.fill")
                .foregroundStyle(Theme.tone(sign.weight))
                .padding(.top, 1)
            VStack(alignment: .leading, spacing: 3) {
                Text(sign.title).font(.subheadline.bold()).foregroundStyle(Theme.bark)
                Text(sign.body).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Theme.tone(sign.weight).opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

/// 数字の書き方と読みとり。
enum Num {
    static func g(_ v: Double) -> String {
        v >= 1000 ? "\((v / 1000).formatted(.number.precision(.fractionLength(2))))kg" : "\(Int(v.rounded()))g"
    }

    static func c(_ v: Double) -> String { "\(v.formatted(.number.precision(.fractionLength(1))))℃" }

    static func pct(_ r: Double) -> String {
        let v = Int((r * 100).rounded())
        return v > 0 ? "+\(v)%" : "\(v)%"
    }

    static func read(_ s: String) -> Double? {
        let half = s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s
        return Double(half.replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespaces))
    }

    static func date(_ d: Date) -> String { d.formatted(.dateTime.month().day().weekday(.short)) }

    static func until(_ days: Int) -> String {
        switch days {
        case ..<0: "\(-days)日すぎ"
        case 0: "きょう"
        case 1: "あした"
        default: "あと\(days)日"
        }
    }
}

/// いま見ているヘビ（2匹以上のとき上で切りかえる）。
enum Chosen {
    static let key = "chosen.snake"

    static func find(_ all: [Snake], _ id: String) -> Snake? {
        all.first { $0.uid.uuidString == id } ?? all.first
    }
}

struct SnakePicker: View {
    let all: [Snake]
    @Binding var chosen: String

    var body: some View {
        if all.count > 1 {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(all) { s in
                        let on = Chosen.find(all, chosen)?.uid == s.uid
                        Button { chosen = s.uid.uuidString } label: {
                            HStack(spacing: 6) {
                                SnakeAvatar(snake: s, size: 26)
                                Text(s.name).font(.subheadline.weight(on ? .bold : .regular))
                            }
                            .padding(.leading, 4).padding(.trailing, 12).padding(.vertical, 4)
                            .background(on ? Theme.caramel.opacity(0.2) : Theme.card, in: Capsule())
                            .foregroundStyle(Theme.bark)
                        }
                        .accessibilityIdentifier("pick-\(s.name)")
                    }
                }
            }
        }
    }
}
