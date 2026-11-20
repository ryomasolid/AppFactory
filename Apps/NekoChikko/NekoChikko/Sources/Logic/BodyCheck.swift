import Foundation

/// 飲水量と体重。
enum BodyCheck {
    /// 体重1kgあたりの1日の飲水量（ml）。
    static func mlPerKg(ml: Double, kg: Double?) -> Double? {
        guard let kg, kg > 0 else { return nil }
        return ml / kg
    }

    /// 直近3日の平均が目安をこえたら注意。
    static func waterFlags(lastDays: [Double], kg: Double?, diet: Diet) -> [Flag] {
        let recent = Array(lastDays.suffix(3))
        guard recent.count == 3, let kg, kg > 0 else { return [] }
        let avg = recent.reduce(0, +) / 3 / kg
        guard avg >= diet.thirstLimit else { return [] }
        return [Flag(urgency: .watch, title: "水をたくさん飲んでいる（\(Int(avg.rounded()))ml/kg）", advice: "\(diet.label)の目安（\(Int(diet.thirstLimit))ml/kg）をこえる日が続いています。多飲は腎臓病・糖尿病・甲状腺機能亢進症のサイン。血液検査をおすすめします。")]
    }

    /// およそ3か月前（60日以上前の、いちばん新しい記録）とくらべた体重の変化（%）。
    static func quarterChange(_ points: [(on: Date, kg: Double)], calendar: Calendar = .current) -> Double? {
        let sorted = points.sorted { $0.on < $1.on }
        guard let last = sorted.last, let limit = calendar.date(byAdding: .day, value: -60, to: last.on),
              let base = sorted.last(where: { $0.on <= limit }), base.kg > 0 else { return nil }
        return (last.kg - base.kg) / base.kg * 100
    }

    static func weightFlags(_ points: [(on: Date, kg: Double)], calendar: Calendar = .current) -> [Flag] {
        guard let pct = quarterChange(points, calendar: calendar) else { return [] }
        if pct <= -10 {
            return [Flag(urgency: .vet, title: "3か月で\(Int((-pct).rounded()))%やせた", advice: "急な体重減少は、腎臓病・甲状腺の病気・口の痛みなどのサイン。動物病院へ。")]
        }
        if pct <= -5 {
            return [Flag(urgency: .watch, title: "3か月で\(Int((-pct).rounded()))%やせた", advice: "ごはんの量が変わっていなければ、次の健康診断で相談しましょう。")]
        }
        return []
    }
}
