import Foundation

/// その子の「ふだん」。きのうまでの14日のうち、記録がある日だけで平均する。
struct Usual: Equatable {
    /// 1日のおしっこの回数。
    var peesPerDay: Double
    /// 1日のおしっこの量の点数（小1・中2・大3の合計）。
    var volumePerDay: Double
    /// 平均に使った日数。
    var days: Int

    static let minimumDays = 3

    static func from(_ marks: [VisitMark], now: Date, calendar: Calendar = .current) -> Usual? {
        let today = calendar.startOfDay(for: now)
        guard let from = calendar.date(byAdding: .day, value: -14, to: today) else { return nil }
        let pees = marks.filter { $0.deposit.isPee && $0.at >= from && $0.at < today }
        let byDay = Dictionary(grouping: pees) { calendar.startOfDay(for: $0.at) }
        guard byDay.count >= minimumDays else { return nil }
        let counts = byDay.values.map { Double($0.count) }
        let volumes = byDay.values.map { Double($0.reduce(0) { $0 + $1.deposit.volume }) }
        return Usual(
            peesPerDay: counts.reduce(0, +) / Double(byDay.count),
            volumePerDay: volumes.reduce(0, +) / Double(byDay.count),
            days: byDay.count
        )
    }
}
