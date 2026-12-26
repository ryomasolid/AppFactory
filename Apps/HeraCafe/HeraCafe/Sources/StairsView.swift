import SwiftUI

struct StairsView: View {
    @Environment(Keeper.self) private var keeper
    @State private var redo = false
    @State private var asking = false

    var body: some View {
        let b = keeper.book
        NavigationStack {
            ScrollView {
                if let plan = b.stairs, let now = plan.step(on: keeper.today) {
                    VStack(spacing: 16) {
                        card(plan, now)
                        VStack(spacing: 0) {
                            ForEach(plan.steps) { s in row(s, now: now.id, top: max(plan.base, 1)) }
                        }
                        .tray()
                        Button("計画を作りなおす") { redo = true }.font(.subheadline)
                    }
                    .padding(16)
                }
            }
            .background(Bean.cream.ignoresSafeArea())
            .navigationTitle("へらす階段")
            .sheet(isPresented: $redo) { StartView(redo: true).interactiveDismissDisabled() }
            .confirmationDialog("この段を1週のばしますか？", isPresented: $asking, titleVisibility: .visible) {
                Button("もう1週このまま") { keeper.book.stairs?.stay(on: keeper.today) }
            } message: { Text("つぎの段からあとも、1週間ずつ後ろにずれます。") }
        }
    }

    private func card(_ plan: Stairs, _ now: Stairs.Step) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if let u = now.until {
                Text("いま \(now.id + 1)段目・1日 \(now.limit)mg まで").font(.title3.bold())
                Text("この段は \(DayNo.full(u)) まで（あと\(u - keeper.today + 1)日）").foregroundStyle(.secondary)
                Button { asking = true } label: { Label("つらいので、もう1週このまま", systemImage: "pause.circle.fill").frame(maxWidth: .infinity, minHeight: 32) }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("stay")
            } else {
                Text("目標の段につきました").font(.title3.bold()).foregroundStyle(Bean.mint)
                Text(now.limit == 0 ? "カフェインなしの毎日をつづけましょう。" : "1日 \(now.limit)mg まで。この量をつづけましょう。").foregroundStyle(.secondary)
            }
        }
        .tray()
    }

    private func row(_ s: Stairs.Step, now: Int, top: Int) -> some View {
        let end = min(s.until ?? keeper.today, keeper.today)
        let days = s.from <= end ? (s.from...end).filter { keeper.book.kept($0) } : []
        let ok = days.filter { keeper.book.total($0) <= s.limit }.count
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text("\(s.id + 1)段目").font(.subheadline.weight(s.id == now ? .heavy : .medium))
                Text(DayNo.md(s.from) + "〜").font(.caption2).foregroundStyle(.secondary)
            }
            .frame(width: 58, alignment: .leading)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 7).fill(s.id == now ? Bean.mint : s.id < now ? Bean.coffee.opacity(0.4) : Bean.foam)
                        .frame(width: max(6, g.size.width * Double(s.limit) / Double(top)))
                    Text("\(s.limit)mg").font(.caption.bold()).foregroundStyle(s.id == now ? Bean.milk : .primary).padding(.leading, 8)
                }
            }
            .frame(height: 30)
            Text(s.id > now ? (s.until == nil ? "目標" : "") : "\(ok)/\(days.count)日").font(.caption.bold()).foregroundStyle(.secondary).frame(width: 48, alignment: .trailing)
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }
}
