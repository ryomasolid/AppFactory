import Charts
import SwiftData
import SwiftUI

/// 1頭の画面：知らせ・ボタン（交換・見回り・段階）・体重の伸び・記録。
struct GrubDetail: View {
    @Bindable var grub: Grub
    @Environment(\.modelContext) private var context
    @State private var swapping = false
    @State private var patrolling = false
    @State private var advancing = false
    @State private var editing = false

    var body: some View {
        ScrollView {
            let now = Date()
            VStack(alignment: .leading, spacing: 14) {
                header(now: now)
                ForEach(notices(now: now)) { NoticeLine(notice: $0) }
                actions
                schedule(now: now)
                growth
                history
            }
            .padding(16)
        }
        .background(Palette.floor.ignoresSafeArea())
        .navigationTitle(grub.code)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { Button("編集") { editing = true } }
        .sheet(isPresented: $swapping) { SwapSheet(grub: grub) }
        .sheet(isPresented: $patrolling) { PatrolSheet(grub: grub) }
        .sheet(isPresented: $advancing) { StageSheet(grub: grub) }
        .sheet(isPresented: $editing) { GrubForm(grub: grub) }
    }

    private func header(now: Date) -> some View {
        HStack(spacing: 14) {
            GrubAvatar(grub: grub, size: 72)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(grub.title).font(.title2.bold().monospaced()).foregroundStyle(Palette.soil)
                    Text(grub.stage.label).font(.caption.bold())
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Palette.stage(grub.stage).opacity(0.18), in: Capsule())
                        .foregroundStyle(Palette.stage(grub.stage))
                }
                Text(grub.species.label).font(.subheadline).foregroundStyle(.secondary)
                Text([grub.line, "ふ化から\(Dates.months(from: grub.hatchedOn, to: now))か月"].filter { !$0.isEmpty }.joined(separator: "・"))
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func notices(now: Date) -> [Notice] {
        var out: [Notice] = []
        let near = SwapPlan.nearPupation(stage: grub.stage, species: grub.species, hatchedOn: grub.hatchedOn, now: now)
        if let p = grub.lastPatrol, now.timeIntervalSince(p.on) < 14 * 86400 {
            out += PatrolRules.notices(p.reading, stage: grub.stage, nearPupation: near)
        }
        if near, !out.contains(where: { $0.headline == "蛹室を作っています" }) {
            out.append(Notice(weight: .tip, headline: "そろそろ蛹になる時期", body: "\(grub.species.label)はふ化からおよそ\(grub.species.larvaMonths)か月で蛹になります。暴れや蛹室を見たら、ビンは替えずに見守りましょう。"))
        }
        if grub.stage.keepStill {
            out.append(Notice(weight: .tip, headline: "いまは動かさない", body: "前蛹・蛹のあいだはビンを替えず、ゆらさないようにします。"))
        }
        if grub.stage == .adult, grub.startedEatingOn == nil {
            out.append(Notice(weight: .tip, headline: "後食を待つあいだ", body: Emergence.adultNote(species: grub.species)))
        }
        return out.sorted { $0.weight > $1.weight }
    }

    private var actions: some View {
        HStack(spacing: 10) {
            if grub.stage.isFeedingLarva {
                actionButton("ビンを替えた", "arrow.triangle.2.circlepath", id: "do-swap") { swapping = true }
                actionButton("見回り", "eye", id: "do-patrol") { patrolling = true }
            }
            if grub.stage != .gone {
                actionButton("段階を進める", "arrow.up.forward", id: "do-stage") { advancing = true }
            }
        }
    }

    private func actionButton(_ title: String, _ icon: String, id: String, _ run: @escaping () -> Void) -> some View {
        Button(action: run) {
            VStack(spacing: 6) {
                Image(systemName: icon).font(.title3)
                Text(title).font(.caption.bold())
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Palette.sheet, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .foregroundStyle(Palette.bark)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    @ViewBuilder
    private func schedule(now: Date) -> some View {
        let items = Agenda.items(for: grub.state, now: now)
        if let item = items.first {
            Card("次の予定", systemImage: "calendar") {
                HStack {
                    switch item.kind {
                    case .swap(let m):
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(m.label)の交換").font(.headline)
                            Text("次は\(SwapPlan.suggestedSize(stage: grub.stage, species: grub.species, gender: grub.gender).formatted())ccくらいがおすすめ").font(.caption).foregroundStyle(.secondary)
                        }
                    case .eclosion:
                        VStack(alignment: .leading, spacing: 2) {
                            Text("羽化の予定日").font(.headline)
                            Text(Dates.full(Emergence.eclosionDate(pupaSince: grub.stageSince, species: grub.species))).font(.caption).foregroundStyle(.secondary)
                        }
                    case .feeding:
                        VStack(alignment: .leading, spacing: 2) {
                            Text("ゼリーを入れる目安").font(.headline)
                            Text(Dates.full(Emergence.feedingDate(eclosedOn: grub.eclosedOn ?? grub.stageSince, species: grub.species))).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    DueBadge(days: item.daysLeft)
                }
                .foregroundStyle(Palette.soil)
            }
        }
    }

    @ViewBuilder
    private var growth: some View {
        let points = grub.swapLine.compactMap { s in s.grams.map { (s.on, $0) } }
        if !points.isEmpty {
            Card("体重の伸び", systemImage: "chart.line.uptrend.xyaxis") {
                if points.count >= 2 {
                    Chart {
                        ForEach(points, id: \.0) { d, g in
                            LineMark(x: .value("日", d), y: .value("g", g)).foregroundStyle(Palette.leaf)
                            PointMark(x: .value("日", d), y: .value("g", g))
                                .foregroundStyle(Palette.leaf)
                                .annotation(position: .top) { Text(Num.one(g)).font(.caption2.monospacedDigit()).foregroundStyle(.secondary) }
                        }
                    }
                    .frame(height: 180)
                }
                HStack {
                    Text("いちばん重かったとき").foregroundStyle(.secondary)
                    Spacer()
                    Text("\(Num.one(grub.bestGrams ?? 0))g").bold().monospacedDigit()
                }
                .font(.subheadline)
                if let mm = grub.lengthMM {
                    HStack {
                        Text("成虫の大きさ").foregroundStyle(.secondary)
                        Spacer()
                        Text("\(Num.one(mm))mm").bold().monospacedDigit()
                    }
                    .font(.subheadline)
                }
            }
        }
    }

    private var history: some View {
        let swaps = grub.swapLine.reversed().map { HistoryEntry.swap($0) }
        let patrols = (grub.patrols ?? []).map { HistoryEntry.patrol($0) }
        let all = (swaps + patrols).sorted { $0.date > $1.date }
        return Card("記録", systemImage: "list.bullet") {
            if all.isEmpty {
                Text("まだ記録がありません。").font(.subheadline).foregroundStyle(.secondary)
            }
            ForEach(all) { e in
                HStack(alignment: .top) {
                    Text(Dates.short(e.date)).font(.caption.monospacedDigit()).foregroundStyle(.secondary).frame(width: 52, alignment: .leading)
                    Text(e.text).font(.subheadline).foregroundStyle(Palette.soil)
                    Spacer()
                }
                .contextMenu {
                    Button("この記録を消す", systemImage: "trash", role: .destructive) {
                        switch e {
                        case .swap(let s): context.delete(s)
                        case .patrol(let p): context.delete(p)
                        }
                    }
                }
            }
        }
    }
}

private enum HistoryEntry: Identifiable {
    case swap(BottleSwap)
    case patrol(Patrol)

    var id: PersistentIdentifier {
        switch self {
        case .swap(let s): s.persistentModelID
        case .patrol(let p): p.persistentModelID
        }
    }

    var date: Date {
        switch self {
        case .swap(let s): s.on
        case .patrol(let p): p.on
        }
    }

    var text: String {
        switch self {
        case .swap(let s):
            var t = "\(s.medium.label) \(s.sizeCC.formatted())cc に交換"
            if let g = s.grams { t += "・\(Num.one(g))g" }
            if !s.memo.isEmpty { t += "\n\(s.memo)" }
            return t
        case .patrol(let p):
            var marks = ["食痕\(p.eatenPercent)%"]
            if p.water { marks.append("水") }
            if p.wandering { marks.append("暴れ") }
            if p.chamber { marks.append("蛹室") }
            if p.mushroom { marks.append("キノコ") }
            if p.pests { marks.append("ダニ・コバエ") }
            return "見回り：" + marks.joined(separator: "・") + (p.memo.isEmpty ? "" : "\n\(p.memo)")
        }
    }
}
