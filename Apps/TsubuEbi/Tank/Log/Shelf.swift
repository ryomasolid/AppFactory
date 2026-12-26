import SwiftUI

/// 水そうのたな。水そう1本＝1ファイル、写真は pictures/ に置く。
@MainActor final class Shelf: ObservableObject {
    @Published private(set) var tanks: [Tank] = []
    @Published var trouble = false
    @Published var chosen: UUID? { didSet { if root != nil { UserDefaults.standard.set(chosen?.uuidString, forKey: "chosenTank") } } }
    private let root: URL?
    private var memory: [String: Data] = [:]
    private let fm = FileManager.default

    var current: Tank? { tanks.first { $0.id == chosen } ?? tanks.first }

    /// root が nil なら、どこにも書かない。
    init(root: URL?) {
        self.root = root
        guard let root else { return }
        try? fm.createDirectory(at: root.appending(path: "pictures"), withIntermediateDirectories: true)
        let files = ((try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? []).filter { $0.pathExtension == "tank" }
        for f in files {
            if let d = try? Data(contentsOf: f), let t = try? JSONDecoder().decode(Tank.self, from: d) { tanks.append(t) } else {
                // こわれた水そうは消さずによけておく。ほかの水そうはそのまま読む
                try? fm.moveItem(at: f, to: f.appendingPathExtension("broken"))
            }
        }
        tanks.sort { $0.made < $1.made }
        chosen = UserDefaults.standard.string(forKey: "chosenTank").flatMap(UUID.init)
    }

    func put(_ t: Tank) {
        if let i = tanks.firstIndex(where: { $0.id == t.id }) { tanks[i] = t } else { tanks.append(t); chosen = t.id }
        guard let root else { return }
        do { try JSONEncoder().encode(t).write(to: root.appending(path: "\(t.id.uuidString).tank"), options: .atomic) } catch { trouble = true }
    }

    func edit(_ id: UUID, _ change: (inout Tank) -> Void) { if var t = tanks.first(where: { $0.id == id }) { change(&t); put(t) } }

    func discard(_ t: Tank) {
        t.entries.compactMap(\.picture).forEach(erase)
        tanks.removeAll { $0.id == t.id }
        if chosen == t.id { chosen = nil }
        if let root { try? fm.removeItem(at: root.appending(path: "\(t.id.uuidString).tank")) }
    }

    func remove(_ e: Entry, from t: Tank) { if let p = e.picture { erase(p) }; edit(t.id) { $0.entries.removeAll { $0.id == e.id } } }

    // 写真

    func picture(_ name: String) -> UIImage? { memory[name].flatMap(UIImage.init) ?? root.flatMap { UIImage(contentsOfFile: $0.appending(path: "pictures/\(name)").path) } }

    func hang(_ image: UIImage) -> String? {
        let k = min(1, 1500 / max(image.size.width, image.size.height)), s = CGSize(width: image.size.width * k, height: image.size.height * k)
        let f = UIGraphicsImageRendererFormat(); f.scale = 1
        return hang(jpeg: UIGraphicsImageRenderer(size: s, format: f).jpegData(withCompressionQuality: 0.8) { _ in image.draw(in: CGRect(origin: .zero, size: s)) })
    }

    private func hang(jpeg d: Data) -> String? {
        let n = UUID().uuidString + ".jpg"
        guard let root else { memory[n] = d; return n }
        do { try d.write(to: root.appending(path: "pictures/\(n)")); return n } catch { trouble = true; return nil }
    }

    func erase(_ name: String) { memory[name] = nil; if let root { try? fm.removeItem(at: root.appending(path: "pictures/\(name)")) } }

    // 引っこし

    private struct Crate: Codable { var tsubuebi = 1; var tanks: [Tank]; var pictures: [String: Data] }

    func crate() throws -> Data {
        var p: [String: Data] = [:]
        for n in tanks.flatMap(\.entries).compactMap(\.picture) { p[n] = memory[n] ?? root.flatMap { try? Data(contentsOf: $0.appending(path: "pictures/\(n)")) } }
        return try JSONEncoder().encode(Crate(tanks: tanks, pictures: p))
    }

    /// 同じ水そうは置きかえ、ない水そうは足す。ほかの水そうはさわらない。
    func open(_ data: Data) throws {
        let c = try JSONDecoder().decode(Crate.self, from: data)
        for var t in c.tanks {
            let old = tanks.first { $0.id == t.id }?.entries.compactMap(\.picture) ?? []
            for i in t.entries.indices { if let n = t.entries[i].picture { t.entries[i].picture = c.pictures[n].flatMap { hang(jpeg: $0) } } }
            put(t)
            old.forEach(erase)
        }
    }
}

extension Shelf {
    /// スクショ用の見本。
    static func display(trouble: Bool) -> Shelf {
        let s = Shelf(root: nil), now = Date()
        var t = Tank(name: "まどべの30キューブ", breed: .redBee, made: now.adding(-210))
        for i in 0..<30 {
            let d = now.adding(-i * 4)
            t.entries.append(Entry(at: d, kind: .measure, values: ["temp": trouble && i == 0 ? 27.5 : (22.6 + 0.7 * sin(Double(i) / 2.5)).rounded(1), "ph": (6.3 + 0.15 * sin(Double(i))).rounded(1), "gh": Double(5 + (i % 3 == 0 ? 0 : i % 3 - 1)), "tds": trouble && i == 0 ? 172 : (132 + 10 * sin(Double(i) / 1.7)).rounded()]))
            if i % 2 == 1 { t.entries.append(Entry(at: d.addingTimeInterval(-3600), kind: .change, amount: 15, text: i == 1 ? "足し水は RO水。みんな ツマツマ" : "")) }
        }
        t.entries.append(Entry(at: now.adding(-34), kind: .census, amount: 42))
        t.entries.append(Entry(at: now.adding(-9), kind: .plant, text: "ウィローモスを追加（無農薬）"))
        t.entries.append(Entry(at: now.adding(-2), kind: .note, text: "ほうれん草に いっせいに集まった"))
        if trouble { t.entries.append(Entry(at: now.addingTimeInterval(-600), kind: .loss, amount: 3)); t.entries.append(Entry(at: now.adding(-2), kind: .measure, values: ["temp": 23.5, "tds": 134])) } else { t.entries.append(Entry(at: now.adding(-12), kind: .loss, amount: 1)) }
        t.broods = [
            Brood(name: "ベレー帽の子", found: now.adding(-19)), Brood(name: "日の丸さん", found: now.adding(-7)),
            Brood(name: "モスラ母さん", found: now.adding(-48), end: .hatched, ended: now.adding(-21), babies: 18),
            Brood(name: "ちび母", found: now.adding(-80), end: .hatched, ended: now.adding(-52), babies: 14),
            Brood(name: "タイガー", found: now.adding(-101), end: .dropped, ended: now.adding(-93)),
        ]
        s.put(t)
        return s
    }
}

private extension Double { func rounded(_ n: Int) -> Double { let k = pow(10, Double(n)); return (self * k).rounded() / k } }
