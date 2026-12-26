import Foundation

/// `-demoCage` でだけ使う見本。
enum Demo {
    private static let args = ProcessInfo.processInfo.arguments
    static let on = args.contains("-demoCage")
    static let pale = args.contains("-pale")
    static var tab: String { UserDefaults.standard.string(forKey: "open") ?? "today" }

    @MainActor static func binder() -> Binder {
        let today = DayKey.of(Date())
        func born(_ months: Int) -> Date { Calendar.current.date(byAdding: .month, value: -months, to: Date())! }
        let a = Degu(name: "まめ", coat: .agouti, born: born(28)), b = Degu(name: "そら", coat: .blue, born: born(22)), c = Degu(name: "くり", coat: .sand, born: born(16))
        let words = ["3匹でだんごになって寝てた", "まめが「ピロピロ」と歌った", "回し車のとりあい", "そらが手のひらでお昼寝", "砂場でくるんくるん", "くりが新しい枝に夢中", "名前をよんだら走ってきた", "へやんぽで大さわぎ"]
        let treats = [["オオバコ"], [], ["乾燥ハーブ"], ["小松菜"], [], ["かじり木"], ["たんぽぽの葉"]]
        let leaves = (0..<60).filter { $0 % 8 != 6 }.map { n -> Leaf in
            var l = Leaf(key: DayKey.shift(today, -n), words: words[n % 8], waterML: 58 + n * 7 % 13, treats: treats[n % 7])
            for (i, d) in [a, b, c].enumerated() {
                var k = Check(mood: (n + i) % 5 == 0 ? .usual : .lively)
                if n % 4 == 0 {
                    k.tooth = (n + i * 4) % 12 == 0 ? .deep : .orange
                    k.grams = [236, 221, 204][i] - n / 6 + (n + i) % 3
                }
                if pale, i == 1, n == 0 { k.tooth = .cream; k.grams = 206 }
                l.checks[d.id] = k
            }
            return l
        }
        return .sample([a, b, c], leaves)
    }
}
