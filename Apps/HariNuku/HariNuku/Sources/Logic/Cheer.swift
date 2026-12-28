import Foundation

/// 評価のお願いを出してよい場面か。元気に過ごしている夜がたまった人にだけ、版ごとに1回。
enum Cheer {
    static let key = "cheer.version"

    static func isGoodMoment(nights: [NightFact], hasUrgent: Bool, askedVersion: String?, version: String) -> Bool {
        guard askedVersion != version, !hasUrgent, nights.count >= 4 else { return false }
        guard let last = nights.max(by: { $0.night < $1.night }) else { return false }
        return !last.wobbly && !last.chilly && last.poop == .normal
    }
}
