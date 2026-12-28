import SwiftUI

/// アプリ共通の見た目・整形ヘルパー。
enum Theme {
    /// 円の整形（3 桁区切り＋「円」）。
    static func yen(_ value: Int) -> String {
        let formatted = Self.decimal(abs(value))
        return value < 0 ? "-\(formatted)円" : "\(formatted)円"
    }

    /// 3 桁区切りの数値文字列。
    static func decimal(_ value: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        return f.string(from: NSNumber(value: value)) ?? "\(value)"
    }
}

/// カード状の背景 modifier。
private struct CardBackground: ViewModifier {
    var padding: CGFloat = 18
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

extension Binding where Value == Int {
    /// 0 のときは空欄として見せる。0 が入ったままだと、その手前に打った数字が10倍になってしまう。
    var blankWhenZero: Binding<Int?> {
        Binding<Int?>(
            get: { wrappedValue == 0 ? nil : wrappedValue },
            set: { wrappedValue = Swift.max(0, $0 ?? 0) }
        )
    }
}

extension View {
    func cardStyle(padding: CGFloat = 18) -> some View {
        modifier(CardBackground(padding: padding))
    }
}
