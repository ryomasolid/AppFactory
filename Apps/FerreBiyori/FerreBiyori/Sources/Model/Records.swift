import Foundation
import SwiftData

// 記録は「どの子か」を ferretID だけで持つ（リレーションは使わない）。
// 1日1ページの日記 `DiaryPage` と、いつ起きるかわからない `Wobble`（ふらつき）を分けている。

@Model
final class Ferret {
    var id: UUID = UUID()
    var name: String = ""
    var coatRaw: String = Coat.sable.rawValue
    var isMale: Bool = true
    var birthday: Date?
    var welcomed: Date?
    @Attribute(.externalStorage) var portrait: Data?
    var position: Int = 0

    init(name: String, coat: Coat = .sable, isMale: Bool = true, position: Int = 0) {
        self.name = name
        self.coatRaw = coat.rawValue
        self.isMale = isMale
        self.position = position
    }

    var coat: Coat { Coat(rawValue: coatRaw) ?? .sable }
}

/// 日記の1ページ（1匹につき1日1枚）。
@Model
final class DiaryPage {
    var id: UUID = UUID()
    var ferretID: UUID = UUID()
    /// その日の 0:00。
    var day: Date = Date()
    var grams: Double?
    var mealRaw: String?
    var poopRaw: String?
    var peeRaw: String?
    var energyRaw: String?
    /// 吐いた・口をしきりにかく。
    var gagging: Bool = false
    /// 部屋で遊んだ分数。
    var playMinutes: Int = 0
    var memo: String = ""
    @Attribute(.externalStorage) var photo: Data?
    /// 毛の地図。"tail:2,rump:1" の形。調べていない日は nil、調べて異常なしは ""。
    var furRaw: String?

    init(ferretID: UUID, day: Date) {
        self.ferretID = ferretID
        self.day = Calendar.current.startOfDay(for: day)
    }

    var meal: Meal? { get { mealRaw.flatMap(Meal.init) } set { mealRaw = newValue?.rawValue } }
    var poop: Poop? { get { poopRaw.flatMap(Poop.init) } set { poopRaw = newValue?.rawValue } }
    var pee: Pee? { get { peeRaw.flatMap(Pee.init) } set { peeRaw = newValue?.rawValue } }
    var energy: Energy? { get { energyRaw.flatMap(Energy.init) } set { energyRaw = newValue?.rawValue } }
    var fur: FurMap? { get { furRaw.map(FurMap.init(text:)) } set { furRaw = newValue?.text } }

    var isBlank: Bool {
        grams == nil && mealRaw == nil && poopRaw == nil && peeRaw == nil && energyRaw == nil
            && !gagging && playMinutes == 0 && memo.isEmpty && photo == nil && furRaw == nil
    }
}

/// ふらつき・発作の記録。
@Model
final class Wobble {
    var id: UUID = UUID()
    var ferretID: UUID = UUID()
    var at: Date = Date()
    /// `WobbleSign` を "," でつないだもの。
    var signsRaw: String = ""
    var hoursSinceMeal: Int?
    var seconds: Int = 0
    var note: String = ""

    init(ferretID: UUID, at: Date, signs: Set<WobbleSign>, hoursSinceMeal: Int?, seconds: Int, note: String = "") {
        self.ferretID = ferretID
        self.at = at
        self.signsRaw = signs.map(\.rawValue).sorted().joined(separator: ",")
        self.hoursSinceMeal = hoursSinceMeal
        self.seconds = seconds
        self.note = note
    }

    var signs: Set<WobbleSign> { Set(signsRaw.split(separator: ",").compactMap { WobbleSign(rawValue: String($0)) }) }
}

/// くり返すお世話（爪切り・耳そうじ・ワクチンなど）。
@Model
final class Chore {
    var id: UUID = UUID()
    var ferretID: UUID = UUID()
    var title: String = ""
    var symbol: String = "checklist"
    var everyDays: Int = 14
    var lastDone: Date?
    var position: Int = 0

    init(ferretID: UUID, title: String, symbol: String, everyDays: Int, position: Int, lastDone: Date? = nil) {
        self.ferretID = ferretID
        self.title = title
        self.symbol = symbol
        self.everyDays = everyDays
        self.position = position
        self.lastDone = lastDone
    }

    /// つぎの予定日まで何日か。まだ一度もしていなければ nil。
    func daysLeft(from now: Date = Date()) -> Int? {
        lastDone.map { everyDays - $0.dayCount(to: now) }
    }

    /// 迎えたときに入れておく項目。間隔はあとから変えられる。
    static func starters(for id: UUID) -> [Chore] {
        [("爪切り", "scissors", 14), ("耳そうじ", "ear", 30), ("ハンモックの洗濯", "washer.fill", 7),
         ("フィラリア予防", "pills.fill", 30), ("ジステンパー予防", "syringe.fill", 365), ("健康診断", "stethoscope", 180)]
            .enumerated().map { i, c in Chore(ferretID: id, title: c.0, symbol: c.1, everyDays: c.2, position: i) }
    }
}

enum Shelf {
    static let types: [any PersistentModel.Type] = [Ferret.self, DiaryPage.self, Wobble.self, Chore.self]
}

extension ModelContext {
    /// その日のページ。なければ作る。
    func page(for ferretID: UUID, on date: Date) -> DiaryPage {
        let day = Calendar.current.startOfDay(for: date)
        let query = FetchDescriptor<DiaryPage>(predicate: #Predicate { $0.ferretID == ferretID && $0.day == day })
        if let found = try? fetch(query).first { return found }
        let page = DiaryPage(ferretID: ferretID, day: day)
        insert(page)
        return page
    }

    /// 1匹と、その子の記録をまとめて消す。
    func farewell(_ ferret: Ferret) {
        let id = ferret.id
        try? delete(model: DiaryPage.self, where: #Predicate { $0.ferretID == id })
        try? delete(model: Wobble.self, where: #Predicate { $0.ferretID == id })
        try? delete(model: Chore.self, where: #Predicate { $0.ferretID == id })
        delete(ferret)
        try? save()
    }
}
