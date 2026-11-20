import SwiftData
import SwiftUI

/// 「おなか」タブ：うっ滞の見守り・おなかチェック・ごはんの目安・部屋の温度。
struct TummyScreen: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Bunny.order) private var bunnies: [Bunny]
    @Query(sort: \RoomReading.at, order: .reverse) private var rooms: [RoomReading]
    @AppStorage(Current.key) private var currentID = ""
    @State private var checking: Bunny?
    @State private var editing: Bunny?
    @State private var tempText = ""
    @State private var humidText = ""
    @FocusState private var typing: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                if let bunny = Current.bunny(in: bunnies, id: currentID) {
                    content(bunny)
                        .padding(16)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Tone.cream.ignoresSafeArea())
            .navigationTitle("おなか")
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("閉じる") { typing = false }
                }
            }
            .sheet(item: $checking) { CheckSheet(bunny: $0) }
            .sheet(item: $editing) { BunnyForm(bunny: $0) }
        }
    }

    @ViewBuilder
    private func content(_ bunny: Bunny) -> some View {
        let now = Date()
        let checks = bunny.recentChecks
        let snaps = checks.map(\.snapshot)
        let months = Age.months(from: bunny.birthBase, to: now)
        VStack(alignment: .leading, spacing: 14) {
            BunnyBar(bunnies: bunnies, currentID: $currentID)
            profile(bunny, months: months)

            let signals = TummyWatch.signals(snaps, molting: bunny.activeMolt != nil, now: now)
            ForEach(signals) { SignalRow(signal: $0) }

            Button {
                checking = bunny
            } label: {
                Label("おなかチェックをつける", systemImage: "plus.circle.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("open-check")

            stats(snaps, now: now)
            food(bunny, months: months)
            room
            history(checks, now: now)
        }
    }

    private func profile(_ bunny: Bunny, months: Int) -> some View {
        Button { editing = bunny } label: {
            HStack(spacing: 14) {
                BunnyBadge(bunny: bunny, size: 64)
                VStack(alignment: .leading, spacing: 4) {
                    Text(bunny.name).font(.title2.bold()).foregroundStyle(Tone.cocoa)
                    Text("\(bunny.breed.label)・\(Age.text(months: months))")
                        .font(.subheadline).foregroundStyle(.secondary)
                    if let g = bunny.latestGrams {
                        Text(Num.grams(g)).font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if bunny.activeMolt != nil {
                    Text("換毛期").font(.caption.bold())
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Tone.honey.opacity(0.2), in: Capsule())
                        .foregroundStyle(Tone.cocoa)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func stats(_ snaps: [TummySnapshot], now: Date) -> some View {
        let cal = Calendar.current
        let todayCount = snaps.filter { cal.isDate($0.at, inSameDayAs: now) }.count
        let since = TummyWatch.hoursSinceGoodDroppings(snaps, now: now)
        return HStack(spacing: 12) {
            stat("きょうのチェック", value: "\(todayCount)回")
            stat("いいうんちを見てから", value: since.map { $0 < 1 ? "1時間以内" : "\(Int($0))時間" } ?? "—")
        }
    }

    private func stat(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title3.bold().monospacedDigit()).foregroundStyle(Tone.cocoa)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Tone.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func food(_ bunny: Bunny, months: Int) -> some View {
        Box(heading: "1日のごはんの目安", icon: "leaf.fill") {
            HStack(alignment: .firstTextBaseline) {
                Text("ペレット").foregroundStyle(.secondary)
                Spacer()
                if let own = bunny.pelletGramsOverride {
                    Text("\(Num.grams(own))（自分で設定）").bold()
                } else {
                    switch PelletGuide.advice(ageMonths: months, weightGrams: bunny.latestGrams) {
                    case .unlimited: Text("食べ放題").bold()
                    case .grams(let g, let pct): Text("\(Num.grams(g))（体重の\(Num.text(pct))%）").bold()
                    case nil: Text("体重をはかると出ます").foregroundStyle(.secondary)
                    }
                }
            }
            HStack {
                Text("牧草").foregroundStyle(.secondary)
                Spacer()
                Text("いつでも食べ放題").bold()
            }
            Text(PelletGuide.note(ageMonths: months)).font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var room: some View {
        Box(heading: "部屋の温度", icon: "thermometer.medium") {
            if let last = rooms.first {
                HStack(alignment: .firstTextBaseline) {
                    Text("\(Num.text(last.celsius))℃").font(.title.bold().monospacedDigit())
                    if let h = last.humidity { Text("\(Int(h))%").font(.title3.monospacedDigit()) }
                    Spacer()
                    Text(Num.ago(last.at)).font(.caption).foregroundStyle(.secondary)
                }
                .foregroundStyle(Tone.cocoa)
                ForEach(RoomClimate.signals(celsius: last.celsius, humidity: last.humidity)) { SignalRow(signal: $0) }
            }
            HStack(spacing: 8) {
                TextField("温度 ℃", text: $tempText)
                    .keyboardType(.decimalPad)
                    .focused($typing)
                    .accessibilityIdentifier("room-temp")
                TextField("湿度 %", text: $humidText)
                    .keyboardType(.numberPad)
                    .focused($typing)
                    .accessibilityIdentifier("room-humidity")
                Button("記録") {
                    guard let t = Num.read(tempText) else { return }
                    context.insert(RoomReading(celsius: t, humidity: Num.read(humidText)))
                    tempText = ""
                    humidText = ""
                    typing = false
                }
                .buttonStyle(.bordered)
                .disabled(Num.read(tempText) == nil)
                .accessibilityIdentifier("save-room")
            }
            .textFieldStyle(.roundedBorder)
            Text("目安は 18〜24℃・湿度 40〜60%。うさぎは暑さにとても弱い動物です。")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private func history(_ checks: [TummyCheck], now: Date) -> some View {
        let cutoff = Calendar.current.date(byAdding: .day, value: -3, to: now) ?? now
        let recent = checks.filter { $0.at >= cutoff }
        return Box(heading: "さいきんのチェック", icon: "clock") {
            if recent.isEmpty {
                Text("この3日のチェックはまだありません。").font(.subheadline).foregroundStyle(.secondary)
            }
            ForEach(recent) { c in
                CheckLine(check: c)
                    .contextMenu {
                        Button("この記録を消す", systemImage: "trash", role: .destructive) { context.delete(c) }
                    }
                if c.id != recent.last?.id { Divider() }
            }
        }
    }
}

private struct CheckLine: View {
    let check: TummyCheck

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(check.at.formatted(.dateTime.month(.defaultDigits).day().hour().minute()))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 78, alignment: .leading)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    tag("ペレット \(check.appetite.label)", ok: check.appetite == .finished)
                    tag("牧草 \(check.hay.label)", ok: check.hay != .little)
                }
                HStack(spacing: 6) {
                    tag("うんち \(check.droppings.label)", ok: check.droppings.isFine)
                    if check.pee != .normal { tag("おしっこ \(check.pee.label)", ok: false) }
                }
                if !check.memo.isEmpty {
                    Text(check.memo).font(.footnote).foregroundStyle(Tone.cocoa)
                }
                if let data = check.photo, let img = UIImage(data: data) {
                    Image(uiImage: img).resizable().scaledToFill()
                        .frame(width: 120, height: 90)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
        }
    }

    private func tag(_ text: String, ok: Bool) -> some View {
        Text(text)
            .font(.caption)
            .lineLimit(1)
            .padding(.horizontal, 7).padding(.vertical, 3)
            .background((ok ? Tone.hay : Tone.honey).opacity(0.16), in: Capsule())
            .foregroundStyle(Tone.cocoa)
    }
}
