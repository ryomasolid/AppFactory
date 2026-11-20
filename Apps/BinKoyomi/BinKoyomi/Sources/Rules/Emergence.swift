import Foundation

/// 羽化と後食（エサを食べはじめる日）の予測。
enum Emergence {
    /// 蛹になった日から、羽化しそうな日。
    static func eclosionDate(pupaSince: Date, species: Species, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: species.pupaDays, to: pupaSince) ?? pupaSince
    }

    /// 羽化した日から、ゼリーを入れはじめる目安の日。
    static func feedingDate(eclosedOn: Date, species: Species, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: species.feedDays, to: eclosedOn) ?? eclosedOn
    }

    static func days(from now: Date, to target: Date, calendar: Calendar = .current) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: target)).day ?? 0
    }

    static func adultNote(species: Species) -> String {
        switch species {
        case .nokogiri, .miyama:
            "羽化した年は土の中でじっとして、次の夏に活動をはじめます。"
        case .kabuto:
            "国産カブトは羽化から1〜2週間で地上に出てきます。"
        default:
            "羽化してすぐは体がやわらかいので、掘り出さずに待ちましょう。"
        }
    }
}
