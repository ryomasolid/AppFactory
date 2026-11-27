import Foundation

/// 拒食の見守り。ボールパイソンは冬や繁殖期に何か月も食べないことがあり、
/// 「食べない日数」より「体重がどれだけ減ったか」で心配の度合いを決める。
struct Fasting: Equatable {
    /// 最後に食べた日（一度も食べていなければ nil）。
    let lastAte: Date?
    /// そのあと何回「食べなかった」か（吐き戻しもふくむ）。
    let misses: Int
    /// 食べなくなってからの日数。
    let days: Int
    /// 食べなくなったころの体重と、いまの体重。
    let startGrams: Double?
    let nowGrams: Double?

    /// 減った割合（0.08 なら 8% 減）。
    var loss: Double? {
        guard let s = startGrams, let n = nowGrams, s > 0 else { return nil }
        return (s - n) / s
    }

    /// 2回つづけて食べなかったら「拒食中」とみなす。
    var isOn: Bool { misses >= 2 }

    static func read(_ tries: [FeedTry], _ masses: [MassPoint], now: Date = Date()) -> Fasting? {
        let sorted = tries.sorted { $0.on < $1.on }
        guard !sorted.isEmpty else { return nil }
        let lastAte = sorted.last { $0.outcome == .ate }?.on
        let after = sorted.filter { lastAte == nil || $0.on > lastAte! }
        let misses = after.count
        let from = lastAte ?? sorted.first!.on
        let ms = masses.sorted { $0.on < $1.on }
        // 食べなくなったころの体重：その日までで最後の記録、なければその後で最初の記録。
        let cutoff: Date = Days.add(1, to: from)
        let before: MassPoint? = ms.last { $0.on < cutoff }
        let later: MassPoint? = ms.first { $0.on >= from }
        let start: Double? = before?.g ?? later?.g
        let latest: Double? = ms.last { $0.on >= from }?.g
        return Fasting(lastAte: lastAte, misses: misses, days: max(Days.between(from, now), 0), startGrams: start, nowGrams: latest)
    }

    var signs: [Sign] {
        guard isOn else { return [] }
        let head = lastAte == nil ? "まだ一度も食べていない（\(misses)回）" : "拒食 \(days)日目（\(misses)回つづけて食べず）"
        if let loss {
            let p = Int((loss * 100).rounded())
            if loss >= 0.15 {
                return [Sign(weight: .act, title: "\(head)・体重 −\(p)%", body: "体重が15%以上減っています。爬虫類を診られる動物病院で相談しましょう。")]
            }
            if loss >= 0.10 {
                return [Sign(weight: .act, title: "\(head)・体重 −\(p)%", body: "1割を超えて減っています。温度（ホット側 30〜33℃）を見直し、病院での相談も考えましょう。")]
            }
            if loss >= 0.05 {
                return [Sign(weight: .watch, title: "\(head)・体重 −\(p)%", body: "少しずつ減っています。週に1回は体重をはかって、1割を超えないか見守りましょう。")]
            }
            return [Sign(weight: .info, title: "\(head)・体重はほぼそのまま", body: "ボールパイソンは冬や繁殖期に食べないことがよくあります。体重が減っていなければ、あわてずに見守りましょう。")]
        }
        return [Sign(weight: days >= 60 ? .watch : .info, title: head, body: "拒食のあいだは体重がいちばんの目安です。週に1回はかっておくと、心配かどうかがわかります。")]
    }
}
