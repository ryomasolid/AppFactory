import StoreKit
import SwiftData
import SwiftUI

@main
struct KushunChoApp: App {
    private let box: ModelContainer

    init() {
        let schema = Schema([DayPage.self, Remedy.self, Dose.self, Visit.self])
        do {
            box = try ModelContainer(for: schema, configurations: ModelConfiguration(isStoredInMemoryOnly: Demo.on))
        } catch {
            fatalError("記録を開けませんでした: \(error)")
        }
        if Demo.on { Demo.fill(box.mainContext) }
    }

    var body: some Scene {
        WindowGroup { Shell().tint(Hue.sea) }
            .modelContainer(box)
    }
}

struct Shell: View {
    @Environment(\.scenePhase) private var phase
    @Environment(\.requestReview) private var requestReview
    @Query(sort: \DayPage.key) private var pages: [DayPage]
    @Query(sort: \Remedy.made) private var remedies: [Remedy]
    @Query(sort: \Visit.date) private var visits: [Visit]
    @AppStorage("welcomed") private var welcomed = false
    @AppStorage("asked.review") private var askedReview = false
    @State private var tab = Demo.tab
    @State private var today = Ymd.key(Date())
    @State private var ad = PocketTissue()

    var body: some View {
        Group {
            if welcomed || Demo.on { tabs } else { Welcome { withAnimation { welcomed = true } } }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            today = Ymd.key(Date())
        }
        .onChange(of: phase) { _, p in
            today = Ymd.key(Date())
            if p == .background { rebell() }
            // 1週間ぶん記録できた人にだけ、1度だけお願いする。
            if p == .active, !askedReview, !Demo.on, pages.filter({ $0.mark.filled }).count >= 7 {
                askedReview = true
                requestReview()
            }
        }
    }

    private var tabs: some View {
        TabView(selection: $tab) {
            TodayScreen(today: today, openBrief: { tab = 3 }).tissue(ad.unit)
                .tabItem { Label("きょう", systemImage: "nose") }.tag(0)
            LookBackScreen(today: today).tissue(ad.unit)
                .tabItem { Label("ふりかえり", systemImage: "calendar") }.tag(1)
            RemedyScreen(today: today).tissue(ad.unit)
                .tabItem { Label("くすり", systemImage: "pills") }.tag(2)
            BriefScreen(today: today).tissue(ad.unit)
                .tabItem { Label("受診メモ", systemImage: "stethoscope") }.tag(3)
        }
        .task { await ad.open() }
    }

    private func rebell() {
        guard !Demo.on else { return }
        let marks = pages.map(\.mark)
        let filled = marks.contains { $0.key == today && $0.filled }
        let pills = remedies.filter { $0.bell && !$0.resting }.map { Bells.Pill(id: $0.ident.uuidString, name: $0.name, minutes: $0.bellMinutes) }
        let trips = visits.map { Bells.Trip(id: $0.ident.uuidString, date: $0.date, place: $0.place) }
        let onset = UserDefaults.standard.bool(forKey: Pref.onsetOn)
            ? Season.next(today: today, marks: marks, manual: Pref.manualOnset) : nil
        Task { await Bells.reset(filledToday: filled, pills: pills, trips: trips, onset: onset) }
    }
}

struct Welcome: View {
    var done: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Sneezer(level: 3).frame(width: 170, height: 170)
            Text("くしゅん帳").font(.system(.largeTitle, design: .rounded).bold())
            Text("花粉症と鼻炎の毎日を、\nワンタップで残す手帳です。").multilineTextAlignment(.center).foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 14) {
                Label("くしゃみと鼻かみを、押して数える", systemImage: "hand.tap.fill")
                Label("薬を使った回数と、残りの日数", systemImage: "pills.fill")
                Label("受診で見せられる1枚のまとめ", systemImage: "doc.text.fill")
            }
            .font(.callout)
            Spacer()
            Button(action: done) { Text("はじめる").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8) }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("start")
            Text("記録はこの iPhone の中だけに保存します。\nこのアプリは診断や治療をするものではありません。")
                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .padding(28)
        .background(Hue.paper.ignoresSafeArea())
    }
}
