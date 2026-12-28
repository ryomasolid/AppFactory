import SwiftData
import SwiftUI

/// 保存した定期の期限と、そのお知らせ。
struct ExpiryCard: View {
    @Bindable var route: SavedRoute
    @Environment(\.modelContext) private var modelContext
    @State private var denied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Toggle(isOn: Binding(get: { route.expiresOn != nil }, set: setEnabled)) {
                Label("定期の期限をお知らせ", systemImage: "bell.badge").font(.headline)
            }
            .accessibilityIdentifier("expiry-toggle")

            if let expiry = route.expiresOn {
                DatePicker("最後に使える日", selection: Binding(get: { expiry }, set: { update($0) }), displayedComponents: .date)
                    .environment(\.locale, Locale(identifier: "ja_JP"))
                let days = PassExpiry.daysLeft(until: expiry)
                HStack {
                    Text(PassExpiry.label(daysLeft: days))
                        .font(.title2.bold())
                        .foregroundStyle(days <= 7 ? Color.orange : Color.accentColor)
                    Spacer()
                    Button("更新した") { update(PassExpiry.renewed(from: expiry, months: route.periodMonths)) }
                        .buttonStyle(.bordered)
                }
                Text(denied
                    ? "通知が許可されていません。iPhone の「設定」→「通知」→「定期チェック」で許可してください。"
                    : "7日前・前日・当日の朝8時にお知らせします。「更新した」で次の\(route.periodMonths)ヶ月ぶん先に進みます。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                Text("期限を入れておくと、買い忘れる前にお知らせします。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .cardStyle()
    }

    private func setEnabled(_ on: Bool) {
        if on {
            let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: .now) ?? .now
            update(PassExpiry.renewed(from: yesterday, months: route.periodMonths))
        } else {
            ExpiryNotifier.cancel(route.alarmID)
            route.expiresOn = nil
            try? modelContext.save()
        }
    }

    private func update(_ date: Date) {
        let id = route.alarmID ?? UUID().uuidString
        route.alarmID = id
        route.expiresOn = date
        try? modelContext.save()
        let name = route.name
        Task {
            denied = !(await ExpiryNotifier.requestPermission())
            // 許可を待つあいだにオフにされていたら入れない。
            guard !denied, route.expiresOn == date else { return }
            await ExpiryNotifier.schedule(alarmID: id, routeName: name, expiry: date)
        }
    }
}
