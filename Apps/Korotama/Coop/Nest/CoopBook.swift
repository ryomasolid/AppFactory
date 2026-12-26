import Observation
import UIKit

/// 記録のすべて。変えるたびに `coop.json` へ書く。
@MainActor @Observable final class CoopBook {
    private(set) var data = CoopData()
    var failed = false
    @ObservationIgnored private let folder: URL?
    @ObservationIgnored private var loose: [String: Data] = [:]

    /// `folder` が nil のときは、どこにも保存しない。
    init(folder: URL?) {
        self.folder = folder
        guard let file, FileManager.default.fileExists(atPath: file.path) else { return }
        do { data = try JSONDecoder().decode(CoopData.self, from: Data(contentsOf: file)) } catch {
            // 読めないファイルは上書きせず、名前をかえて残す
            try? FileManager.default.moveItem(at: file, to: file.deletingLastPathComponent().appending(path: "coop-unreadable-\(Int(Date().timeIntervalSince1970)).json"))
        }
    }

    private var file: URL? { folder?.appending(path: "coop.json") }

    func change(_ work: (inout CoopData) -> Void) {
        work(&data)
        guard let file else { return }
        do { try JSONEncoder().encode(data).write(to: file, options: .atomic) } catch { failed = true }
    }

    // MARK: たまご

    func eggs(on day: Date) -> [Egg] { data.eggs.filter { $0.day.dawn == day.dawn } }
    func pick(on day: Date, _ shell: Shell = .good) { change { $0.eggs.append(Egg(day: day.dawn, shell: shell)) } }
    func set(_ egg: Egg, _ shell: Shell) { change { d in if let i = d.eggs.firstIndex(where: { $0.id == egg.id }) { d.eggs[i].shell = shell } } }
    func toss(_ egg: Egg) { change { $0.eggs.removeAll { $0.id == egg.id } } }

    // MARK: ひとこと

    func note(_ day: Date) -> Note { data.notes[day.key] ?? Note() }
    func write(_ n: Note, on day: Date) {
        let old = data.notes[day.key]?.photo
        change { $0.notes[day.key] = n.blank ? nil : n }
        if let old, old != n.photo { drop(old) }
    }

    // MARK: うずら

    func save(_ q: Quail) { change { d in if let i = d.quails.firstIndex(where: { $0.id == q.id }) { d.quails[i] = q } else { d.quails.append(q) } } }
    /// 最後の1羽なら、たまごや日記もすべて消す。
    func remove(_ q: Quail) {
        if data.quails.count == 1 { data.notes.values.compactMap(\.photo).forEach(drop); change { $0 = CoopData() }; return }
        change { d in
            d.quails.removeAll { $0.id == q.id }
            for (k, v) in d.notes where v.weights[q.id] != nil { var n = v; n.weights[q.id] = nil; d.notes[k] = n.blank ? nil : n }
        }
    }

    // MARK: 写真

    func image(_ name: String) -> UIImage? {
        if let d = loose[name] { return UIImage(data: d) }
        return folder.flatMap { UIImage(contentsOfFile: $0.appending(path: name).path) }
    }

    func keep(_ raw: Data) -> String? {
        guard let ui = UIImage(data: raw), let d = ui.fitted(1500).jpegData(compressionQuality: 0.8) else { return nil }
        return store(d)
    }

    private func store(_ d: Data) -> String? {
        let name = "photo-\(UUID().uuidString).jpg"
        guard let folder else { loose[name] = d; return name }
        do { try d.write(to: folder.appending(path: name), options: .atomic); return name } catch { failed = true; return nil }
    }

    func drop(_ name: String) { loose[name] = nil; if let folder { try? FileManager.default.removeItem(at: folder.appending(path: name)) } }

    // MARK: ひっこし

    struct Parcel: Codable { var coop: CoopData; var photos: [String: Data] }
    enum Trip: Error { case notOurs }

    func pack() throws -> Data {
        var p = Parcel(coop: data, photos: [:])
        for n in data.notes.values.compactMap(\.photo) { p.photos[n] = loose[n] ?? folder.flatMap { try? Data(contentsOf: $0.appending(path: n)) } }
        return try JSONEncoder().encode(p)
    }

    /// いまの記録を、ファイルの中身とまるごと入れかえる。
    func unpack(_ raw: Data) throws {
        let p = try JSONDecoder().decode(Parcel.self, from: raw)
        guard p.coop.kind == "korotama" else { throw Trip.notOurs }
        let old = data.notes.values.compactMap(\.photo)
        var next = p.coop
        for (k, n) in next.notes { if let name = n.photo { var m = n; m.photo = p.photos[name].flatMap(store); next.notes[k] = m } }
        change { $0 = next }
        old.forEach(drop)
    }
}

extension UIImage {
    func fitted(_ side: CGFloat) -> UIImage {
        let r = min(1, side / max(size.width, size.height)), to = CGSize(width: size.width * r, height: size.height * r)
        let f = UIGraphicsImageRendererFormat()
        f.scale = 1
        return UIGraphicsImageRenderer(size: to, format: f).image { _ in draw(in: CGRect(origin: .zero, size: to)) }
    }
}
