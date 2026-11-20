import Foundation

/// 「予定」タブに並べる1行。
struct AgendaItem: Identifiable, Equatable {
    enum Kind: Equatable {
        case swap(Medium)
        case eclosion
        case feeding
    }

    let grubKey: UUID
    let kind: Kind
    /// あと何日（マイナスはすぎた日数）。
    let daysLeft: Int

    var id: String {
        switch kind {
        case .swap: "\(grubKey)-swap"
        case .eclosion: "\(grubKey)-eclosion"
        case .feeding: "\(grubKey)-feeding"
        }
    }
}

/// 1頭ぶんの状態（モデルから切りはなした形）。
struct GrubState {
    var key: UUID
    var species: Species
    var stage: Stage
    var stageSince: Date
    var medium: Medium
    var lastSwap: Date?
    var eclosedOn: Date?
    var startedEating: Bool
}

enum Agenda {
    static func items(for g: GrubState, now: Date, calendar: Calendar = .current) -> [AgendaItem] {
        switch g.stage {
        case .l1, .l2, .l3:
            guard let every = SwapPlan.intervalDays(stage: g.stage, medium: g.medium, species: g.species) else { return [] }
            let left = SwapPlan.daysLeft(lastSwap: g.lastSwap, since: g.stageSince, interval: every, now: now, calendar: calendar)
            return [AgendaItem(grubKey: g.key, kind: .swap(g.medium), daysLeft: left)]
        case .pupa:
            let day = Emergence.eclosionDate(pupaSince: g.stageSince, species: g.species, calendar: calendar)
            return [AgendaItem(grubKey: g.key, kind: .eclosion, daysLeft: Emergence.days(from: now, to: day, calendar: calendar))]
        case .adult:
            guard !g.startedEating else { return [] }
            let day = Emergence.feedingDate(eclosedOn: g.eclosedOn ?? g.stageSince, species: g.species, calendar: calendar)
            return [AgendaItem(grubKey: g.key, kind: .feeding, daysLeft: Emergence.days(from: now, to: day, calendar: calendar))]
        case .egg, .prepupa, .gone:
            return []
        }
    }

    /// 近い順（すぎたものが先）。
    static func merged(_ states: [GrubState], now: Date, calendar: Calendar = .current) -> [AgendaItem] {
        states.flatMap { items(for: $0, now: now, calendar: calendar) }.sorted { $0.daysLeft < $1.daysLeft }
    }
}

extension Grub {
    var state: GrubState {
        GrubState(key: key, species: species, stage: stage, stageSince: stageSince, medium: medium, lastSwap: lastSwap?.on, eclosedOn: eclosedOn, startedEating: startedEatingOn != nil)
    }
}
