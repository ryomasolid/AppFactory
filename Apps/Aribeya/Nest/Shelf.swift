import SwiftUI
import UserNotifications

/// 巣ごとに1つのフォルダ。colony.json と 写真が いっしょに入る。
@MainActor final class Shelf: ObservableObject {
    @Published private(set) var colonies: [Colony] = []
    @Published var broken: String?
    let root: URL
    private let sample: Bool

    init(root: URL = .documentsDirectory.appending(path: "nests"), sample: Bool = false) {
        self.root = root; self.sample = sample
        guard !sample else { return }
        let fm = FileManager.default
        try? fm.createDirectory(at: root, withIntermediateDirectories: true)
        for dir in (try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? [] {
            guard let d = try? Data(contentsOf: dir.appending(path: "colony.json")) else { continue }
            if let c = try? JSONDecoder().decode(Colony.self, from: d) { colonies.append(c) } else { broken = "読めない巣の記録が あります。ファイルは そのまま 残しています。" }
        }
        colonies.sort { $0.since < $1.since }
    }

    private func dir(_ id: UUID) -> URL { root.appending(path: id.uuidString) }

    func save(_ c: Colony) {
        if let i = colonies.firstIndex(where: { $0.id == c.id }) { colonies[i] = c } else { colonies.append(c) }
        guard !sample else { return }
        do {
            try FileManager.default.createDirectory(at: dir(c.id), withIntermediateDirectories: true)
            try JSONEncoder().encode(c).write(to: dir(c.id).appending(path: "colony.json"), options: .atomic)
        } catch { broken = "保存できませんでした。iPhoneの 空きを 確かめてください。" }
        Knock.reset(colonies)
    }

    func edit(_ id: UUID, _ f: (inout Colony) -> Void) { guard var c = colonies.first(where: { $0.id == id }) else { return }; f(&c); save(c) }
    func remove(_ id: UUID) { colonies.removeAll { $0.id == id }; if !sample { try? FileManager.default.removeItem(at: dir(id)) }; Knock.reset(colonies) }

    func photo(_ c: UUID, _ n: String?) -> UIImage? { n.flatMap { UIImage(contentsOfFile: dir(c).appending(path: $0).path(percentEncoded: false)) } }
    func addPhoto(_ c: UUID, _ d: Data) -> String? {
        guard let i = UIImage(data: d) else { return nil }
        let k = min(1, 1600 / max(i.size.width, i.size.height, 1)), n = "p-\(UUID().uuidString.prefix(12)).jpg"
        guard let j = i.preparingThumbnail(of: CGSize(width: i.size.width * k, height: i.size.height * k))?.jpegData(compressionQuality: 0.8) else { return nil }
        do { try FileManager.default.createDirectory(at: dir(c), withIntermediateDirectories: true); try j.write(to: dir(c).appending(path: n)); return n } catch { return nil }
    }
    func dropPhoto(_ c: UUID, _ n: String?) { if let n { try? FileManager.default.removeItem(at: dir(c).appending(path: n)) } }

    // 書き出し：巣ごとの記録と写真を1つに
    struct Parcel: Codable { var what = "aribeya"; var nests: [Item]; struct Item: Codable { var colony: Colony; var photos: [String: Data] } }
    func parcel() throws -> URL {
        let items = colonies.map { c in Parcel.Item(colony: c, photos: Dictionary(uniqueKeysWithValues: c.logs.compactMap(\.photo).compactMap { n in (try? Data(contentsOf: dir(c.id).appending(path: n))).map { (n, $0) } })) }
        let u = URL.temporaryDirectory.appending(path: "aribeya.json")
        try JSONEncoder().encode(Parcel(nests: items)).write(to: u); return u
    }
    func receive(_ d: Data) throws {
        let p = try JSONDecoder().decode(Parcel.self, from: d)
        guard p.what == "aribeya" else { throw CocoaError(.fileReadCorruptFile) }
        for i in p.nests {
            save(i.colony)
            for (n, x) in i.photos where n.hasPrefix("p-") && !n.contains("/") { try x.write(to: dir(i.colony.id).appending(path: n)) }
        }
    }
}

/// 世話の日を、朝か夜に1つにまとめて知らせる。先の14日分だけ入れておく。
enum Knock {
    static var on: Bool { UserDefaults.standard.bool(forKey: "knock") }
    static func plan(_ all: [Colony], from now: Date) -> [(Date, String)] {
        var by: [Date: [String]] = [:]
        for c in all { for d in Foreman.dues(c, now: now) where d.left <= 14 { by[max(d.day, Foreman.cal.startOfDay(for: now)), default: []].append("\(c.name)：\(d.care.name)") } }
        return by.sorted { $0.key < $1.key }.map { ($0.key, $0.value.joined(separator: "、")) }
    }
    @MainActor static func reset(_ all: [Colony]) {
        let c = UNUserNotificationCenter.current(); c.removeAllPendingNotificationRequests()
        guard on else { return }
        let h = UserDefaults.standard.object(forKey: "knockHour") as? Int ?? 19
        for (day, text) in plan(all, from: .now) {
            guard let at = Foreman.cal.date(bySettingHour: h, minute: 0, second: 0, of: day), at > .now else { continue }
            let m = UNMutableNotificationContent(); m.title = "アリの世話の日です"; m.body = text; m.sound = .default
            c.add(.init(identifier: "\(at.timeIntervalSince1970)", content: m, trigger: UNCalendarNotificationTrigger(dateMatching: Foreman.cal.dateComponents([.year, .month, .day, .hour], from: at), repeats: false)))
        }
    }
}

/// スクショ用の見本。`-show 種類`
enum Show {
    static let args = CommandLine.arguments
    static let kind: String? = args.firstIndex(of: "-show").flatMap { $0 + 1 < args.count ? args[$0 + 1] : nil }
    static let tab = args.firstIndex(of: "-tab").flatMap { $0 + 1 < args.count ? Int(args[$0 + 1]) : nil } ?? 0

    @MainActor static func shelf() -> Shelf {
        guard let kind else { return Shelf() }
        let s = Shelf(root: .temporaryDirectory.appending(path: "show"), sample: true)
        func ago(_ d: Int, _ h: Int = 20) -> Date { Foreman.cal.date(bySettingHour: h, minute: 12, second: 0, of: Foreman.plus(-d, .now))! }
        if kind == "queen" {
            var c = Colony(name: "あずき", species: .kuro, since: ago(41))
            c.logs = [Log(at: ago(36), count: Count(eggs: 4), text: "たまごを だいている"), Log(at: ago(20), count: Count(eggs: 6, larvae: 5), temp: 25), Log(at: ago(6), count: Count(eggs: 3, larvae: 4, pupae: 5), cares: [.water], temp: 25.5, text: "まゆが 5こに！")]
            s.save(c); return s
        }
        var c = Colony(name: "第一アリ塚", species: .kuro, since: ago(560))
        let steps: [(Int, Count)] = [(540, .init(eggs: 5)), (505, .init(eggs: 4, larvae: 6, pupae: 3, workers: 0)), (480, .init(eggs: 8, larvae: 6, pupae: 4, workers: 5)), (400, .init(eggs: 10, larvae: 12, pupae: 6, workers: 14)), (250, .init(eggs: 18, larvae: 15, pupae: 8, workers: 22)), (190, .init(eggs: 30, larvae: 26, pupae: 14, workers: 38)), (120, .init(eggs: 34, larvae: 35, pupae: 22, workers: 61)), (60, .init(eggs: 16, larvae: 30, pupae: 18, workers: 82)), (9, .init(eggs: 0, larvae: 24, pupae: 0, workers: 86))]
        c.logs = steps.map { Log(at: ago($0.0), count: $0.1) }
        c.logs += [Log(at: ago(75), cares: [.honey, .protein], temp: 25, text: "ミルワームを 20分で 運びこんだ"), Log(at: ago(4), cares: [.honey, .water], temp: 24, text: "みつに 行列。おなかが ぱんぱん"), Log(at: ago(2), cares: [.protein, .trash], text: "ゴミすて場が いつも 左おくの部屋")]
        c.logs.sort { $0.at < $1.at }
        c.sleeps = [Winter(start: ago(395), end: ago(290))]
        if kind == "winter" { c.sleeps.append(Winter(start: ago(24))); c.write(Log(at: ago(0, 8), temp: 7, text: "みんなで かたまって ねている")) }
        s.save(c)
        var d = Colony(name: "とびいろ組", species: .tobiiro, since: ago(150)); d.logs = [Log(at: ago(140), count: Count(eggs: 12)), Log(at: ago(10), count: Count(eggs: 20, larvae: 18, pupae: 9, workers: 31)), Log(at: ago(1), cares: [.water, .honey, .protein, .trash], temp: 24)]
        s.save(d)
        return s
    }
}
