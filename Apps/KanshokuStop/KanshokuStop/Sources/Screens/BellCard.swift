import SwiftUI

/// 夜のお知らせの札。オンにすると時刻を変えられる。
struct BellCard: View {
    @Environment(SnackBook.self) private var book
    @Environment(\.openURL) private var openURL
    @AppStorage(EveningBell.onKey) private var isOn = false
    @AppStorage(EveningBell.minuteKey) private var minute = EveningBell.defaultMinute
    @State private var refused = false

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Toggle(isOn: $isOn) {
                    Label("夜のお知らせ", systemImage: "bell")
                        .font(.headline)
                        .foregroundStyle(Palette.ink)
                }
                .tint(Palette.leaf)
                .accessibilityIdentifier("bell")
                if isOn {
                    DatePicker("時刻", selection: time, displayedComponents: .hourAndMinute)
                        .font(.subheadline)
                }
                Text(refused
                    ? "通知が許可されていません。iPhone の設定で許可すると使えます。"
                    : "まだ記録していない日だけ、1日1回お知らせします。")
                    .font(.caption)
                    .foregroundStyle(Palette.mute)
                if refused {
                    Button("設定をひらく") {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                    }
                    .font(.caption.weight(.semibold))
                }
            }
        }
        .onChange(of: isOn) { _, on in
            Task {
                if on, !(await EveningBell.askPermission()) {
                    isOn = false
                    refused = true
                    return
                }
                if on { refused = false }
                await EveningBell.reset(for: book)
            }
        }
        .onChange(of: minute) { Task { await EveningBell.reset(for: book) } }
    }

    private var time: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: .now) ?? .now
        } set: { date in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
            minute = (parts.hour ?? 21) * 60 + (parts.minute ?? 0)
        }
    }
}
