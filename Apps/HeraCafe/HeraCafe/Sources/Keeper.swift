import Foundation
import Observation
import UserNotifications

/// 記録は1つの JSON にまとめて、変わるたびに書きこむ。
@Observable
final class Keeper {
    var book: Book { didSet { if book != oldValue { write() } } }
    var today = DayNo.of(Date())
    var trouble = false

    @ObservationIgnored private let file: URL?

    init(file: URL?) {
        self.file = file
        guard let file, FileManager.default.fileExists(atPath: file.path) else {
            book = Book()
            return
        }
        do {
            book = try JSONDecoder().decode(Book.self, from: Data(contentsOf: file))
        } catch {
            // 読めないファイルは消さずに、よけておく。
            let aside = file.deletingPathExtension().appendingPathExtension("broken-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: file, to: aside)
            book = Book()
            trouble = true
        }
    }

    static func standard() -> Keeper {
        if Tasting.on { return Tasting.keeper() }
        let dir = URL.applicationSupportDirectory
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return Keeper(file: dir.appending(path: "heracafe.json"))
    }

    private func write() {
        guard let file else { return }
        do { try JSONEncoder().encode(book).write(to: file, options: .atomic) } catch { trouble = true }
    }

    // MARK: 記録

    func drink(_ d: Drink, size: Double, on day: Int) {
        let now = Date()
        // さかのぼって足すときは、時刻を昼とみなす。
        let minute = day == DayNo.of(now) ? DayNo.minutes(now) : 720
        let label = size == 1 ? d.name : d.name + (size < 1 ? "（半分）" : "（2杯）")
        book.sips.append(Sip(day: day, minute: minute, name: label, icon: d.icon, mg: d.mg(size)))
        book.notes[day]?.none = false
    }

    func note(_ day: Int, _ change: (inout Note) -> Void) {
        var n = book.notes[day] ?? Note()
        change(&n)
        book.notes[day] = n == Note() ? nil : n
    }

    // MARK: 通知

    static func permit() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func ring() async {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        func put(_ id: String, _ title: String, _ body: String, _ when: DateComponents, _ again: Bool) async {
            let c = UNMutableNotificationContent()
            c.title = title
            c.body = body
            c.sound = .default
            try? await center.add(UNNotificationRequest(identifier: id, content: c, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: again)))
        }
        if book.cutoffBell {
            await put("cutoff", "カフェインは、そろそろおしまい", "このあとは、デカフェや麦茶にしませんか。",
                      DateComponents(hour: book.cutoff / 60, minute: book.cutoff % 60), true)
        }
        if book.stepBell, let stairs = book.stairs {
            for s in stairs.steps.filter({ $0.from > today }).prefix(20) {
                var p = DayNo.parts(s.from)
                p.weekday = nil
                p.hour = 8
                await put("step-\(s.id)", s.until == nil ? "きょうから目標の量です" : "きょうから次の段です", "1日 \(s.limit)mg まで。無理なら、もう1週そのままでも大丈夫。", p, false)
            }
        }
    }
}

/// スクショ用の見本（起動引数 -demo）。ファイルには書かない。
enum Tasting {
    private static let args = ProcessInfo.processInfo.arguments
    static let on = args.contains("-demo")
    static let low = args.contains("-low")
    static var tab: Int {
        guard on, let i = args.firstIndex(of: "-tab"), i + 1 < args.count else { return 0 }
        return Int(args[i + 1]) ?? 0
    }

    static func keeper() -> Keeper {
        let k = Keeper(file: nil)
        let t = k.today
        var b = Book()
        b.stairs = Stairs(start: t - 23, base: 360, goal: 90, percent: 15, stays: [1: 1])
        func sip(_ d: Int, _ m: Int, _ id: String, _ size: Double = 1) {
            let x = Drink.shelf.first { $0.id == id }!
            b.sips.append(Sip(day: d, minute: m, name: x.name + (size < 1 ? "（半分）" : ""), icon: x.icon, mg: x.mg(size)))
        }
        for i in 1...30 {
            let d = t - i
            sip(d, 450, i > 10 ? "large" : "coffee")
            if i > 10 || i % 3 != 0 { sip(d, 600, i > 16 ? "coffee" : "black") }
            if i > 23 { sip(d, 780, "coffee") }
            if i % 4 == 1 { sip(d, 1140, i > 14 ? "coffee" : "green", i > 14 ? 1 : 1) }
            sip(d, 830, i % 2 == 0 ? "green" : "decaf")
            let ache = [21: 2, 20: 2, 19: 1, 15: 1, 8: 1, 7: 1][i] ?? 0
            b.notes[d] = Note(signs: ["headache": ache, "drowsy": i > 12 && i < 24 ? 1 + i % 2 : i % 5 == 0 ? 1 : 0, "heavy": ache > 1 ? 1 : 0, "edgy": 0],
                              night: i % 4 == 0 ? 2 : i % 6 == 1 ? 1 : 0)
        }
        sip(t, 455, "coffee")
        sip(t, 610, "black")
        b.notes[t] = Note(signs: ["headache": 0, "drowsy": 1], night: 0)
        k.book = b
        return k
    }
}
