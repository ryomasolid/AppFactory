import Foundation
import Observation
import UIKit
import UserNotifications

/// 保存場所。手帳は burrow.json、写真は photos/ に入れる。
@MainActor @Observable final class Burrow {
    private(set) var all: [Chipmunk] = []
    var selected: UUID?
    private(set) var trouble: String?
    @ObservationIgnored let folder: URL
    @ObservationIgnored private let frozen: Bool

    init(folder: URL = .applicationSupportDirectory.appending(path: "burrow"), frozen: Bool = false) {
        (self.folder, self.frozen) = (folder, frozen)
        guard !frozen else { return }
        try? FileManager.default.createDirectory(at: folder.appending(path: "photos"), withIntermediateDirectories: true)
        if let d = try? Data(contentsOf: file) {
            do { all = try JSONDecoder().decode([Chipmunk].self, from: d) } catch {
                // 読めないときは上書きせず、よけて残す
                try? FileManager.default.moveItem(at: file, to: folder.appending(path: "burrow-\(Int(Date.now.timeIntervalSince1970)).bak"))
                trouble = "前の記録を読めませんでした。ファイルは残してあります。"
            }
        }
    }

    private var file: URL { folder.appending(path: "burrow.json") }
    var current: Chipmunk? { all.first { $0.id == selected } ?? all.first }

    func keep(_ c: Chipmunk) {
        if let i = all.firstIndex(where: { $0.id == c.id }) { all[i] = c } else { all.append(c); selected = c.id }
        write()
    }

    func forget(_ c: Chipmunk) {
        for n in c.notes { erase(n.photo) }
        all.removeAll { $0.id == c.id }
        write()
    }

    private func write() {
        guard !frozen else { return }
        do { try JSONEncoder().encode(all).write(to: file, options: .atomic); trouble = nil } catch { trouble = "保存できませんでした。空き容量を確かめてください。" }
        Task { await Chirp.plan(all) }
    }

    // 写真
    func picture(_ name: String?) -> UIImage? { name.flatMap { UIImage(contentsOfFile: folder.appending(path: "photos/\($0)").path) } }
    func store(_ data: Data) -> String? {
        guard let i = UIImage(data: data), let small = i.preparingThumbnail(of: fit(i.size)), let j = small.jpegData(compressionQuality: 0.8) else { return nil }
        let n = UUID().uuidString + ".jpg"
        return (try? j.write(to: folder.appending(path: "photos/\(n)"))) == nil ? nil : n
    }
    func erase(_ name: String?) { if let name { try? FileManager.default.removeItem(at: folder.appending(path: "photos/\(name)")) } }
    private func fit(_ s: CGSize) -> CGSize { let k = min(1, 1500 / max(s.width, s.height, 1)); return CGSize(width: s.width * k, height: s.height * k) }

    // 引っこし
    private struct Crate: Codable { var kind = "shimashippo"; var chipmunks: [Chipmunk]; var photos: [String: Data] }

    func crate() throws -> URL {
        var p: [String: Data] = [:]
        for n in all.flatMap(\.notes) { if let f = n.photo { p[f] = try? Data(contentsOf: folder.appending(path: "photos/\(f)")) } }
        let u = URL.temporaryDirectory.appending(path: "shimashippo.json")
        try JSONEncoder().encode(Crate(chipmunks: all, photos: p)).write(to: u)
        return u
    }

    func uncrate(_ d: Data) throws {
        let c = try JSONDecoder().decode(Crate.self, from: d)
        guard c.kind == "shimashippo" else { throw CocoaError(.fileReadCorruptFile) }
        for (n, x) in c.photos where !n.contains("/") { try x.write(to: folder.appending(path: "photos/\(n)")) }
        for m in c.chipmunks { if let i = all.firstIndex(where: { $0.id == m.id }) { all[i] = m } else { all.append(m) } }
        write()
    }
}

/// お知らせ：毎日の記録と、生ものの片づけ。
enum Chirp {
    static func ask() async -> Bool { (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) == true }

    static func plan(_ all: [Chipmunk]) async {
        let box = UNUserNotificationCenter.current(), d = UserDefaults.standard
        box.removeAllPendingNotificationRequests()
        guard d.bool(forKey: "chirp"), !all.isEmpty else { return }
        let m = d.object(forKey: "chirpAt") as? Int ?? 1230
        var jobs = [("daily", "きょうの しましっぽ", "きげんと 部屋の温度を、ひとつだけでも。", DateComponents(hour: m / 60, minute: m % 60), true)]
        for c in all {
            guard let n = SeasonRing.freshDays(c, today: .now), n < 2 else { continue }
            let day = Cal.g.dateComponents([.year, .month, .day], from: Cal.add(2 - n, to: .now))
            jobs.append(("fresh-\(c.id)", "\(c.name)の巣箱を のぞいてみて", "かくした野菜や くだものが いたむころです。", DateComponents(year: day.year, month: day.month, day: day.day, hour: 18), false))
        }
        for j in jobs {
            let c = UNMutableNotificationContent(); c.title = j.1; c.body = j.2; c.sound = .default
            try? await box.add(UNNotificationRequest(identifier: j.0, content: c, trigger: UNCalendarNotificationTrigger(dateMatching: j.3, repeats: j.4)))
        }
    }
}

/// 見本。`-stage 名前` で、保存しない手帳を開く。
enum Stage {
    static let args = ProcessInfo.processInfo.arguments
    static let name: String? = args.firstIndex(of: "-stage").flatMap { args.indices.contains($0 + 1) ? args[$0 + 1] : nil }
    static let page = args.firstIndex(of: "-page").flatMap { args.indices.contains($0 + 1) ? Int(args[$0 + 1]) : nil } ?? 0

    @MainActor static func burrow() -> Burrow {
        guard let name else { return Burrow() }
        let b = Burrow(frozen: true)
        var c = Chipmunk(name: "くるみ", sex: .female, birthday: Cal.g.date(byAdding: .month, value: -31, to: .now))
        let y0 = Cal.g.date(from: DateComponents(year: Cal.g.component(.year, from: .now), month: 1, day: 1))!
        let memo = [0: "ひまわりの種を ほおぶくろに 9こ", 2: "回し車を 朝から ぜんりょく", 4: "とうもろこしを 巣箱に はこんでいた", 7: "窓の外の すずめに くぎづけ"]
        for i in 0...Cal.days(y0, .now) {
            let day = Cal.add(i, to: y0), back = Cal.days(day, .now)
            guard i % 9 != 5 else { continue }
            let mood: Mood = switch i {
            case ..<48: i % 3 == 0 ? .wild : .prickly
            case ..<70: .normal
            case ..<275: i % 4 == 0 ? .normal : .sweet
            case ..<300: .normal
            default: i % 4 == 1 ? .wild : .prickly
            }
            let swell = 92 + 14 * (1 - cos(Double(i - 60) / 365 * 2 * .pi)) / 2 + Double(i % 3) * 0.4
            var n = Note(day: day, mood: mood, sleep: back % 6 == 3 ? .lazy : .lively, room: 21 + Double(i % 4) * 0.5, foods: [.pellet, .seed])
            if back % 7 == 0 { n.grams = swell.rounded() }
            if back % 3 == 0 { n.foods.insert(.green) }
            if back % 3 == 0 || back == 1 { n.tidied = true }
            n.memo = memo[back] ?? ""
            c.notes.append(n)
        }
        if name == "cold", var n = c.note(on: .now) { n.sleep = .nested; n.room = 12.5; n.grams = nil; n.memo = ""; c.put(n) }
        b.keep(c)
        return b
    }
}
