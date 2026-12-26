import Foundation
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// 機種変更用のファイル。写真も中に入る。
struct Archive: Codable {
    struct Pet: Codable { var uid: UUID, name, morph: String, born: Date?, joined: Date, lampSince: Date?, lampMonths: Int, resting: Bool, days: [Leaf] }
    struct Leaf: Codable { var stamp: Int, hot, cool: Double?, greens, bugs: Int, calcium, poop: Bool, weight: Double?, mood: String?, signs: [String], words: String, photo: Data? }
    var app = "pokadora"
    var pets: [Pet]

    init(_ dragons: [Dragon]) {
        pets = dragons.map { d in
            Pet(uid: d.uid, name: d.name, morph: d.morphRaw, born: d.born, joined: d.joined, lampSince: d.lampSince, lampMonths: d.lampMonths, resting: d.resting, days: d.sorted.map {
                Leaf(stamp: $0.stamp, hot: $0.hot, cool: $0.cool, greens: $0.greens, bugs: $0.bugs, calcium: $0.calcium, poop: $0.poop, weight: $0.weight, mood: $0.moodRaw, signs: $0.signs, words: $0.words, photo: $0.photo)
            })
        }
    }

    struct Foreign: Error {}

    /// 同じ子の同じ日は、ファイルの中身で置きかえる。
    static func restore(_ data: Data, into c: ModelContext) throws {
        let a = try JSONDecoder().decode(Archive.self, from: data)
        guard a.app == "pokadora" else { throw Foreign() }
        let mine = try c.fetch(FetchDescriptor<Dragon>())
        for p in a.pets {
            let d = mine.first { $0.uid == p.uid } ?? { let n = Dragon(uid: p.uid, name: p.name); c.insert(n); return n }()
            (d.name, d.morphRaw, d.born, d.joined, d.lampSince, d.lampMonths, d.resting) = (p.name, p.morph, p.born, p.joined, p.lampSince, p.lampMonths, p.resting)
            for l in p.days {
                let day = d.day(l.stamp) ?? { let n = Day(stamp: l.stamp); c.insert(n); n.dragon = d; return n }()
                (day.hot, day.cool, day.greens, day.bugs, day.calcium, day.poop) = (l.hot, l.cool, l.greens, l.bugs, l.calcium, l.poop)
                (day.weight, day.moodRaw, day.signs, day.words, day.photo) = (l.weight, l.mood, l.signs, l.words, l.photo)
            }
        }
        try c.save()
    }
}

struct ArchiveFile: FileDocument {
    static var readableContentTypes: [UTType] = [.json]
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { .init(regularFileWithContents: data) }
}
