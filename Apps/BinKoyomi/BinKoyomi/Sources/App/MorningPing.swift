import Foundation
import SwiftData
import UserNotifications

/// 朝のお知らせ（ビン交換・羽化・後食の日）。1週間ぶんを入れなおす。
enum MorningPing {
    static let enabledKey = "ping.enabled"
    static let hourKey = "ping.hour"
    static let defaultHour = 8
    private static let ids = (0..<7).map { "binkoyomi-\($0)" }

    @MainActor
    static func rebuild(_ ctx: ModelContext, now: Date = Date()) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ids)
        let store = UserDefaults.standard
        guard !Showcase.enabled, store.bool(forKey: enabledKey) else { return }
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }

        let cal = Calendar.current
        let hour = store.object(forKey: hourKey) as? Int ?? defaultHour
        let grubs = (try? ctx.fetch(FetchDescriptor<Grub>())) ?? []
        let byKey = Dictionary(uniqueKeysWithValues: grubs.map { ($0.key, $0) })
        let states = grubs.map(\.state)

        for (offset, id) in ids.enumerated() {
            guard let day = cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: now)),
                  let fire = cal.date(bySettingHour: hour, minute: 0, second: 0, of: day), fire > now else { continue }
            // その日がちょうど期日のもの（きょうは、すぎたものも）。
            let hits = Agenda.merged(states, now: day, calendar: cal).filter { $0.daysLeft == 0 || (offset == 0 && $0.daysLeft < 0) }
            guard !hits.isEmpty else { continue }
            let lines = hits.prefix(6).compactMap { item -> String? in
                guard let g = byKey[item.grubKey] else { return nil }
                switch item.kind {
                case .swap(let m): return "\(g.code)：\(m.label)の交換"
                case .eclosion: return "\(g.code)：羽化の予定日"
                case .feeding: return "\(g.code)：ゼリーを入れる目安"
                }
            }
            let content = UNMutableNotificationContent()
            content.title = "きょうのビンこよみ（\(hits.count)件）"
            content.body = lines.joined(separator: "\n") + (hits.count > 6 ? "\nほか\(hits.count - 6)件" : "")
            content.sound = .default
            let when = cal.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
        }
    }

    static func ask() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }
}
