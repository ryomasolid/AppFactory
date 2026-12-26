import Foundation

/// `-mihon` で起動すると、保存しない見本の記録で開く。
enum Mihon {
    static let args = ProcessInfo.processInfo.arguments
    static let on = args.contains("-mihon")
    static let summer = args.contains("-summer")
    static let bathing = args.contains("-bathing")
    static var page: Int { UserDefaults.standard.integer(forKey: "page") }

    static func book(now: Date = Date()) -> Book {
        let cal = Calendar.current
        func t(_ d: Int, _ h: Int) -> Date {
            cal.date(bySettingHour: h, minute: 10, second: 0, of: cal.date(byAdding: .day, value: -d, to: now)!)!
        }
        let a = Chin(name: "もふこ", fur: .standard, birthday: cal.date(byAdding: .month, value: -31, to: now))
        let b = Chin(name: "きなこ", fur: .beige, birthday: cal.date(byAdding: .month, value: -15, to: now))
        var book = Book(chins: [a, b])
        for d in 0..<45 {
            book.airs.append(Air(at: t(d, 9), celsius: 18.5 + sin(Double(d) / 5) * 1.3, humidity: 44 + cos(Double(d) / 4) * 5))
            book.airs.append(Air(at: t(d, 15), celsius: 20.5 + sin(Double(d) / 5) * 1.5, humidity: 42 + cos(Double(d) / 4) * 5))
        }
        if summer { book.airs.append(Air(at: t(0, 16), celsius: 28, humidity: 68)) }
        for d in stride(from: 0, to: 45, by: 3) { book.baths.append(Bath(chin: a.id, at: t(d + 1, 21), seconds: 420 + d * 11 % 200)) }
        let words = ["砂から出てこない", "ふりむきざまの1枚", "りんごの枝に夢中", "へやんぽでジャンプ新記録", "ハンモックでとけていた", "手からペレットを食べた", "耳がぴこぴこ", "ころんとお昼寝"]
        for d in 0..<16 {
            var m = Moment(chin: a.id, at: t(d * 3 + 1, 20), words: words[d % words.count])
            if d % 2 == 0 { m.grams = 548 - d * 2 + (d % 4) }
            if d == 0, summer { m.signs = [.drool] }
            book.moments.append(m)
        }
        return book
    }
}
