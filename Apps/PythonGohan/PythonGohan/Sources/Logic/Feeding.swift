import Foundation

/// 次のごはんの日と、餌の大きさの目安。
enum Feeding {
    /// 体重からの給餌間隔（日）。小さいうちは早く、大人はあいだをあける。
    static func interval(grams: Double?) -> Int {
        guard let g = grams else { return 7 }
        switch g {
        case ..<150: return 5
        case ..<500: return 7
        case ..<1500: return 10
        default: return 14
        }
    }

    /// 吐き戻したあとは、胃を休ませるために2週間あける。
    static let restAfterRegurgitation = 14

    /// 餌の重さの目安：体重の 10〜15%。
    static func preyRange(grams: Double) -> ClosedRange<Double> {
        (grams * 0.10).rounded()...(grams * 0.15).rounded()
    }

    static func stageHint(preyGrams g: Double) -> String {
        switch g {
        case ..<4: "マウスのピンク"
        case ..<9: "マウスのファジー"
        case ..<17: "マウスのホッパー"
        case ..<32: "マウスのアダルト"
        case ..<60: "マウスのジャンボ・ラットのファジー"
        case ..<120: "ラットのホッパー"
        default: "ラットのアダルト"
        }
    }

    struct Plan: Equatable {
        enum Why: Equatable { case usual, afterRegurgitation, first }
        let due: Date
        let every: Int
        let why: Why
    }

    static func plan(_ tries: [FeedTry], grams: Double?, now: Date = Date()) -> Plan {
        let every = interval(grams: grams)
        guard let last = tries.max(by: { $0.on < $1.on }) else {
            return Plan(due: Calendar.current.startOfDay(for: now), every: every, why: .first)
        }
        if last.outcome == .regurgitated {
            return Plan(due: Days.add(restAfterRegurgitation, to: last.on), every: every, why: .afterRegurgitation)
        }
        return Plan(due: Days.add(every, to: last.on), every: every, why: .usual)
    }

    static func signs(_ tries: [FeedTry], grams: Double?, now: Date = Date()) -> [Sign] {
        var out: [Sign] = []
        let month = tries.filter { $0.outcome == .regurgitated && Days.between($0.on, now) <= 30 }
        if month.count >= 2 {
            out.append(Sign(weight: .act, title: "30日で\(month.count)回 吐き戻した", body: "続く吐き戻しは、温度不足や病気のサインのことがあります。爬虫類を診られる動物病院へ。"))
        } else if let r = month.last, Days.between(r.on, now) <= restAfterRegurgitation {
            out.append(Sign(weight: .watch, title: "吐き戻しから\(Days.between(r.on, now))日", body: "次は2週間あけて、ふだんより小さめの餌で。食べたあと2〜3日は触らないようにしましょう。"))
        }
        if let g = grams, let last = tries.last(where: { $0.outcome == .ate && $0.grams != nil }), let pg = last.grams, g > 0 {
            let ratio = pg / g
            if ratio > 0.2 {
                out.append(Sign(weight: .watch, title: "前回の餌が大きめ（体重の\(Int((ratio * 100).rounded()))%）", body: "体重の10〜15%が目安です。大きすぎる餌は吐き戻しの原因になります。"))
            }
        }
        return out
    }
}
