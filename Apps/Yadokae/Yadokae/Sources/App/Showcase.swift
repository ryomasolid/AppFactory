import Foundation
import SwiftData

/// スクショ・録画用の見本（保存しない）。
/// `-demo` 見本／`-tab N` 最初のタブ／`-dry` 湿度が下がった・海水が3日前・こはくが貝から出ている
enum Showcase {
    private static var args: [String] { ProcessInfo.processInfo.arguments }
    static var on: Bool { args.contains("-demo") }

    static var tab: Int {
        guard let i = args.firstIndex(of: "-tab"), i + 1 < args.count else { return 0 }
        return Int(args[i + 1]) ?? 0
    }

    @MainActor
    static func build(_ ctx: ModelContext, now: Date = Date()) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        func at(_ n: Int, _ h: Int, _ m: Int = 0) -> Date {
            cal.date(bySettingHour: h, minute: m, second: 0, of: Days.plus(-n, today))!
        }
        let dry = args.contains("-dry")
        let hour = cal.component(.hour, from: now)

        let home = Habitat(title: "60cm ケース", sandDepth: 15, spareShells: 7, rank: 0)
        ctx.insert(home)
        UserDefaults.standard.set(home.key.uuidString, forKey: Current.key)
        let sango = Yado(name: "さんご", kind: .purple, size: .large, rank: 0, home: home)
        let kohaku = Yado(name: "こはく", kind: .crying, size: .medium, rank: 1, home: home)
        let mame = Yado(name: "まめ", kind: .small, size: .small, rank: 2, home: home)
        [sango, kohaku, mame].forEach { ctx.insert($0) }

        // 温度・湿度：朝と夜。-dry はここ2日 暖房で乾いた。
        for n in 0...13 {
            for (h, t, w) in [(8, 25.2, 76.0), (21, 26.4, 74.0)] where !(n == 0 && h > hour) {
                let low = dry && n <= 1
                let wv = low ? 58 + Double(n) * 3 : w + Double((n * 7 + h) % 5)
                ctx.insert(AirLog(at: at(n, h), temp: t + Double((n * 3) % 4) * 0.3, humid: wv, home: home))
            }
        }

        // 水皿：毎晩（-dry は海水が3日前で止まっている）。
        for n in 0...20 where !(n == 0 && hour < 20) {
            let which: Dish = dry && n < 3 ? .fresh : .both
            ctx.insert(DishLog(at: at(n, 20), which: which, home: home))
        }

        // ごはん：毎夕、日替わり。
        let menus: [Bite] = [.pellet, .fruit, .veggie, .pellet, .fish, .fruit, .nuts]
        for n in 0...20 where !(n == 0 && hour < 19) {
            ctx.insert(SnackLog(at: at(n, 19), menu: menus[n % menus.count], home: home))
        }

        // 脱皮：さんごは前回 41日。まめは いま潜って12日目。
        ctx.insert(DigLog(down: at(120, 22), up: at(79, 7), yado: sango))
        ctx.insert(DigLog(down: at(70, 22), up: at(38, 7), yado: kohaku))
        ctx.insert(DigLog(down: at(12, 23), up: nil, yado: mame))
        ctx.insert(DigLog(down: at(95, 23), up: at(72, 6), yado: mame))

        // 引っ越し。
        for (n, y) in [(76, sango), (36, kohaku), (30, kohaku), (5, sango)] {
            ctx.insert(ShellLog(at: at(n, 6), yado: y))
        }

        // ようす。
        for n in stride(from: 13, through: 0, by: -1) where n % 5 != 4 {
            for y in [sango, kohaku] {
                let p = PeekLog(day: at(n, 21), yado: y)
                p.feeler = .busy
                p.leg = dry && y === kohaku && n == 0 ? .naked : (y === kohaku && n == 6 ? .lost : .whole)
                p.mood = n % 3 == 1 ? .hiding : .roaming
                ctx.insert(p)
            }
        }
    }
}
