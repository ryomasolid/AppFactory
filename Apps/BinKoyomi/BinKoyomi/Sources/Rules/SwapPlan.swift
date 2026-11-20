import Foundation

/// ビン（エサ）交換の間隔と、次に替える日。
enum SwapPlan {
    /// 交換の間隔（日）。替えない時期は nil。
    static func intervalDays(stage: Stage, medium: Medium, species: Species) -> Int? {
        guard stage.isFeedingLarva else { return nil }
        let early = stage != .l3
        switch medium {
        case .fungus:
            return early ? 60 : 90
        case .mat:
            if early { return 60 }
            if species.bigRhino { return 30 }
            return species.family == .rhino ? 45 : 60
        case .wood:
            return 90
        }
    }

    /// 次に替える日まであと何日（0 はきょう、マイナスはすぎた日数）。
    static func daysLeft(lastSwap: Date?, since: Date, interval: Int, now: Date, calendar: Calendar = .current) -> Int {
        let from = calendar.startOfDay(for: lastSwap ?? since)
        let passed = calendar.dateComponents([.day], from: from, to: calendar.startOfDay(for: now)).day ?? 0
        return interval - passed
    }

    /// ふ化からの月数が、その種類のふつうの幼虫期間に近いか（3齢のときだけ）。
    static func nearPupation(stage: Stage, species: Species, hatchedOn: Date, now: Date, calendar: Calendar = .current) -> Bool {
        guard stage == .l3 else { return false }
        let months = calendar.dateComponents([.month], from: hatchedOn, to: now).month ?? 0
        return months >= species.larvaMonths - 1
    }

    /// 次のビンの大きさのおすすめ（cc）。
    static func suggestedSize(stage: Stage, species: Species, gender: Gender) -> Int {
        switch (species.family, stage) {
        case (_, .l1), (_, .l2), (_, .egg): return 800
        case (.rhino, _): return species.bigRhino ? 10000 : 3000
        case (.stag, _): return gender == .male && [.ookuwa, .hirata, .giraffa].contains(species) ? 1400 : 800
        }
    }
}
