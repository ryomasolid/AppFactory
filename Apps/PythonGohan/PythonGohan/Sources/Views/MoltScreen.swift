import SwiftData
import SwiftUI

/// 「脱皮」：いまの段階 → 周期 → これまでの脱皮。
struct MoltScreen: View {
    @Query(sort: \Snake.order) private var snakes: [Snake]
    @AppStorage(Chosen.key) private var chosen = ""
    @Environment(\.modelContext) private var context
    @State private var pastOpen = false

    private var snake: Snake? { Chosen.find(snakes, chosen) }

    var body: some View {
        NavigationStack {
            List {
                if let snake {
                    let molts = (snake.molts ?? []).sorted { $0.value.start > $1.value.start }
                    Section {
                        SnakePicker(all: snakes, chosen: $chosen)
                        overview(snake)
                    }
                    .listRowBackground(Theme.card)
                    Section {
                        if molts.isEmpty {
                            Text("目が青くなった日と、脱皮した日を記録します。前の脱皮は右上の＋から。").font(.footnote).foregroundStyle(.secondary)
                        }
                        ForEach(Array(molts.enumerated()), id: \.element.id) { i, m in
                            MoltLine(molt: m, previous: i + 1 < molts.count ? molts[i + 1].shedOn : nil)
                        }
                        .onDelete { idx in idx.map { molts[$0] }.forEach(context.delete) }
                    } header: {
                        Text("これまでの脱皮")
                    }
                    .listRowBackground(Theme.card)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.sand.ignoresSafeArea())
            .navigationTitle("脱皮")
            .toolbar {
                Button { pastOpen = true } label: { Image(systemName: "plus") }.accessibilityLabel("前の脱皮を記録")
            }
            .sheet(isPresented: $pastOpen) {
                if let snake { ShedSheet(snake: snake, open: nil) }
            }
        }
    }

    private func overview(_ s: Snake) -> some View {
        let clean = s.sheds.filter { $0.quality == .whole }.count
        let rated = s.sheds.filter { $0.quality != nil }.count
        return HStack(spacing: 0) {
            Group {
                switch Molting.phase(s.sheds) {
                case .blue(let day, _): figure("いま", "目が青い\(day)日目")
                case .clear(let next, _): figure("次の脱皮", next.map { Num.until(Days.between(Date(), $0)) } ?? "—")
                }
            }
            figure("ふだんの間隔", Molting.cycle(s.sheds).map { "\($0)日" } ?? "—")
            figure("きれいにむけた", rated == 0 ? "—" : "\(clean)/\(rated)回")
        }
        .padding(.vertical, 4)
    }

    private func figure(_ label: String, _ value: String) -> some View {
        VStack(spacing: 3) {
            Text(value).font(.headline).foregroundStyle(Theme.bark).lineLimit(1).minimumScaleFactor(0.7)
            Text(label).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct MoltLine: View {
    let molt: Molt
    let previous: Date?

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: molt.shedOn == nil ? "eye" : "sparkles")
                .foregroundStyle(molt.shedOn == nil ? Theme.sky : Theme.caramel)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                if let d = molt.shedOn {
                    Text("\(Num.date(d)) 脱皮").font(.subheadline.bold()).foregroundStyle(Theme.bark)
                } else {
                    Text("脱皮前（目が青い）").font(.subheadline.bold()).foregroundStyle(Theme.sky)
                }
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if let q = molt.quality {
                Text(q.short)
                    .font(.caption.bold())
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background((q == .whole ? Theme.moss : Theme.honey).opacity(0.16), in: Capsule())
                    .foregroundStyle(q == .whole ? Theme.moss : Theme.honey)
            }
        }
    }

    private var detail: String {
        var parts: [String] = []
        if let b = molt.blueOn {
            parts.append("目が青く \(Num.date(b))")
            if let d = molt.shedOn { parts.append("\(Days.between(b, d))日でむけた") }
        }
        if let d = molt.shedOn, let p = previous { parts.append("前回から\(Days.between(p, d))日") }
        return parts.isEmpty ? " " : parts.joined(separator: "・")
    }
}
