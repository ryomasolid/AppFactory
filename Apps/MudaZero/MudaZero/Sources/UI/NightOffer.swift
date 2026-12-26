import SwiftData
import SwiftUI

/// はじめて「しめた」あとに一度だけ出す、夜のお知らせのさそい。設定の奥にあって気づかれなかったので、きょうの画面に出す。
struct NightOffer: View {
    static let answeredKey = "notice.offered"

    @Environment(\.modelContext) private var context
    @AppStorage(Notice.onKey) private var noticeOn = false
    @AppStorage(Self.answeredKey) private var answered = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("しめ忘れを ふせぐ", systemImage: "moon.stars.fill")
                .font(.headline)
                .foregroundStyle(Hue.ink)
            Text("まだしめていない日だけ、夜\(Notice.defaultHour)時に1回お知らせします。時刻は設定で変えられます。")
                .font(.footnote)
                .foregroundStyle(Hue.soft)
            HStack {
                Button("お知らせを使う") {
                    Task {
                        noticeOn = await Notice.ask()
                        await Notice.reschedule(context)
                        withAnimation { answered = true }
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(Hue.mint)
                .accessibilityIdentifier("offer-yes")
                Button("いらない") { withAnimation { answered = true } }
                    .buttonStyle(.bordered)
                    .tint(Hue.soft)
            }
            .font(.subheadline.weight(.semibold))
        }
        .card()
    }
}
