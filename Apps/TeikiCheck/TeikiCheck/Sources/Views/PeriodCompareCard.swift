import SwiftUI

/// 1・3・6ヶ月の定期代を入れて、いちばん安い買い方を見つけるカード。
struct PeriodCompareCard: View {
    let input: TeikiInput
    @Binding var offers: PassOffers
    var focused: FocusState<TeikiPeriod?>.Binding
    /// 選んだ期間を上の計算に反映する。
    let onUse: (TeikiPeriod) -> Void

    private var rows: [PeriodComparison.Row] { PeriodComparison.rows(input: input, offers: offers) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("何ヶ月定期がお得？", systemImage: "chart.bar.xaxis")
                .font(.headline)
            Text("定期代をわかるぶんだけ入れると、6ヶ月ぶんの合計でくらべます。")
                .font(.footnote)
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                ForEach(TeikiPeriod.allCases) { period in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(period.label).font(.caption).foregroundStyle(.secondary)
                        HStack(spacing: 2) {
                            TextField("0", value: price(period).blankWhenZero, format: .number)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .focused(focused, equals: period)
                                .font(.subheadline.weight(.semibold))
                                .accessibilityLabel("\(period.label)の定期代")
                                .accessibilityIdentifier("offer-\(period.months)")
                            Text("円").font(.caption2).foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 8).padding(.vertical, 9)
                        .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10))
                        // 枠のどこを押しても入力できるようにする。
                        .contentShape(.rect)
                        .onTapGesture { focused.wrappedValue = period }
                    }
                }
            }

            if rows.isEmpty {
                Text("2つ以上の定期代を入れると結果が出ます")
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity)
            } else {
                Divider()
                ForEach(rows) { row in
                    line(row, cheapest: row.id == rows.first?.id)
                }
            }
        }
        .cardStyle()
    }

    private func price(_ period: TeikiPeriod) -> Binding<Int> {
        Binding(get: { offers[period] }, set: { offers[period] = max(0, $0) })
    }

    private func line(_ row: PeriodComparison.Row, cheapest: Bool) -> some View {
        let top = Double(rows.last?.total ?? 1)
        return VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Text(row.choice.label).font(.subheadline.weight(.semibold))
                if cheapest {
                    Text("いちばん安い")
                        .font(.caption2.bold())
                        .padding(.horizontal, 7).padding(.vertical, 2)
                        .background(.green, in: Capsule())
                        .foregroundStyle(.white)
                } else if let first = rows.first {
                    Text("+\(Theme.yen(row.total - first.total))").font(.caption).foregroundStyle(.red)
                }
                Spacer()
                Text(Theme.yen(row.total)).font(.headline).monospacedDigit()
            }
            GeometryReader { geo in
                Capsule()
                    .fill(cheapest ? Color.green : Color.accentColor.opacity(0.35))
                    .frame(width: max(6, geo.size.width * (top > 0 ? Double(row.total) / top : 0)))
            }
            .frame(height: 7)
            HStack {
                Text("1ヶ月あたり \(Theme.yen(row.perMonth))").font(.caption).foregroundStyle(.secondary)
                Spacer()
                if case .pass(let period) = row.choice {
                    Button("この期間で計算") { onUse(period) }.font(.caption.weight(.medium))
                }
            }
        }
    }
}
