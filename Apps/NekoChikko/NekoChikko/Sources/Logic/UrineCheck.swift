import Foundation

/// おしっこの見守り。下部尿路の病気（膀胱炎・尿石・尿道閉塞）と、腎臓病などの多尿。
enum UrineCheck {
    /// これだけ出ていなければ急ぐ（時間）。
    static let noPeeHours = 24.0

    static func flags(_ marks: [VisitMark], usual: Usual?, sex: CatSex, now: Date, calendar: Calendar = .current) -> [Flag] {
        let pees = marks.filter(\.deposit.isPee).sorted { $0.at < $1.at }
        guard let last = pees.last else { return [] }
        let dayAgo = now.addingTimeInterval(-24 * 3600)
        let recent = pees.filter { $0.at >= dayAgo }
        let recentAll = marks.filter { $0.at >= dayAgo }
        var out: [Flag] = []

        if recentAll.contains(where: \.blood) {
            out.append(Flag(urgency: .vet, title: "おしっこに血がまじっている", advice: "膀胱炎や尿石のサインです。早めに動物病院へ。"))
        }
        if recentAll.contains(where: \.straining) {
            if sex == .male {
                out.append(Flag(urgency: .vet, title: "力んでも出ない（オス）", advice: "オスは尿道がつまりやすく、出ないまま半日〜1日で命にかかわります。すぐ動物病院へ。"))
            } else {
                out.append(Flag(urgency: .watch, title: "何度も力んでいる", advice: "膀胱炎のことがあります。出ない状態が続くならすぐ病院へ。"))
            }
        }
        let hours = now.timeIntervalSince(last.at) / 3600
        if hours >= noPeeHours {
            out.append(Flag(urgency: .vet, title: "\(Int(hours))時間おしっこが出ていない", advice: "トイレを見落としていないか確かめて、出ていなければすぐ動物病院へ。"))
        }

        let smallShare = recent.isEmpty ? 0 : Double(recent.filter { $0.deposit == .peeSmall }.count) / Double(recent.count)
        let manyLimit = usual.map { $0.peesPerDay * 1.5 + 2 } ?? 8
        if Double(recent.count) >= manyLimit, smallShare >= 0.5 {
            out.append(Flag(urgency: .watch, title: "少しずつ何度も（24時間で\(recent.count)回）", advice: "少量の頻尿は膀胱炎・尿石のサインです。血や力みがないかも見てください。"))
        }

        if let usual, usual.volumePerDay > 0 {
            let today = calendar.startOfDay(for: now)
            let lastThree = (1...3).compactMap { calendar.date(byAdding: .day, value: -$0, to: today) }
            let volumes = lastThree.map { day in
                pees.filter { calendar.isDate($0.at, inSameDayAs: day) }.reduce(0) { $0 + $1.deposit.volume }
            }
            if volumes.allSatisfy({ Double($0) >= usual.volumePerDay * 1.5 }) {
                out.append(Flag(urgency: .watch, title: "おしっこが多い日が3日続く", advice: "たくさん飲んでたくさん出るのは、腎臓病・糖尿病・甲状腺の病気のサインのことも。血液検査をおすすめします。"))
            }
        }

        if recentAll.contains(where: \.outside) {
            out.append(Flag(urgency: .fyi, title: "トイレ以外でした", advice: "膀胱炎で痛いと、トイレをいやがることがあります。砂やトイレの汚れも見直してみましょう。"))
        }
        return out.sorted { $0.urgency > $1.urgency }
    }

    /// 最後のおしっこからの時間。
    static func hoursSinceLast(_ marks: [VisitMark], now: Date) -> Double? {
        marks.filter(\.deposit.isPee).map(\.at).max().map { now.timeIntervalSince($0) / 3600 }
    }
}
