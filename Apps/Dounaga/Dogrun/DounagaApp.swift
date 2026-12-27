import SwiftData
import SwiftUI

@main struct DounagaApp: App {
    let box: ModelContainer = {
        do {
            let c = try ModelContainer(for: Pup.self, Page.self, Rest.self, configurations: ModelConfiguration(isStoredInMemoryOnly: Studio.on))
            if Studio.on { Studio.fill(c.mainContext) }
            return c
        } catch { fatalError("保存場所を開けません: \(error)") }
    }()
    var body: some Scene { WindowGroup { House() }.modelContainer(box) }
}

/// 部屋を切りかえる枠。下に部屋の札、その下に広告。
struct House: View {
    @Query(sort: \Pup.order) private var pups: [Pup]
    @AppStorage("chosen") private var chosen = ""
    @AppStorage("bellOn") private var bellOn = false
    @AppStorage("bellMinute") private var bellMinute = 20 * 60
    @Environment(\.scenePhase) private var phase
    @State private var room = Studio.room
    @State private var today = Stamp.today
    @State private var keys = false

    private static let doors = [("きょう", "pawprint.fill"), ("日記", "book.closed.fill"), ("体重", "scalemass.fill"), ("安静と家", "house.fill"), ("設定", "gearshape.fill")]
    private var pup: Pup? { pups.first { $0.uid.uuidString == chosen } ?? pups.first }

    var body: some View {
        VStack(spacing: 0) {
            if let pup {
                NavigationStack {
                    Group {
                        switch room {
                        case 0: TodayRoom(pup: pup, today: today)
                        case 1: DiaryRoom(pup: pup, today: today)
                        case 2: ScaleRoom(pup: pup, today: today)
                        case 3: CareRoom(pup: pup, today: today)
                        default: PrefsRoom(pups: pups, chosen: $chosen)
                        }
                    }
                    .toolbar { if pups.count > 1, room < 4 { ToolbarItem(placement: .topBarTrailing) { switcher } } }
                }
                .id(room)
                if !keys { bar; Kennel() }
            } else {
                Hello()
            }
        }
        .background(Paint.milk.ignoresSafeArea()).tint(Paint.collar).foregroundStyle(Paint.cocoa).fontDesign(.rounded)
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in keys = true }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in keys = false }
        .onChange(of: phase, initial: true) { if phase == .active { today = Stamp.today; WalkBell.reset(on: bellOn, minute: bellMinute, pups: pups) } }
    }

    private var switcher: some View {
        Menu(pup?.name ?? "") { ForEach(pups) { p in Button(p.name) { chosen = p.uid.uuidString } } }
    }

    private var bar: some View {
        HStack(spacing: 0) {
            ForEach(Array(Self.doors.enumerated()), id: \.offset) { n, d in
                Button { room = n } label: {
                    VStack(spacing: 3) { Image(systemName: d.1).font(.system(size: 20)); Text(d.0).font(.system(size: 11, weight: .bold)) }
                        .frame(maxWidth: .infinity, minHeight: 50).foregroundStyle(room == n ? Paint.collar : Paint.latte).contentShape(Rectangle())
                }
                .buttonStyle(.plain).accessibilityIdentifier("door\(n)").accessibilityAddTraits(room == n ? .isSelected : [])
            }
        }
        .padding(.top, 5).background(Paint.card.ignoresSafeArea(edges: .bottom)).overlay(alignment: .top) { Rectangle().fill(Paint.line).frame(height: 1) }
    }
}
