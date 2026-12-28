import SwiftUI

/// きのうの書き忘れを、カレンダーを開かずに埋める行。夜中に記録する人の連続記録が切れないように。
struct MissedDayRow: View {
    @Environment(SnackBook.self) private var book
    let day: Date

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("きのうの記録が まだです")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Palette.ink)
                HStack(spacing: 10) {
                    answer("しなかった", .skipped, Palette.leaf)
                    answer("しちゃった", .snacked, Palette.crust)
                }
            }
        }
    }

    private func answer(_ text: String, _ status: SnackStatus, _ color: Color) -> some View {
        Button {
            withAnimation(.snappy) { book.setStatus(status, for: DayKey.of(day)) }
        } label: {
            Text(text)
                .font(.subheadline.weight(.bold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
        }
        .buttonStyle(.bordered)
        .tint(color)
        .accessibilityLabel("きのうは間食\(text)")
    }
}
