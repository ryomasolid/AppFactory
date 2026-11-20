import Foundation

/// 部屋の温度と、飼っている種類の目安をくらべる。
enum Thermo {
    /// - Parameter species: いま幼虫・蛹がいる種類。
    static func notices(celsius: Double, species: Set<Species>) -> [Notice] {
        guard !species.isEmpty else { return [] }
        var out: [Notice] = []
        let ordered = species.sorted { $0.label < $1.label }
        let hot = ordered.filter { celsius > $0.comfort.upperBound }
        let cold = ordered.filter { celsius < $0.comfort.lowerBound }
        if celsius >= 30 {
            out.append(Notice(weight: .now, headline: "\(Num.one(celsius))℃は危険", body: "幼虫・蛹が弱ります。エアコンで下げるか、涼しい場所へ移してください。"))
        } else if !hot.isEmpty {
            let names = hot.map(\.label).joined(separator: "・")
            let heavy = hot.contains { celsius >= $0.comfort.upperBound + 2 }
            out.append(Notice(weight: heavy ? .now : .check, headline: "\(names)には暑め", body: "目安は\(Num.range(hot[0].comfort))。高いと早く羽化して小さくなりやすくなります。"))
        }
        if !cold.isEmpty {
            let names = cold.map(\.label).joined(separator: "・")
            out.append(Notice(weight: .tip, headline: "\(names)には涼しめ", body: "低めだと成長がゆっくりになります（大きく育つこともあります）。"))
        }
        return out
    }
}

enum Num {
    static func one(_ v: Double) -> String { v.formatted(.number.precision(.fractionLength(0...1))) }

    static func range(_ r: ClosedRange<Double>) -> String { "\(Int(r.lowerBound))〜\(Int(r.upperBound))℃" }

    /// 入力の文字を数に（全角や「,」もうけつける）。
    static func parse(_ s: String) -> Double? {
        let half = s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s
        return Double(half.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: "."))
    }
}
