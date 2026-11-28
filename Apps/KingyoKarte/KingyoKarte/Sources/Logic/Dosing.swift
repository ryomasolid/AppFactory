import Foundation

/// 塩と薬の量。
enum Dosing {
    /// 水 L に対して濃度 % にする塩の g（1L = 1000g として）。
    static func salt(liters: Double, percent: Double) -> Double { liters * percent * 10 }

    /// 10L あたりの量から、この水の量に入れる薬の量。
    static func medicine(liters: Double, per10L: Double) -> Double { liters / 10 * per10L }

    /// 一度に濃くしないための入れ方。0.5% 以上なら 1日目 0.3%・2日目に残り。
    struct Step: Equatable {
        var day: Int
        var percent: Double
        var addGrams: Double
    }

    static func steps(liters: Double, percent: Double) -> [Step] {
        guard percent > 0 else { return [] }
        if percent <= 0.3 { return [Step(day: 1, percent: percent, addGrams: salt(liters: liters, percent: percent))] }
        let first = salt(liters: liters, percent: 0.3)
        return [Step(day: 1, percent: 0.3, addGrams: first),
                Step(day: 2, percent: percent, addGrams: salt(liters: liters, percent: percent) - first)]
    }

    /// 塩を抜く（もどし）：毎日 share ずつ真水に換えたときの濃さ。
    static func taper(from percent: Double, share: Double = 1.0 / 3, days: Int = 4) -> [Double] {
        (1...days).map { percent * pow(1 - share, Double($0)) }
    }

    static func g(_ v: Double) -> String {
        v < 10 ? "\(v.formatted(.number.precision(.fractionLength(1))))g" : "\(Int(v.rounded()))g"
    }

    static func amount(_ v: Double, _ unit: String) -> String {
        "\(v.formatted(.number.precision(.fractionLength(0...1))))\(unit)"
    }

    static func pct(_ v: Double) -> String { "\(v.formatted(.number.precision(.fractionLength(0...2))))%" }

    static func read(_ s: String) -> Double? {
        let half = s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s
        guard let v = Double(half.trimmingCharacters(in: .whitespaces)), v >= 0 else { return nil }
        return v
    }
}
