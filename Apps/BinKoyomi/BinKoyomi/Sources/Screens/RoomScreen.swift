import SwiftData
import SwiftUI

/// 「温度」タブ：飼育部屋の温度と、飼っている種類の目安。
struct RoomScreen: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \RoomTemp.at, order: .reverse) private var temps: [RoomTemp]
    @Query private var grubs: [Grub]
    @State private var nowText = ""
    @State private var lowText = ""
    @State private var highText = ""
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    latest
                    entry
                    ranges
                    log
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Palette.floor.ignoresSafeArea())
            .navigationTitle("温度")
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("閉じる") { focused = false }
                }
            }
        }
    }

    /// 幼虫・蛹がいる種類。
    private var growing: Set<Species> {
        Set(grubs.filter { $0.stage.isFeedingLarva || $0.stage.keepStill }.map(\.species))
    }

    @ViewBuilder
    private var latest: some View {
        if let t = temps.first {
            Card("いまの温度", systemImage: "thermometer.medium") {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text("\(Num.one(t.celsius))℃").font(.system(size: 44, weight: .bold).monospacedDigit()).foregroundStyle(Palette.soil)
                    if let lo = t.low, let hi = t.high {
                        Text("最低 \(Num.one(lo))・最高 \(Num.one(hi))").font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                Text(t.at.formatted(.dateTime.month().day().hour().minute())).font(.caption).foregroundStyle(.secondary)
                ForEach(Thermo.notices(celsius: t.high ?? t.celsius, species: growing)) { NoticeLine(notice: $0) }
            }
        }
    }

    private var entry: some View {
        Card("温度を記録", systemImage: "square.and.pencil") {
            HStack(spacing: 8) {
                field("いま", $nowText, id: "temp-now")
                field("最低", $lowText, id: "temp-low")
                field("最高", $highText, id: "temp-high")
            }
            Button {
                guard let c = Num.parse(nowText) else { return }
                context.insert(RoomTemp(celsius: c, low: Num.parse(lowText), high: Num.parse(highText)))
                nowText = ""; lowText = ""; highText = ""
                focused = false
            } label: {
                Text("記録する").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(Num.parse(nowText) == nil)
            .accessibilityIdentifier("save-temp")
            Text("最高・最低が測れる温度計なら、夏は最高の温度で判断します。").font(.footnote).foregroundStyle(.secondary)
        }
    }

    private func field(_ title: String, _ text: Binding<String>, id: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            TextField("℃", text: text)
                .keyboardType(.decimalPad)
                .textFieldStyle(.roundedBorder)
                .focused($focused)
                .accessibilityIdentifier(id)
        }
    }

    @ViewBuilder
    private var ranges: some View {
        if !growing.isEmpty {
            Card("育てている種類の目安", systemImage: "leaf") {
                ForEach(growing.sorted { $0.label < $1.label }) { s in
                    HStack {
                        Text(s.label).font(.subheadline)
                        Spacer()
                        Text(Num.range(s.comfort)).font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var log: some View {
        if temps.count > 1 {
            Card("これまで", systemImage: "clock") {
                ForEach(temps.prefix(14)) { t in
                    HStack {
                        Text(t.at.formatted(.dateTime.month().day().hour().minute())).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        Spacer()
                        Text("\(Num.one(t.celsius))℃").font(.subheadline.monospacedDigit())
                    }
                    .contextMenu {
                        Button("この記録を消す", systemImage: "trash", role: .destructive) { context.delete(t) }
                    }
                }
            }
        }
    }
}
