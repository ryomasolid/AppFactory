import SwiftUI

@main
struct TsubuEbiApp: App {
    @StateObject private var shelf: Shelf
    @State private var tab: String
    @StateObject private var bed = Gravel()

    init() {
        let a = ProcessInfo.processInfo.arguments
        _shelf = StateObject(wrappedValue: a.contains("-aquarium") ? Shelf.display(trouble: a.contains("-hotwater")) : Shelf(root: URL.applicationSupportDirectory.appending(path: "tsubuebi")))
        _tab = State(initialValue: a.first { $0.hasPrefix("-tab=") }.map { String($0.dropFirst(5)) } ?? "tank")
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if let tank = shelf.current {
                    TabView(selection: $tab) {
                        TankView(tank: tank).gravel(bed).tabItem { Label("水そう", systemImage: "fish.fill") }.tag("tank")
                        BroodView(tank: tank).gravel(bed).tabItem { Label("抱卵", systemImage: "circle.hexagongrid.fill") }.tag("brood")
                        WaterView(tank: tank).gravel(bed).tabItem { Label("水質", systemImage: "drop.fill") }.tag("water")
                        LogView(tank: tank).gravel(bed).tabItem { Label("日誌", systemImage: "text.book.closed.fill") }.tag("log")
                    }
                    .onAppear { bed.pour() }
                } else { FirstTank() }
            }
            .environmentObject(shelf).tint(Glass.coral).foregroundStyle(.white).preferredColorScheme(.dark)
            .alert("保存できませんでした", isPresented: $shelf.trouble) { Button("OK") {} } message: { Text("iPhone の空き容量をたしかめてください。") }
        }
    }
}

struct FirstTank: View {
    @State private var making = false
    var body: some View {
        ZStack(alignment: .bottom) {
            Aquarium(breed: .redBee, count: 7, berried: 1, lift: 0.56).ignoresSafeArea()
            VStack(spacing: 14) {
                Text("つぶえび").font(.system(size: 50, weight: .heavy))
                Text("ビーシュリンプの、\n抱卵と水の記録帳。").font(.title3).multilineTextAlignment(.center)
                Button("水そうを立ち上げる") { making = true }.buttonStyle(CoralButton()).accessibilityIdentifier("first").padding(.top, 10)
            }
            .padding(26).frame(maxWidth: .infinity).background(Glass.deep.opacity(0.86), in: RoundedRectangle(cornerRadius: 30)).padding(16)
        }
        .sheet(isPresented: $making) { TankForm(tank: nil) }
    }
}
