import SwiftData
import SwiftUI

/// 「予定」タブ：ビン交換・羽化・後食の日を、近い順に。
struct PlanScreen: View {
    @Query(sort: \Grub.code) private var grubs: [Grub]

    var body: some View {
        NavigationStack {
            ScrollView {
                let now = Date()
                let byKey = Dictionary(uniqueKeysWithValues: grubs.map { ($0.key, $0) })
                let items = Agenda.merged(grubs.map(\.state), now: now)
                VStack(alignment: .leading, spacing: 14) {
                    counts
                    watchList(now: now)
                    section("すぎている・きょう", items.filter { $0.daysLeft <= 0 }, byKey)
                    section("1週間以内", items.filter { (1...7).contains($0.daysLeft) }, byKey)
                    section("これから（30日まで）", items.filter { (8...30).contains($0.daysLeft) }, byKey)
                    if items.isEmpty {
                        Card {
                            Text("予定はまだありません。幼虫・蛹・成虫を登録すると、ここに並びます。")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(16)
            }
            .background(Palette.floor.ignoresSafeArea())
            .navigationTitle("予定")
            .navigationDestination(for: UUID.self) { key in
                if let g = grubs.first(where: { $0.key == key }) { GrubDetail(grub: g) }
            }
        }
    }

    private var counts: some View {
        let live = grubs.filter { $0.stage != .gone }
        let groups: [(String, Int)] = [
            ("幼虫", live.filter { $0.stage.isFeedingLarva || $0.stage == .egg }.count),
            ("前蛹・蛹", live.filter(\.stage.keepStill).count),
            ("成虫", live.filter { $0.stage == .adult }.count),
        ]
        return HStack(spacing: 10) {
            ForEach(groups, id: \.0) { name, n in
                VStack(alignment: .leading, spacing: 2) {
                    Text(name).font(.caption).foregroundStyle(.secondary)
                    Text("\(n)").font(.title2.bold().monospacedDigit()).foregroundStyle(Palette.soil)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(Palette.sheet, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
    }

    /// 最後の見回りで、気をつけることが出ている個体。
    @ViewBuilder
    private func watchList(now: Date) -> some View {
        let flagged: [(Grub, Notice)] = grubs.compactMap { g in
            guard g.stage != .gone, let p = g.lastPatrol, now.timeIntervalSince(p.on) < 14 * 86400 else { return nil }
            let near = SwapPlan.nearPupation(stage: g.stage, species: g.species, hatchedOn: g.hatchedOn, now: now)
            guard let top = PatrolRules.notices(p.reading, stage: g.stage, nearPupation: near).first, top.weight != .tip else { return nil }
            return (g, top)
        }
        if !flagged.isEmpty {
            Card("見回りで気になること", systemImage: "eye") {
                ForEach(flagged, id: \.0.key) { g, n in
                    NavigationLink(value: g.key) {
                        HStack {
                            Text(g.code).font(.subheadline.bold().monospaced()).foregroundStyle(Palette.soil)
                            Text(n.headline).font(.subheadline).foregroundStyle(Palette.of(n.weight))
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func section(_ title: String, _ list: [AgendaItem], _ byKey: [UUID: Grub]) -> some View {
        if !list.isEmpty {
            Card(title, systemImage: "calendar") {
                ForEach(list) { item in
                    if let g = byKey[item.grubKey] {
                        NavigationLink(value: g.key) { AgendaRow(grub: g, item: item) }
                            .buttonStyle(.plain)
                        if item.id != list.last?.id { Divider() }
                    }
                }
            }
        }
    }
}

private struct AgendaRow: View {
    let grub: Grub
    let item: AgendaItem

    var body: some View {
        HStack(spacing: 12) {
            GrubAvatar(grub: grub, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(grub.title).font(.subheadline.bold()).foregroundStyle(Palette.soil)
                    Text(grub.species.label).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                Text(what).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            DueBadge(days: item.daysLeft)
        }
        .contentShape(Rectangle())
    }

    private var what: String {
        switch item.kind {
        case .swap(let m): "\(m.label)の交換"
        case .eclosion: "羽化の予定"
        case .feeding: "ゼリーを入れる目安（後食）"
        }
    }
}
