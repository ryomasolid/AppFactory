import Foundation
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// 書き出すファイルの中身。写真もふくむ。
struct Backup: Codable {
    struct B: Codable { var id: UUID; var name, plumage: String; var hatched, welcomed: Date?; var addedAt: Date }
    struct N: Codable {
        var bird: UUID; var day: Date; var crest, appetite, dropping: String?; var grams: Double?
        var sang, outing: Bool; var words: String; var photo: Data?
    }
    struct P: Codable { var id, bird: UUID; var at: Date; var cause, harm: String; var lampOn: Bool; var words: String }
    var kind = "tosaka-diary"
    var birds: [B] = []
    var notes: [N] = []
    var panics: [P] = []

    enum Trouble: Error { case otherFile }

    static func pack(_ ctx: ModelContext) throws -> Data {
        var b = Backup()
        b.birds = try ctx.fetch(FetchDescriptor<Bird>()).map { B(id: $0.id, name: $0.name, plumage: $0.plumageRaw, hatched: $0.hatched, welcomed: $0.welcomed, addedAt: $0.addedAt) }
        b.notes = try ctx.fetch(FetchDescriptor<DayNote>()).map {
            N(bird: $0.birdID, day: $0.day, crest: $0.crestRaw, appetite: $0.appetiteRaw, dropping: $0.droppingRaw, grams: $0.grams, sang: $0.sang, outing: $0.outing, words: $0.words, photo: $0.photo)
        }
        b.panics = try ctx.fetch(FetchDescriptor<Panic>()).map { P(id: $0.id, bird: $0.birdID, at: $0.at, cause: $0.causeRaw, harm: $0.harmRaw, lampOn: $0.lampOn, words: $0.words) }
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return try e.encode(b)
    }

    /// おなじ鳥・おなじ日・おなじパニックは置きかえ、ほかは足す。
    static func unpack(_ data: Data, into ctx: ModelContext) throws {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        let b = try d.decode(Backup.self, from: data)
        guard b.kind == "tosaka-diary" else { throw Trouble.otherFile }
        let birds = try ctx.fetch(FetchDescriptor<Bird>())
        for x in b.birds {
            let bird = birds.first { $0.id == x.id } ?? {
                let n = Bird(name: x.name, plumage: .normal)
                n.id = x.id
                ctx.insert(n)
                return n
            }()
            (bird.name, bird.plumageRaw, bird.hatched, bird.welcomed, bird.addedAt) = (x.name, x.plumage, x.hatched, x.welcomed, x.addedAt)
        }
        for x in b.notes {
            let n = ctx.note(for: x.bird, on: x.day)
            (n.crestRaw, n.appetiteRaw, n.droppingRaw, n.grams) = (x.crest, x.appetite, x.dropping, x.grams)
            (n.sang, n.outing, n.words, n.photo) = (x.sang, x.outing, x.words, x.photo)
        }
        let panics = try ctx.fetch(FetchDescriptor<Panic>())
        for x in b.panics where !panics.contains(where: { $0.id == x.id }) {
            let p = Panic(birdID: x.bird, at: x.at, cause: PanicCause(rawValue: x.cause) ?? .unknown, harm: Harm(rawValue: x.harm) ?? .none, lampOn: x.lampOn, words: x.words)
            p.id = x.id
            ctx.insert(p)
        }
        try ctx.save()
    }
}

struct BackupFile: FileDocument {
    static let readableContentTypes = [UTType.json]
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}
