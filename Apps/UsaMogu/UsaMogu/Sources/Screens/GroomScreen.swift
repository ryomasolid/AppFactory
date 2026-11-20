import SwiftData
import SwiftUI

/// 「お手入れ」タブ：換毛期と、ブラッシング・爪切りなどの次の日。
struct GroomScreen: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Bunny.order) private var bunnies: [Bunny]
    @AppStorage(Current.key) private var currentID = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                if let bunny = Current.bunny(in: bunnies, id: currentID) {
                    VStack(alignment: .leading, spacing: 14) {
                        BunnyBar(bunnies: bunnies, currentID: $currentID)
                        molt(bunny)
                        chores(bunny)
                        Text("目安の間隔は、品種の毛の長さ・換毛中かどうか・年齢で変わります。歯や耳で気になることがあれば、うさぎを診られる動物病院へ。")
                            .font(.footnote).foregroundStyle(.secondary)
                            .padding(.horizontal, 4)
                    }
                    .padding(16)
                }
            }
            .background(Tone.cream.ignoresSafeArea())
            .navigationTitle("お手入れ")
        }
    }

    private func molt(_ bunny: Bunny) -> some View {
        let cal = Calendar.current
        let past = (bunny.molts ?? []).filter { $0.endedOn != nil }.sorted { $0.startedOn > $1.startedOn }
        return Box(heading: "換毛期", icon: "wind") {
            if let now = bunny.activeMolt {
                let days = (cal.dateComponents([.day], from: cal.startOfDay(for: now.startedOn), to: cal.startOfDay(for: Date())).day ?? 0) + 1
                Text("換毛中・\(days)日目").font(.title3.bold()).foregroundStyle(Tone.cocoa)
                Text("ブラッシングは毎日。うんちが小さい・毛でつながるときは、牧草を多めに。")
                    .font(.footnote).foregroundStyle(.secondary)
                Button("換毛期が終わった") { now.endedOn = Date() }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("end-molt")
            } else {
                if let last = past.first, let end = last.endedOn {
                    let gap = cal.dateComponents([.day], from: end, to: Date()).day ?? 0
                    Text("前回は\(end.formatted(.dateTime.month().day()))に終わりました（\(gap)日前）。")
                        .font(.subheadline).foregroundStyle(Tone.cocoa)
                } else {
                    Text("毛がたくさん抜けはじめたら記録しましょう。").font(.subheadline).foregroundStyle(Tone.cocoa)
                }
                Text("うさぎはおよそ3か月ごとに毛が生えかわり、春と秋は特に多く抜けます。")
                    .font(.footnote).foregroundStyle(.secondary)
                Button("換毛期が始まった") { context.insert(Molt(startedOn: Date(), bunny: bunny)) }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("start-molt")
            }
            if !past.isEmpty {
                Divider()
                ForEach(past.prefix(4)) { m in
                    HStack {
                        Text("\(m.startedOn.formatted(.dateTime.year().month().day()))〜\(m.endedOn!.formatted(.dateTime.month().day()))")
                        Spacer()
                        Text("\((cal.dateComponents([.day], from: m.startedOn, to: m.endedOn!).day ?? 0) + 1)日間").foregroundStyle(.secondary)
                    }
                    .font(.caption)
                }
            }
        }
    }

    private func chores(_ bunny: Bunny) -> some View {
        let months = Age.months(from: bunny.birthBase, to: Date())
        var last: [GroomKind: Date] = [:]
        for kind in GroomKind.allCases { last[kind] = bunny.lastGrooming(kind) }
        let list = GroomPlan.list(last: last, longCoat: bunny.breed.longCoat, molting: bunny.activeMolt != nil, ageMonths: months, now: Date())
        return VStack(spacing: 10) {
            ForEach(list) { due in
                ChoreCard(due: due) {
                    context.insert(Grooming(kind: due.kind, on: Date(), bunny: bunny))
                }
            }
        }
    }
}

private struct ChoreCard: View {
    let due: GroomPlan.Due
    let done: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: due.kind.symbol)
                .font(.title3)
                .frame(width: 40, height: 40)
                .background((due.isDue ? Tone.carrot : Tone.hay).opacity(0.16), in: Circle())
                .foregroundStyle(due.isDue ? Tone.carrot : Tone.hay)
            VStack(alignment: .leading, spacing: 3) {
                Text(due.kind.label).font(.headline).foregroundStyle(Tone.cocoa)
                Text(status).font(.caption).foregroundStyle(due.daysLeft < 0 ? Tone.berry : .secondary)
            }
            Spacer()
            Button(action: done) {
                Text("やった").font(.subheadline.bold())
            }
            .buttonStyle(.bordered)
            .tint(due.isDue ? Tone.carrot : .secondary)
            .accessibilityIdentifier("done-\(due.kind.rawValue)")
        }
        .padding(14)
        .background(Tone.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var status: String {
        let every = due.everyDays == 1 ? "毎日" : due.everyDays % 30 == 0 ? "\(due.everyDays / 30)か月ごと" : "\(due.everyDays)日ごと"
        let head: String
        if due.last == nil {
            head = "まだ記録なし"
        } else if due.daysLeft < 0 {
            head = "\(-due.daysLeft)日すぎています"
        } else if due.daysLeft == 0 {
            head = "きょう"
        } else {
            head = "あと\(due.daysLeft)日"
        }
        return "\(head)・\(every)"
    }
}
