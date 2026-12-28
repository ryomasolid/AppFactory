import SwiftUI

@main
struct KorotamaApp: App {
    @State private var coop: CoopBook
    @State private var room: Room
    @State private var post = Signpost()

    enum Room: Int { case eggs, calendar, flock, hatch }

    init() {
        let a = ProcessInfo.processInfo.arguments
        let book = a.contains("-mihonGoya") ? CoopBook.sample(worry: a.contains("-shinpai")) : CoopBook(folder: .documentsDirectory)
        _coop = State(initialValue: book)
        let n = a.firstIndex(of: "-heya").flatMap { a.indices.contains($0 + 1) ? Int(a[$0 + 1]) : nil } ?? 0
        _room = State(initialValue: Room(rawValue: n) ?? .eggs)
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if coop.data.quails.isEmpty { Hello() } else {
                    TabView(selection: $room) {
                        WithSign { EggRoom() }.tabItem { Label("たまご", systemImage: "oval.portrait.fill") }.tag(Room.eggs)
                        WithSign { CalendarRoom() }.tabItem { Label("こよみ", systemImage: "calendar") }.tag(Room.calendar)
                        WithSign { FlockRoom() }.tabItem { Label("うずら", systemImage: "bird.fill") }.tag(Room.flock)
                        WithSign { HatchRoom() }.tabItem { Label("ふ化", systemImage: "timer") }.tag(Room.hatch)
                    }
                    .environment(post)
                    .onAppear { post.stand() }
                }
            }
            .environment(coop).tint(Straw.indigo).foregroundStyle(Straw.ink)
            .alert("保存できませんでした", isPresented: $coop.failed) { Button("OK") {} } message: { Text("iPhone の空き容量をたしかめてください。") }
        }
    }
}

struct Hello: View {
    @State private var adding = false
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Spacer()
            HStack(alignment: .bottom, spacing: 4) { QuailArt(coat: .wild).frame(width: 190, height: 190); EggArt(kind: .good, seed: 7).frame(width: 52, height: 66); EggArt(kind: .good, seed: 22).frame(width: 52, height: 66).rotationEffect(.degrees(12)) }
            Text("ころたま").font(.system(size: 52, weight: .black))
            Text("きょうのたまごと、\nうずらたちの毎日を残そう。").font(.title3.weight(.medium)).lineSpacing(5)
            Spacer()
            Button("うずらを登録する") { adding = true }.buttonStyle(YolkButton()).accessibilityIdentifier("hello")
        }
        .padding(28).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).background(Straw.mist)
        .sheet(isPresented: $adding) { QuailForm(quail: nil) }
    }
}
