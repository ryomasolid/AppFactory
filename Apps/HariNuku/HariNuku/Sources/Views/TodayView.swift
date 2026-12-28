import StoreKit
import SwiftData
import SwiftUI

/// 「きょう」タブ：気づき → 温度をはかる → ゆうべの様子 → 体重 → お世話の予定。
struct TodayView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.requestReview) private var requestReview
    @Query(sort: \Hedgehog.position) private var hogs: [Hedgehog]
    @AppStorage(Current.key) private var current = ""
    @AppStorage(Comfort.lowKey) private var low = 24.0
    @AppStorage(Comfort.highKey) private var high = 29.0

    @State private var nightOpen = false
    @State private var gramsText = ""
    @State private var savedNote: String?
    @FocusState private var typing: Bool

    private var hog: Hedgehog? { Current.pick(hogs, current) }
    private var comfort: Comfort { Comfort(low: low, high: max(high, low + 1)) }

    var body: some View {
        NavigationStack {
            ScrollView {
                if let hog {
                    VStack(spacing: 14) {
                        HogSwitcher(hogs: hogs, current: $current)
                        noticeList(hog)
                        TempEntry(hog: hog, comfort: comfort) { flash($0) }
                        nightPanel(hog)
                        AlbumPanel(hog: hog) { nightOpen = true }
                        weightPanel(hog)
                        carePanel(hog)
                    }
                    .padding(16)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Palette.cream.ignoresSafeArea())
            .navigationTitle(hog.map { "\($0.name)のきょう" } ?? "きょう")
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("閉じる") { typing = false }
                }
            }
            .overlay(alignment: .bottom) {
                if let savedNote {
                    Text(savedNote)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .background(.thinMaterial, in: Capsule())
                        .padding(.bottom, 12)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .sheet(isPresented: $nightOpen) {
                if let hog { NightSheet(hog: hog, night: Self.lastNight()) { cheer(hog) } }
            }
        }
    }

    static func lastNight(_ now: Date = Date()) -> Date {
        let cal = Calendar.current
        return cal.date(byAdding: .day, value: -1, to: cal.startOfDay(for: now))!
    }

    private func flash(_ text: String) {
        withAnimation { savedNote = text }
        Task {
            try? await Task.sleep(for: .seconds(2))
            withAnimation { if savedNote == text { savedNote = nil } }
        }
    }

    /// 記録を保存した直後、元気なときにだけ評価をお願いする。
    private func cheer(_ hog: Hedgehog) {
        let args = ProcessInfo.processInfo.arguments
        guard !args.contains("-noAds"), !Sample.isOn else { return }
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        guard Cheer.isGoodMoment(
            nights: hog.nightFacts,
            hasUrgent: notices(hog).contains { $0.level == .urgent },
            askedVersion: UserDefaults.standard.string(forKey: Cheer.key),
            version: version
        ) else { return }
        UserDefaults.standard.set(version, forKey: Cheer.key)
        Task {
            try? await Task.sleep(for: .seconds(1.2))
            requestReview()
        }
    }

    // MARK: - 気づき

    private func notices(_ hog: Hedgehog) -> [Notice] {
        (Warmth.notices(hog.temps, comfort: comfort)
            + Appetite.notices(hog.nightFacts)
            + Weight.notices(hog.grams, months: hog.months)
            + CarePlan.notices(CarePlan.slots(lastDone: hog.lastCare))).ranked
    }

    @ViewBuilder
    private func noticeList(_ hog: Hedgehog) -> some View {
        let all = notices(hog)
        if all.isEmpty {
            Panel {
                Label("きょうは気になることはありません", systemImage: "checkmark.seal.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Palette.leaf)
            }
        } else {
            VStack(spacing: 8) {
                ForEach(all) { NoticeRow(notice: $0) }
            }
        }
    }

    // MARK: - ゆうべ

    private func nightPanel(_ hog: Hedgehog) -> some View {
        let night = Self.lastNight()
        let note = (hog.nights ?? []).first { Calendar.current.isDate($0.night, inSameDayAs: night) }
        return Panel(title: "ゆうべの様子", symbol: "moon.stars") {
            if let note {
                let f = note.fact
                let base = Appetite.usual(hog.nightFacts.filter { $0.night < night }, before: night)
                HStack(spacing: 0) {
                    stat("食べた", Fmt.g(f.ate), base.map { "ふだん \(Fmt.g($0))" })
                    stat("虫", "\(f.worms)匹", nil)
                    stat("回し車", f.wheel.label, nil)
                    stat("うんち", f.poop.label, nil)
                }
                Button("直す") { nightOpen = true }.font(.footnote)
            } else {
                Text("あげた量と残った量、うんち、回し車を朝にまとめてつけます。")
                    .font(.footnote).foregroundStyle(.secondary)
                Button { nightOpen = true } label: {
                    Label("ゆうべの様子をつける", systemImage: "square.and.pencil")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("open-night")
            }
        }
    }

    private func stat(_ label: String, _ value: String, _ sub: String?) -> some View {
        VStack(spacing: 2) {
            Text(label).font(.caption2).foregroundStyle(.secondary)
            Text(value).font(.subheadline.weight(.semibold)).foregroundStyle(Palette.ink).minimumScaleFactor(0.7).lineLimit(1)
            Text(sub ?? " ").font(.caption2).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - 体重

    private func weightPanel(_ hog: Hedgehog) -> some View {
        Panel(title: "体重", symbol: "scalemass") {
            if let last = hog.grams.last {
                HStack(alignment: .firstTextBaseline) {
                    Text(Fmt.g(last.g)).font(.title2.bold()).foregroundStyle(Palette.ink)
                    Text(Fmt.day(last.on)).font(.footnote).foregroundStyle(.secondary)
                    Spacer()
                    if let w = Weight.weekChange(hog.grams) {
                        Text("1週間 \(Weight.pct(w.ratio))")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(w.ratio <= -0.05 ? Palette.ember : .secondary)
                    }
                }
            }
            HStack {
                TextField("きょうの体重", text: $gramsText)
                    .keyboardType(.decimalPad)
                    .focused($typing)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("grams")
                Text("g").foregroundStyle(.secondary)
                Button("記録") {
                    guard let g = Fmt.parse(gramsText), g > 30, g < 2000 else { return }
                    context.insert(Weighing(grams: g, hog: hog))
                    gramsText = ""
                    typing = false
                    flash("体重 \(Fmt.g(g)) を記録しました")
                }
                .buttonStyle(.borderedProminent)
                .disabled(Fmt.parse(gramsText) == nil)
                .accessibilityIdentifier("save-grams")
            }
        }
    }

    // MARK: - お世話

    private func carePanel(_ hog: Hedgehog) -> some View {
        let slots = CarePlan.slots(lastDone: hog.lastCare)
            .filter { $0.due != nil }
            .sorted { ($0.daysLeft() ?? 0) < ($1.daysLeft() ?? 0) }
            .prefix(3)
        return Panel(title: "次のお世話", symbol: "calendar") {
            if slots.isEmpty {
                Text("「お世話」タブで、爪切りやおふろの日を記録すると、次の日がここに出ます。")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            ForEach(Array(slots)) { s in
                HStack {
                    Image(systemName: s.kind.symbol).frame(width: 22).foregroundStyle(Palette.acorn)
                    Text(s.kind.label).foregroundStyle(Palette.ink)
                    Spacer()
                    DueText(days: s.daysLeft() ?? 0)
                }
                .font(.subheadline)
            }
        }
    }
}

struct DueText: View {
    let days: Int

    var body: some View {
        Group {
            if days < 0 {
                Text("\(-days)日すぎ").foregroundStyle(Palette.ember)
            } else if days == 0 {
                Text("きょう").foregroundStyle(Palette.amber)
            } else {
                Text("あと\(days)日").foregroundStyle(.secondary)
            }
        }
        .font(.subheadline.weight(.semibold))
    }
}
