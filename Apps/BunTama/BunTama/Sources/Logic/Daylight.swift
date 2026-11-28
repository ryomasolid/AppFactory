import Foundation

/// 明るい時間（部屋を明るくしてから、カバーをかけて暗くするまで）。
/// 文鳥は日が長いと発情しやすいので、12時間までを目安にする。
enum Daylight {
    static let goal = 12.0
    static let long = 13.0

    /// ふだんの時刻（設定・分）。記録がない側はこれで補う。
    struct Plan: Equatable {
        var on: Int = 7 * 60
        var off: Int = 19 * 60
        var hours: Double { Double((off - on + 24 * 60) % (24 * 60)) / 60 }
    }

    enum Level: Equatable { case fine, bitLong, long }

    static func level(_ h: Double) -> Level {
        if h > long { return .long }
        if h > goal { return .bitLong }
        return .fine
    }

    static func label(_ l: Level) -> String {
        switch l {
        case .fine: "ちょうどいい"
        case .bitLong: "少し長め"
        case .long: "長い（発情しやすい）"
        }
    }

    /// 1日の明るい時間。明るくした・暗くしたの両方がない日は nil。
    static func hours(_ e: LightEntry, plan: Plan) -> Double? {
        guard e.on != nil || e.off != nil else { return nil }
        let on = e.on ?? Days.at(minutes: plan.on, on: e.day)
        var off = e.off ?? Days.at(minutes: plan.off, on: e.day)
        if off <= on { off = Days.add(1, to: off) }
        return off.timeIntervalSince(on) / 3600
    }

    /// きょう、いまの時点で明るくなってから何時間か（まだ暗くしていないとき）。
    static func soFar(_ e: LightEntry?, now: Date) -> Double? {
        guard let on = e?.on, e?.off == nil, now > on else { return nil }
        return now.timeIntervalSince(on) / 3600
    }

    /// きのうまでの7日の平均。記録のない日はふだんの時刻で数える。
    static func weekAverage(_ all: [LightEntry], plan: Plan, now: Date) -> Double {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        var sum = 0.0
        for n in 1...7 {
            let d = Days.add(-n, to: today)
            let e = all.first { cal.isDate($0.day, inSameDayAs: d) }
            sum += e.flatMap { hours($0, plan: plan) } ?? plan.hours
        }
        return sum / 7
    }

    /// 7日のうち、明るい時間が13時間をこえた日の数（記録のある日だけ）。
    static func longDays(_ all: [LightEntry], plan: Plan, now: Date) -> Int {
        let today = Calendar.current.startOfDay(for: now)
        return all.filter { (1...7).contains(Days.between($0.day, today)) }
            .compactMap { hours($0, plan: plan) }
            .filter { $0 > long }.count
    }

    static func text(_ h: Double) -> String {
        let m = Int((h * 60).rounded())
        return m % 60 == 0 ? "\(m / 60)時間" : "\(m / 60)時間\(m % 60)分"
    }
}
