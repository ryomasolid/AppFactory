import Foundation
import SwiftData

/// スクショ用の見本（メモリの中だけ）。
/// `-demo` 見本を入れる／`-tab N` 最初のタブ／`-second` もちを選ぶ／`-demoLaying` さくらが産卵中（3個目）
enum Sample {
    private static var args: [String] { ProcessInfo.processInfo.arguments }
    static var isOn: Bool { args.contains("-demo") }

    static var startTab: Int {
        guard let i = args.firstIndex(of: "-tab"), i + 1 < args.count else { return 0 }
        return Int(args[i + 1]) ?? 0
    }

    @MainActor
    static func fill(_ ctx: ModelContext, now: Date = Date()) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        func day(_ n: Int, _ h: Int = 9, _ m: Int = 0) -> Date {
            cal.date(bySettingHour: h, minute: m, second: 0, of: Days.add(-n, to: today))!
        }
        let laying = args.contains("-demoLaying")

        let sakura = Bird(name: "さくら", color: .sakura, sex: .female, hatchedOn: cal.date(byAdding: .month, value: -26, to: now), hasNest: true, order: 0)
        let mochi = Bird(name: "もち", color: .white, sex: .male, hatchedOn: cal.date(byAdding: .month, value: -14, to: now), order: 1)
        ctx.insert(sakura)
        ctx.insert(mochi)
        UserDefaults.standard.set((args.contains("-second") ? mochi : sakura).uid.uuidString, forKey: Current.key)
        UserDefaults.standard.set(7 * 60, forKey: Schedule.onKey)
        UserDefaults.standard.set(19 * 60, forKey: Schedule.offKey)

        // 明るい時間：最近は夜ふかしで13時間半ほど。
        for n in 1...28 {
            let late = n <= 12
            ctx.insert(LightLog(day: day(n), onAt: day(n, 6, 40 + n % 3 * 5), offAt: late ? day(n, 20, 10 + n % 4 * 5) : day(n, 19, n % 3 * 10)))
        }
        ctx.insert(LightLog(day: today, onAt: day(0, 6, 50)))

        // さくら：140日前と40日前に産卵。
        let first: [(Int, Shell)] = [(146, .good), (145, .good), (143, .soft), (142, .good), (140, .good)]
        let second: [(Int, Shell)] = [(46, .good), (45, .good), (44, .good), (42, .good), (41, .good), (40, .good)]
        for (n, s) in first + second { ctx.insert(Egg(at: day(n, 7, 30), shell: s, bird: sakura)) }
        if laying {
            for n in [4, 2, 0] { ctx.insert(Egg(at: day(n, 7, 20), bird: sakura)) }
        }
        ctx.insert(Sitting(from: day(140), until: day(118), bird: sakura))
        ctx.insert(Sitting(from: day(40), until: day(19), bird: sakura))

        // 発情のサイン：この1週間はほぼ毎日。
        let recent: [Int: Set<HeatSign>] = [
            0: [.tailUp, .nesting], 1: [.tailUp, .hiding], 2: [.nesting, .hiding], 3: [.tailUp],
            5: [.tailUp, .nesting, .bigDropping], 6: [.hiding], 9: [.nesting], 13: [.tailUp], 16: [.nesting],
        ]
        for (n, s) in recent where !(laying && n == 0) { ctx.insert(SignDay(day: day(n), signs: s, bird: sakura)) }
        for n in stride(from: 50, through: 43, by: -1) { ctx.insert(SignDay(day: day(n), signs: [.tailUp, .nesting, .bigDropping], bird: sakura)) }
        for n in [0, 2, 3, 8, 11] { ctx.insert(SignDay(day: day(n), signs: [.song], bird: mochi)) }

        // 体重。さくらは産卵前にふえる。
        for n in stride(from: 90, through: 0, by: -3) {
            var g = 26.1 + Double(n % 2) * 0.1
            if (40...50).contains(n) { g += 1.8 }
            if n <= 6 { g += 1.2 }
            ctx.insert(Scale(at: day(n, 8), grams: g, bird: sakura))
            ctx.insert(Scale(at: day(n, 8, 5), grams: 24.4 + Double(n % 3) * 0.2 + (n <= 24 ? -0.6 : 0), bird: mochi))
        }

        // 換羽。もちはいま換羽中（24日目）。
        ctx.insert(Moult(from: day(250), until: day(212), bird: sakura))
        ctx.insert(Moult(from: day(80), until: day(44), bird: mochi))
        ctx.insert(Moult(from: day(23), bird: mochi))
        ctx.insert(Moult(from: day(110), until: day(70), bird: sakura))
    }
}
