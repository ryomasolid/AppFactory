import Foundation

/// うんちと嘔吐の見守り。
enum BellyCheck {
    static func stoolFlags(_ marks: [VisitMark], now: Date) -> [Flag] {
        let poops = marks.filter { !$0.deposit.isPee }.sorted { $0.at < $1.at }
        guard let last = poops.last else { return [] }
        var out: [Flag] = []
        let dayAgo = now.addingTimeInterval(-24 * 3600)
        let recent = poops.filter { $0.at >= dayAgo }
        if recent.contains(where: \.blood) {
            out.append(Flag(urgency: .vet, title: "うんちに血がまじっている", advice: "続くとき・元気がないときは動物病院へ。"))
        }
        if recent.filter({ $0.deposit == .poopRunny }).count >= 2 {
            out.append(Flag(urgency: .watch, title: "下痢が続いている", advice: "水をよく飲めているか見てください。子猫・シニアは脱水になりやすいので早めに病院へ。"))
        }
        let days = now.timeIntervalSince(last.at) / 86400
        if days >= 3 {
            out.append(Flag(urgency: .watch, title: "\(Int(days))日うんちが出ていない", advice: "便秘かもしれません。水分の多いごはんや、ブラッシングで毛玉対策を。"))
        }
        return out
    }

    static func vomitFlags(_ list: [(at: Date, kind: Vomit)], now: Date) -> [Flag] {
        let day = list.filter { $0.at >= now.addingTimeInterval(-24 * 3600) }
        let week = list.filter { $0.at >= now.addingTimeInterval(-7 * 86400) }
        var out: [Flag] = []
        if day.contains(where: { $0.kind == .blood }) {
            out.append(Flag(urgency: .vet, title: "血のまじった嘔吐", advice: "すぐ動物病院に相談してください。"))
        }
        if day.count >= 3 {
            out.append(Flag(urgency: .vet, title: "1日に\(day.count)回吐いた", advice: "何度も吐くときは、異物や病気のことがあります。動物病院へ。"))
        } else if week.count >= 3 {
            out.append(Flag(urgency: .watch, title: "1週間で\(week.count)回吐いた", advice: "毛玉以外でも続くなら、一度診てもらいましょう。"))
        }
        if out.isEmpty, day.contains(where: { $0.kind == .yellow || $0.kind == .foam }) {
            out.append(Flag(urgency: .fyi, title: "空腹のときの嘔吐かも", advice: "黄色い液や泡は、おなかが空きすぎたときにも出ます。ごはんの回数を分けてみましょう。"))
        }
        return out
    }
}
