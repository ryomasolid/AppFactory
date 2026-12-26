import Foundation
import SwiftUI

/// 1日1ファイルのとじこみ帳。
///
///     degurashi/family.json          デグーたち
///     degurashi/days/2026-12-27.json その日の1枚
///     degurashi/photos/*.jpg
@MainActor
final class Binder: ObservableObject {
    @Published private(set) var degus: [Degu] = []
    @Published private(set) var leaves: [String: Leaf] = [:]
    @Published var problem: String?
    private let root: URL?
    private let fm = FileManager.default

    /// root が nil なら、何も書かない（見本）。
    init(root: URL?) {
        self.root = root
        guard let root else { return }
        do {
            for name in ["days", "photos"] { try fm.createDirectory(at: root.appending(path: name), withIntermediateDirectories: true) }
            let family = root.appending(path: "family.json")
            if fm.fileExists(atPath: family.path) { degus = try JSONDecoder().decode([Degu].self, from: Data(contentsOf: family)) }
            for url in try fm.contentsOfDirectory(at: root.appending(path: "days"), includingPropertiesForKeys: nil) where url.pathExtension == "json" {
                // こわれた1日があっても、ほかの日は読む。ファイルには触らない。
                if let l = try? JSONDecoder().decode(Leaf.self, from: Data(contentsOf: url)) { leaves[l.key] = l } else { problem = "読めない日の記録がありました：\(url.lastPathComponent)" }
            }
        } catch { problem = "記録を開けませんでした。iPhone を再起動してもう一度お試しください。" }
    }

    static func sample(_ degus: [Degu], _ leaves: [Leaf]) -> Binder {
        let b = Binder(root: nil)
        b.degus = degus
        b.leaves = Dictionary(uniqueKeysWithValues: leaves.map { ($0.key, $0) })
        return b
    }

    var sorted: [Leaf] { leaves.values.sorted { $0.key > $1.key } }
    func leaf(_ key: String) -> Leaf { leaves[key] ?? Leaf(key: key) }

    /// その日を書きかえる。空になったらファイルごと消す。
    func write(_ key: String, _ edit: (inout Leaf) -> Void) {
        var l = leaf(key)
        let oldPhoto = l.photo
        edit(&l)
        l.checks = l.checks.filter { !$0.value.isBlank }
        if l.isBlank {
            leaves[key] = nil
            if let u = dayURL(key) { try? fm.removeItem(at: u) }
        } else {
            leaves[key] = l
            store(l, at: dayURL(key))
        }
        if let oldPhoto, oldPhoto != l.photo, let u = photoURL(oldPhoto) { try? fm.removeItem(at: u) }
    }

    func keep(photo data: Data) -> String? {
        let name = UUID().uuidString + ".jpg"
        guard let u = photoURL(name) else { return nil }
        do { try data.write(to: u, options: .atomic); return name } catch { problem = "写真を保存できませんでした。空き容量を確かめてください。"; return nil }
    }

    func save(_ degu: Degu) {
        if let n = degus.firstIndex(where: { $0.id == degu.id }) { degus[n] = degu } else { degus.append(degu) }
        store(degus, at: root?.appending(path: "family.json"))
    }

    /// その子のチェックだけを消す。ひとことや写真はみんなのものなので残す。最後の1匹なら全部消す。
    func remove(_ degu: Degu) {
        let last = degus.count == 1
        degus.removeAll { $0.id == degu.id }
        store(degus, at: root?.appending(path: "family.json"))
        for key in leaves.keys { write(key) { l in if last { l = Leaf(key: key) } else { l.checks[degu.id] = nil } } }
    }

    func photoURL(_ name: String) -> URL? { root?.appending(path: "photos").appending(path: name) }
    private func dayURL(_ key: String) -> URL? { root?.appending(path: "days").appending(path: key + ".json") }

    private func store<T: Encodable>(_ value: T, at url: URL?) {
        guard let url else { return }
        do { try JSONEncoder().encode(value).write(to: url, options: .atomic) } catch { problem = "保存できませんでした。空き容量を確かめてください。" }
    }

    // MARK: ひっこし

    private struct Box: Codable { var title: String; var degus: [Degu]; var leaves: [Leaf]; var photos: [String: Data] }

    func pack() throws -> Data {
        let photos = leaves.values.compactMap(\.photo).reduce(into: [String: Data]()) { r, n in r[n] = photoURL(n).flatMap { try? Data(contentsOf: $0) } }
        return try JSONEncoder().encode(Box(title: "degurashi", degus: degus, leaves: sorted, photos: photos))
    }

    func unpack(_ data: Data) throws {
        let box = try JSONDecoder().decode(Box.self, from: data)
        guard box.title == "degurashi", box.leaves.allSatisfy({ DayKey.date($0.key) != nil }) else { throw CocoaError(.fileReadCorruptFile) }
        var names: [String: String] = [:]
        for (old, body) in box.photos { names[old] = keep(photo: body) }
        box.degus.forEach(save)
        for l in box.leaves { write(l.key) { mine in mine = l; mine.photo = l.photo.flatMap { names[$0] } } }
    }
}
