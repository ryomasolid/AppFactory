import SwiftData
import SwiftUI

/// 「きょう」タブ：ワンタップでおしっこ・うんち・嘔吐を記録し、ふだんとの差と注意を出す。
struct TodayView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Cat.order) private var cats: [Cat]
    @AppStorage(Picked.key) private var selected = ""
    @State private var detail: Deposit?
    @State private var vomiting = false
    @State private var undo: ToiletVisit?
    @State private var waterText = ""
    @FocusState private var typing: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                if let cat = Picked.cat(cats, selected) {
                    VStack(alignment: .leading, spacing: 14) {
                        CatPicker(cats: cats, selected: $selected)
                        let now = Date()
                        let marks = cat.visitMarks
                        let usual = Usual.from(marks, now: now)
                        ForEach(flags(cat, marks: marks, usual: usual, now: now)) { FlagCard(flag: $0) }
                        quickPee(cat)
                        quickOther(cat)
                        summary(marks, usual: usual, now: now)
                        water(cat)
                        todayList(cat, now: now)
                    }
                    .padding(16)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Look.sand.ignoresSafeArea())
            .navigationTitle(Picked.cat(cats, selected).map { "\($0.name)のきょう" } ?? "きょう")
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("閉じる") { typing = false }
                }
            }
            .sheet(item: $detail) { d in
                if let cat = Picked.cat(cats, selected) { VisitSheet(cat: cat, deposit: d) }
            }
            .sheet(isPresented: $vomiting) {
                if let cat = Picked.cat(cats, selected) { VomitSheet(cat: cat) }
            }
            .overlay(alignment: .bottom) { undoBar }
        }
    }

    private func flags(_ cat: Cat, marks: [VisitMark], usual: Usual?, now: Date) -> [Flag] {
        var all = UrineCheck.flags(marks, usual: usual, sex: cat.sex, now: now)
        all += BellyCheck.stoolFlags(marks, now: now)
        all += BellyCheck.vomitFlags((cat.throwups ?? []).map { ($0.at, $0.kind) }, now: now)
        let days = waterSeries(cat, now: now)
        all += BodyCheck.waterFlags(lastDays: days, kg: cat.latestKg, diet: cat.diet)
        return all.sorted { $0.urgency > $1.urgency }
    }

    /// きのうまでの水の量（古い順・記録のある日だけ）。
    private func waterSeries(_ cat: Cat, now: Date) -> [Double] {
        let today = Calendar.current.startOfDay(for: now)
        return (cat.water ?? []).filter { $0.day < today }.sorted { $0.day < $1.day }.map(\.ml)
    }

    private func quickPee(_ cat: Cat) -> some View {
        Tile(label: "おしっこ", icon: "drop.fill") {
            HStack(spacing: 10) {
                ForEach([Deposit.peeSmall, .peeMedium, .peeLarge]) { d in
                    Button { log(d, cat) } label: {
                        VStack(spacing: 6) {
                            Circle().fill(Look.water.opacity(0.85))
                                .frame(width: CGFloat(14 + d.volume * 9), height: CGFloat(14 + d.volume * 9))
                                .frame(height: 44)
                            Text(d.short).font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Look.water.opacity(0.1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(Look.text)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("pee-\(d.short)")
                }
            }
            Text("固まりの大きさで。小＝ピンポン玉より小さい・大＝にぎりこぶしくらい。")
                .font(.caption).foregroundStyle(.secondary)
            Button("血・力み・トイレ以外も記録する") { detail = .peeMedium }
                .font(.footnote)
                .accessibilityIdentifier("pee-detail")
        }
    }

    private func quickOther(_ cat: Cat) -> some View {
        HStack(spacing: 10) {
            Button { detail = .poopNormal } label: {
                Label("うんち", systemImage: "circle.grid.2x1.fill")
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(Look.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .accessibilityIdentifier("add-poop")
            Button { vomiting = true } label: {
                Label("吐いた", systemImage: "exclamationmark.bubble")
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(Look.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .accessibilityIdentifier("add-vomit")
        }
        .font(.subheadline.bold())
        .foregroundStyle(Look.text)
        .buttonStyle(.plain)
    }

    private func summary(_ marks: [VisitMark], usual: Usual?, now: Date) -> some View {
        let cal = Calendar.current
        let today = marks.filter { $0.deposit.isPee && cal.isDate($0.at, inSameDayAs: now) }
        let since = UrineCheck.hoursSinceLast(marks, now: now)
        return HStack(spacing: 10) {
            stat("きょうのおしっこ", "\(today.count)回", usual.map { "ふだん \(Fmt.n($0.peesPerDay))回" } ?? "ふだん：3日分の記録で表示")
            stat("最後のおしっこから", since.map(Fmt.since) ?? "—", since.map { $0 >= 12 ? "トイレを見てみましょう" : "" } ?? "")
        }
    }

    private func stat(_ title: String, _ value: String, _ note: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title2.bold().monospacedDigit()).foregroundStyle(Look.text)
            Text(note).font(.caption2).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Look.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func water(_ cat: Cat) -> some View {
        let today = Calendar.current.startOfDay(for: Date())
        let logged = (cat.water ?? []).first { $0.day == today }
        return Tile(label: "きょう飲んだ水", icon: "cup.and.saucer") {
            HStack(spacing: 8) {
                TextField(logged.map { Fmt.n($0.ml, 0) } ?? "入れた量 − 残った量", text: $waterText)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                    .focused($typing)
                    .accessibilityIdentifier("water-ml")
                Text("ml")
                Button("記録") {
                    guard let ml = Fmt.number(waterText) else { return }
                    if let logged { logged.ml = ml } else { context.insert(WaterDay(day: today, ml: ml, cat: cat)) }
                    waterText = ""
                    typing = false
                }
                .buttonStyle(.bordered)
                .disabled(Fmt.number(waterText) == nil)
                .accessibilityIdentifier("save-water")
            }
            if let ml = logged?.ml, let per = BodyCheck.mlPerKg(ml: ml, kg: cat.latestKg) {
                Text("体重1kgあたり \(Fmt.n(per, 0))ml（\(cat.diet.label)の目安は\(Int(cat.diet.thirstLimit))ml まで）")
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                Text("朝に量って入れ、次の朝に残りを量ると1日の量になります。体重を入れると目安とくらべます。")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func todayList(_ cat: Cat, now: Date) -> some View {
        let cal = Calendar.current
        let visits = (cat.visits ?? []).filter { cal.isDate($0.at, inSameDayAs: now) }.sorted { $0.at > $1.at }
        let ups = (cat.throwups ?? []).filter { cal.isDate($0.at, inSameDayAs: now) }
        return Tile(label: "きょうの記録", icon: "list.bullet") {
            if visits.isEmpty && ups.isEmpty {
                Text("まだありません。トイレを見たら上のボタンを押しましょう。").font(.subheadline).foregroundStyle(.secondary)
            }
            ForEach(visits) { v in
                VisitLine(visit: v)
                    .contextMenu {
                        Button("この記録を消す", systemImage: "trash", role: .destructive) { context.delete(v) }
                    }
            }
            ForEach(ups) { u in
                HStack {
                    Text(u.at.formatted(.dateTime.hour().minute())).font(.caption.monospacedDigit()).foregroundStyle(.secondary).frame(width: 48, alignment: .leading)
                    Text("吐いた（\(u.kind.label)）").font(.subheadline)
                }
                .contextMenu {
                    Button("この記録を消す", systemImage: "trash", role: .destructive) { context.delete(u) }
                }
            }
        }
    }

    @ViewBuilder
    private var undoBar: some View {
        if let v = undo {
            HStack {
                Text("おしっこ（\(v.deposit.short)）を記録しました").font(.subheadline)
                Spacer()
                Button("取り消す") {
                    context.delete(v)
                    undo = nil
                }
                .bold()
            }
            .padding(14)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .task(id: v.persistentModelID) {
                try? await Task.sleep(for: .seconds(4))
                withAnimation { undo = nil }
            }
        }
    }

    private func log(_ d: Deposit, _ cat: Cat) {
        let v = ToiletVisit(at: Date(), deposit: d, cat: cat)
        context.insert(v)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation { undo = v }
        Task { await Reminder.refresh(context) }
    }
}

struct VisitLine: View {
    let visit: ToiletVisit

    var body: some View {
        HStack(spacing: 8) {
            Text(visit.at.formatted(.dateTime.hour().minute())).font(.caption.monospacedDigit()).foregroundStyle(.secondary).frame(width: 48, alignment: .leading)
            Image(systemName: visit.deposit.isPee ? "drop.fill" : "circle.grid.2x1.fill")
                .foregroundStyle(visit.deposit.isPee ? Look.water : Look.honey)
            Text((visit.deposit.isPee ? "おしっこ " : "うんち ") + visit.deposit.short).font(.subheadline)
            if visit.blood { badge("血") }
            if visit.straining { badge("力み") }
            if visit.outside { badge("トイレ外") }
            Spacer()
        }
    }

    private func badge(_ s: String) -> some View {
        Text(s).font(.caption2.bold())
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(Look.alarm.opacity(0.15), in: Capsule())
            .foregroundStyle(Look.alarm)
    }
}
