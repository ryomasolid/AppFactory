import Foundation

/// 1・3・6ヶ月の定期代。わからない期間は 0 のままでよい。
struct PassOffers: Codable, Hashable {
    var oneMonth = 0
    var threeMonths = 0
    var sixMonths = 0

    subscript(period: TeikiPeriod) -> Int {
        get {
            switch period {
            case .oneMonth: oneMonth
            case .threeMonths: threeMonths
            case .sixMonths: sixMonths
            }
        }
        set {
            switch period {
            case .oneMonth: oneMonth = newValue
            case .threeMonths: threeMonths = newValue
            case .sixMonths: sixMonths = newValue
            }
        }
    }
}

/// 定期の期間と都度払いを「同じ6ヶ月ぶん」にそろえてくらべる。
/// 6 は 1・3・6 のどれでも割り切れるので、端数の出ない比較になる。
enum PeriodComparison {
    static let spanMonths = 6

    enum Choice: Hashable {
        case pass(TeikiPeriod)
        case payPerRide

        var label: String {
            switch self {
            case .pass(let period): "\(period.label)定期"
            case .payPerRide: "都度払い"
            }
        }
    }

    struct Row: Identifiable, Equatable {
        let choice: Choice
        /// 6ヶ月ぶんの合計（円）。
        let total: Int
        var id: Choice { choice }
        var perMonth: Int { Int((Double(total) / Double(PeriodComparison.spanMonths)).rounded()) }
    }

    /// 安い順。定期代が2つ以上入っていないときは、くらべられないので空。
    static func rows(input: TeikiInput, offers: PassOffers) -> [Row] {
        var rows = TeikiPeriod.allCases.compactMap { period -> Row? in
            let price = offers[period]
            guard price > 0 else { return nil }
            return Row(choice: .pass(period), total: price * (spanMonths / period.months))
        }
        guard rows.count >= 2 else { return [] }
        if input.oneWayFare > 0 {
            let commute = input.oneWayFare * 2 * max(0, input.commuteDaysPerMonth)
            let extras = input.extraTrips.reduce(0) { $0 + $1.monthlyValue }
            rows.append(Row(choice: .payPerRide, total: (commute + extras) * spanMonths))
        }
        // 同じ金額なら、先に払う額が小さい（短い）ほうを上にする。並びは安定させたいので番号も見る。
        return rows.enumerated()
            .sorted { ($0.element.total, $0.offset) < ($1.element.total, $1.offset) }
            .map(\.element)
    }
}
