import Foundation
import SwiftData
import UserNotifications

/// お知らせ。毎回すべて消して、いまの記録から組み直す。
enum Bell {
    static let choresKey = "bell.chores"
    static let diaryKey = "bell.diary"
    static let diaryMinuteKey = "bell.diaryMinute"

    static func ask() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// お世話を知らせる朝9時。予定日を過ぎていれば、つぎの朝9時。
    static func fireDate(lastDone: Date, everyDays: Int, now: Date) -> Date {
        let nine = { (d: Date) in Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: d)! }
        let due = nine(lastDone.adding(days: everyDays))
        if due > now { return due }
        return nine(now) > now ? nine(now) : nine(now.adding(days: 1))
    }

    @MainActor
    static func reset(_ ctx: ModelContext, now: Date = Date()) async {
        guard !Showcase.on else { return }
        let center = UNUserNotificationCenter.current()
        // await の前に値へ写しておく（待つあいだに消された記録へ触らないため）。
        var plans: [(id: String, title: String, body: String, at: Date)] = []
        let box = UserDefaults.standard
        let ferrets = (try? ctx.fetch(FetchDescriptor<Ferret>())) ?? []
        if box.bool(forKey: choresKey) {
            let names = Dictionary(ferrets.map { ($0.id, $0.name) }, uniquingKeysWith: { a, _ in a })
            for c in (try? ctx.fetch(FetchDescriptor<Chore>())) ?? [] {
                guard let last = c.lastDone, let name = names[c.ferretID] else { continue }
                plans.append((c.id.uuidString, "\(name)の\(c.title)", "そろそろ\(c.title)の時期です。", fireDate(lastDone: last, everyDays: c.everyDays, now: now)))
            }
        }
        if box.bool(forKey: diaryKey), !ferrets.isEmpty {
            let minute = box.object(forKey: diaryMinuteKey) as? Int ?? 21 * 60
            let today = now.midnight
            let written = Set(((try? ctx.fetch(FetchDescriptor<DiaryPage>(predicate: #Predicate { $0.day == today }))) ?? []).filter { !$0.isBlank }.map(\.ferretID))
            let done = ferrets.allSatisfy { written.contains($0.id) }
            // 開かない日がつづいても届くよう、2週間ぶん入れておく。
            for n in 0..<14 where !(n == 0 && done) {
                let at = Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: now.adding(days: n))!
                if at > now { plans.append(("diary-\(n)", "きょうのページ", "\(ferrets.count == 1 ? ferrets[0].name : "みんな")のきょうのようすを残しませんか？", at)) }
            }
        }
        center.removeAllPendingNotificationRequests()
        guard await center.notificationSettings().authorizationStatus == .authorized else { return }
        // iOS が持てるのは64件まで。近い順に入れる。
        for p in plans.sorted(by: { $0.at < $1.at }).prefix(60) {
            let c = UNMutableNotificationContent()
            c.title = p.title
            c.body = p.body
            c.sound = .default
            let when = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: p.at)
            try? await center.add(UNNotificationRequest(identifier: p.id, content: c, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
        }
    }
}

/// 部屋で遊んでいる時間のタイマー。アプリを閉じても始めた時刻だけ覚えておく。
enum PlayClock {
    static func key(_ id: UUID) -> String { "play.\(id.uuidString)" }

    /// 止め忘れは12時間までとして数える。1分未満は1分。
    static func minutes(from start: Date, to end: Date) -> Int {
        min(12 * 60, max(1, Int(end.timeIntervalSince(start) / 60)))
    }
}
