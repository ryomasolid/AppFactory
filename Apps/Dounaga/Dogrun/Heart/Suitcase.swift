import Foundation
import SwiftData
import UIKit

/// 機種変更のときに持ち出す、ひとまとめのファイル。
struct Suitcase: Codable {
    var app = "dounaga"
    var pups: [Dog]

    struct Dog: Codable {
        var uid: UUID, name: String, coat: Coat, born: Date?, ideal: Double?, face: Data?, home: [String]
        var pages: [Leaf], rests: [Calm]
    }
    struct Leaf: Codable { var stamp: Int, gait: Gait?, signs: [Sign], walk: Int, hops: Int, kilos: Double?, words: String, photo: Data? }
    struct Calm: Codable { var start: Int, days: Int, ended: Int? }

    @MainActor static func pack(_ ctx: ModelContext) throws -> Data {
        let all = try ctx.fetch(FetchDescriptor<Pup>(sortBy: [SortDescriptor(\.order)]))
        return try JSONEncoder().encode(Suitcase(pups: all.map { p in
            Dog(uid: p.uid, name: p.name, coat: p.coat, born: p.born, ideal: p.ideal, face: p.face, home: p.home,
                pages: p.pages.map { Leaf(stamp: $0.stamp, gait: $0.gait, signs: $0.signs, walk: $0.walk, hops: $0.hops, kilos: $0.kilos, words: $0.words, photo: $0.photo) },
                rests: p.rests.map { Calm(start: $0.start, days: $0.days, ended: $0.ended) })
        }))
    }

    /// 同じ子は中身を入れかえ、ほかの子はそのまま残す。
    @MainActor static func open(_ data: Data, into ctx: ModelContext) throws {
        let box = try JSONDecoder().decode(Suitcase.self, from: data)
        guard box.app == "dounaga" else { throw CocoaError(.fileReadCorruptFile) }
        let now = try ctx.fetch(FetchDescriptor<Pup>())
        for (n, d) in box.pups.enumerated() {
            let old = now.first { $0.uid == d.uid }
            let p = old ?? Pup(uid: d.uid, name: d.name, order: now.count + n)
            if old == nil { ctx.insert(p) }
            (p.name, p.coat, p.born, p.ideal, p.face, p.home) = (d.name, d.coat, d.born, d.ideal, d.face, d.home)
            for x in Array(p.pages) { ctx.delete(x) }
            for x in Array(p.rests) { ctx.delete(x) }
            p.pages = d.pages.map { Page(stamp: $0.stamp, gait: $0.gait, signs: $0.signs, walk: $0.walk, hops: $0.hops, kilos: $0.kilos, words: $0.words, photo: $0.photo) }
            p.rests = d.rests.map { Rest(start: $0.start, days: $0.days, ended: $0.ended) }
        }
        try ctx.save()
    }

    /// 写真は長い辺 1400 に縮めて持つ。
    static func shrink(_ data: Data) -> Data? {
        guard let img = UIImage(data: data), img.size.width > 0 else { return nil }
        let k = min(1, 1400 / max(img.size.width, img.size.height))
        let size = CGSize(width: img.size.width * k, height: img.size.height * k)
        let f = UIGraphicsImageRendererFormat(); f.scale = 1
        return UIGraphicsImageRenderer(size: size, format: f).jpegData(withCompressionQuality: 0.82) { _ in img.draw(in: CGRect(origin: .zero, size: size)) }
    }
}
