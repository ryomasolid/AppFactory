import Foundation

/// たまごと明かりの計算。
struct Reckon {
    var data: CoopData
    var today = Date()

    struct Advice: Identifiable, Equatable { var id: String; var grave: Bool; var head: String; var body: String }

    /// 産みはじめは6〜7週ごろ。6週（42日）をすぎたメスを数える。生まれた日がわからないメスはおとなとみなす。
    var layers: Int { data.quails.filter { $0.sex == .hen && ($0.hatched.map { $0.days(to: today) >= 42 } ?? true) }.count }

    /// 今日をふくむ直近 n 日のたまご
    func recent(_ n: Int, skip: Int = 0) -> [Egg] { data.eggs.filter { let d = $0.day.days(to: today); return d >= skip && d < skip + n } }

    /// メス1羽が1週間に産んだ数
    var perHen: Double? { layers > 0 ? Double(recent(7).count) / Double(layers) : nil }

    /// 今日か昨日まで、たまごが続いている日数
    var streak: Int {
        let days = Set(data.eggs.map { $0.day.days(to: today) })
        var n = days.contains(0) ? 0 : 1, count = 0
        while days.contains(n) { count += 1; n += 1 }
        return count
    }

    /// きのうまでの3日の平均が、その前の14日の半分より少ない
    var dropped: Bool {
        guard let first = data.eggs.map(\.day).min(), first.days(to: today) >= 14 else { return false }
        let before = Double(recent(14, skip: 4).count) / 14
        return before >= 0.5 && Double(recent(3, skip: 1).count) / 3 < before / 2
    }

    enum LightWord: Equatable { case short, good, long }
    /// 産んでほしいときは 14〜18時間、休ませたいときは 10時間まで
    var light: LightWord {
        let h = Double(data.light.minutes) / 60
        return data.light.wish == .lay ? (h < 14 ? .short : h > 18 ? .long : .good) : (h < 8 ? .short : h > 10 ? .long : .good)
    }

    var advice: [Advice] {
        var out: [Advice] = []
        let near = (0..<2).flatMap { data.notes[today.plus(-$0).key]?.troubles ?? [] }
        let bound = Trouble.allCases.filter { $0.bound && near.contains($0) }
        if !bound.isEmpty { out.append(Advice(id: "bound", grave: true, head: "卵づまりかもしれません", body: "「\(bound.map(\.label).joined(separator: "・"))」の記録があります。小さな鳥は数時間で弱ることがあります。体を温め、すぐに鳥を診られる病院へ連絡してください。")) }
        if near.contains(.breath) { out.append(Advice(id: "breath", grave: true, head: "息が苦しそうです", body: "暑さや呼吸の病気かもしれません。すずしく静かにして、早めに病院へ。")) }
        if near.contains(.noFood) { out.append(Advice(id: "food", grave: true, head: "食べていない子がいます", body: "体が小さいので、1日食べないだけでも弱ります。早めに病院へ相談してください。")) }
        let weak = recent(7).filter(\.shell.weak).count
        if weak >= 2 { out.append(Advice(id: "shell", grave: false, head: "殻の弱いたまごが 7日で\(weak)こ", body: "カルシウムが足りないときに出やすくなります。カキ殻やボレー粉を、いつでも食べられるように。")) }
        if data.light.wish == .lay, dropped { out.append(Advice(id: "drop", grave: false, head: "たまごが急にへりました", body: near.contains(.moult) ? "羽がぬけかわるあいだは、産むのを休むことがあります。" : "明るい時間・寒さ・換羽・おどろいたことがなかったか、見てみましょう。")) }
        if let c = data.clutches.first(where: { $0.born == nil }) {
            let p = Warmth(clutch: c, today: today)
            if let next = p.now { out.append(Advice(id: "hatch", grave: false, head: next.title, body: next.text)) }
        }
        return out
    }
}

/// あたためているたまごの日程。ウズラは17〜18日でふ化する。
struct Warmth {
    var clutch: Clutch
    var today = Date()

    struct Step: Identifiable, Equatable { var id: Int { day }; var day: Int; var title: String; var text: String }
    static let steps = [
        Step(day: 0, title: "あたためはじめ", text: "37.5℃くらいで、1日に数回ころがします。"),
        Step(day: 7, title: "検卵の日", text: "暗い所で下から光をあて、血管が見えるかたしかめます。"),
        Step(day: 15, title: "ころがすのを終わりに", text: "ここからは動かさず、湿度を高めにします。"),
        Step(day: 17, title: "そろそろ生まれます", text: "17〜18日でふ化します。ふたを開けずに見守りましょう。"),
    ]

    var day: Int { clutch.start.days(to: today) }
    var left: Int { max(0, 17 - day) }
    var ratio: Double { min(1, max(0, Double(day) / 18)) }
    var due: Date { clutch.start.plus(17) }
    /// 今日やること。20日をすぎたら、終わりにする案内を出す。
    var now: Step? {
        if day >= 20 { return Step(day: 20, title: "ふ化の予定を すぎました", text: "生まれた数を入れて、記録を終わりにしましょう。") }
        if day == 18 || day == 19 { return Self.steps[3] }
        return Self.steps.dropFirst().first { $0.day == day }
    }
}
