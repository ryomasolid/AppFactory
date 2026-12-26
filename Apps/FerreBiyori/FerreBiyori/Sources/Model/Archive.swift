import Foundation
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// 書き出しファイル（JSON・写真こみ）。読みこみは id で突き合わせ、同じものは上書きする。
struct Archive: Codable {
    struct Friend: Codable {
        var id: UUID, name: String, coat: String, isMale: Bool, birthday: Date?, welcomed: Date?, portrait: Data?, position: Int
    }
    struct Page: Codable {
        var id: UUID, ferretID: UUID, day: Date, grams: Double?, meal: String?, poop: String?, pee: String?, energy: String?
        var gagging: Bool, playMinutes: Int, memo: String, photo: Data?, fur: String?
    }
    struct Spell: Codable {
        var id: UUID, ferretID: UUID, at: Date, signs: String, hoursSinceMeal: Int?, seconds: Int, note: String
    }
    struct Task: Codable {
        var id: UUID, ferretID: UUID, title: String, symbol: String, everyDays: Int, lastDone: Date?, position: Int
    }

    var format = 1
    var friends: [Friend]
    var pages: [Page]
    var spells: [Spell]
    var tasks: [Task]

    @MainActor
    init(from ctx: ModelContext) throws {
        friends = try ctx.fetch(FetchDescriptor<Ferret>()).map {
            Friend(id: $0.id, name: $0.name, coat: $0.coatRaw, isMale: $0.isMale, birthday: $0.birthday, welcomed: $0.welcomed, portrait: $0.portrait, position: $0.position)
        }
        pages = try ctx.fetch(FetchDescriptor<DiaryPage>()).map {
            Page(id: $0.id, ferretID: $0.ferretID, day: $0.day, grams: $0.grams, meal: $0.mealRaw, poop: $0.poopRaw, pee: $0.peeRaw, energy: $0.energyRaw,
                 gagging: $0.gagging, playMinutes: $0.playMinutes, memo: $0.memo, photo: $0.photo, fur: $0.furRaw)
        }
        spells = try ctx.fetch(FetchDescriptor<Wobble>()).map {
            Spell(id: $0.id, ferretID: $0.ferretID, at: $0.at, signs: $0.signsRaw, hoursSinceMeal: $0.hoursSinceMeal, seconds: $0.seconds, note: $0.note)
        }
        tasks = try ctx.fetch(FetchDescriptor<Chore>()).map {
            Task(id: $0.id, ferretID: $0.ferretID, title: $0.title, symbol: $0.symbol, everyDays: $0.everyDays, lastDone: $0.lastDone, position: $0.position)
        }
    }

    func encoded() throws -> Data {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return try e.encode(self)
    }

    static func decoded(_ data: Data) throws -> Archive {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return try d.decode(Archive.self, from: data)
    }

    @MainActor
    func merge(into ctx: ModelContext) throws {
        let ferrets = Dictionary(try ctx.fetch(FetchDescriptor<Ferret>()).map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        for f in friends {
            let t = ferrets[f.id] ?? { let n = Ferret(name: f.name); n.id = f.id; ctx.insert(n); return n }()
            t.name = f.name; t.coatRaw = f.coat; t.isMale = f.isMale; t.birthday = f.birthday; t.welcomed = f.welcomed; t.portrait = f.portrait; t.position = f.position
        }
        for p in pages {
            // id ではなく「その子のその日」で合わせる（1日1ページを守る）。
            let t = ctx.page(for: p.ferretID, on: p.day)
            t.grams = p.grams; t.mealRaw = p.meal; t.poopRaw = p.poop; t.peeRaw = p.pee; t.energyRaw = p.energy
            t.gagging = p.gagging; t.playMinutes = p.playMinutes; t.memo = p.memo; t.photo = p.photo; t.furRaw = p.fur
        }
        let known = Set(try ctx.fetch(FetchDescriptor<Wobble>()).map(\.id))
        for s in spells where !known.contains(s.id) {
            let w = Wobble(ferretID: s.ferretID, at: s.at, signs: [], hoursSinceMeal: s.hoursSinceMeal, seconds: s.seconds, note: s.note)
            w.id = s.id
            w.signsRaw = s.signs
            ctx.insert(w)
        }
        let chores = Dictionary(try ctx.fetch(FetchDescriptor<Chore>()).map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        for c in tasks {
            let t = chores[c.id] ?? { let n = Chore(ferretID: c.ferretID, title: c.title, symbol: c.symbol, everyDays: c.everyDays, position: c.position); n.id = c.id; ctx.insert(n); return n }()
            t.title = c.title; t.symbol = c.symbol; t.everyDays = c.everyDays; t.lastDone = c.lastDone; t.position = c.position
        }
        try ctx.save()
    }
}

struct ArchiveFile: FileDocument {
    static let readableContentTypes = [UTType.json]
    var data: Data

    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}
