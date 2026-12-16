import Foundation
import SwiftData

/// スクショ・録画用の見本（保存しない）。
/// `-demo` 見本／`-tab N` 最初のタブ／`-worry` むぎのビタミンCが少なく体重が減り・よだれ・湿度高め／`-second` あずきを選ぶ
enum Sample {
    private static var args: [String] { ProcessInfo.processInfo.arguments }
    static var active: Bool { args.contains("-demo") }

    static var firstTab: Int {
        guard let i = args.firstIndex(of: "-tab"), i + 1 < args.count else { return 0 }
        return Int(args[i + 1]) ?? 0
    }

    @MainActor
    static func load(into ctx: ModelContext, now: Date = Date()) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        func at(_ n: Int, _ h: Int, _ m: Int = 0) -> Date {
            cal.date(bySettingHour: h, minute: m, second: 0, of: Day.shift(-n, today))!
        }
        let worry = args.contains("-worry")

        let mugi = Cavy(name: "むぎ", breed: .english, paint: .brownWhite, sex: .boar, order: 0)
        let azuki = Cavy(name: "あずき", breed: .abyssinian, paint: .tricolor, sex: .sow, order: 1)
        ctx.insert(mugi)
        ctx.insert(azuki)
        UserDefaults.standard.set((args.contains("-second") ? azuki : mugi).ident.uuidString, forKey: Focus.key)
        UserDefaults.standard.set(80.0, forKey: Pellet.mgKey)
        UserDefaults.standard.set(at(worry ? 96 : 40, 9).timeIntervalSince1970, forKey: Pellet.openedKey)

        // 体重：週1。-worry はここ2週で 1040g → 930g。
        for w in 0...12 {
            let n = w * 7
            let usual = 1010 + Double(12 - w) * 2.5 + Double((w * 7) % 11)
            let g = worry && w <= 2 ? [930.0, 985, 1040][w] : usual
            ctx.insert(BodyCheck(at: at(n, 8), grams: g, cavy: mugi))
            ctx.insert(BodyCheck(at: at(n, 8, 5), grams: 860 + Double(12 - w) * 1.5 + Double((w * 5) % 9), cavy: azuki))
        }

        // ビタミンC：朝の野菜と夜のペレット。-worry はここ1週間ペレットだけ・少なめ。
        let menu: [(Food, Double)] = [(.redPepper, 15), (.broccoli, 10), (.parsley, 10), (.yellowPepper, 15), (.komatsuna, 20), (.kale, 10), (.greenPepper, 20)]
        for n in 0...20 {
            let (f, g) = menu[n % menu.count]
            let thin = worry && n <= 6
            if !thin {
                ctx.insert(Serving(at: at(n, 8, 10), source: .veggie, food: f, amount: g, mg: f.mg(g), cavy: mugi))
            }
            ctx.insert(Serving(at: at(n, 20), source: .pellet, amount: thin ? 4 : 10, mg: (thin ? 4 : 10) * 0.8, cavy: mugi))
            let (f2, g2) = menu[(n + 3) % menu.count]
            ctx.insert(Serving(at: at(n, 8, 15), source: .veggie, food: f2, amount: g2, mg: f2.mg(g2), cavy: azuki))
            if n % 5 == 2 { ctx.insert(Serving(at: at(n, 15), source: .veggie, food: .strawberry, amount: 5, mg: Food.strawberry.mg(5), cavy: azuki)) }
            ctx.insert(Serving(at: at(n, 20, 5), source: .pellet, amount: 10, mg: 8, cavy: azuki))
        }

        // 室温と湿度：毎日。
        for n in 0...13 {
            let damp = worry && n <= 1
            let t = 22.4 + Double((n * 3) % 5) * 0.4
            let h = damp ? 74.0 + Double(n) : 52 + Double((n * 7) % 9)
            ctx.insert(Climate(at: at(n, n == 0 ? 7 : 21), celsius: t, humidity: h, cavy: mugi))
            ctx.insert(Climate(at: at(n, n == 0 ? 7 : 21, 2), celsius: t + 0.1, humidity: h, cavy: azuki))
        }

        // その日のようす。
        for n in stride(from: 13, through: 0, by: -1) where n % 6 != 4 {
            let d = Daily(day: at(n, 21), cavy: mugi)
            d.hay = worry && n <= 1 ? .little : (n % 3 == 0 ? .plenty : .usual)
            d.mouth = worry && n == 0 ? .drool : (worry && n <= 2 ? .spill : .fine)
            d.skin = .fine
            d.gait = .brisk
            ctx.insert(d)
            let e = Daily(day: at(n, 21), cavy: azuki)
            e.hay = .plenty
            e.mouth = .fine
            e.skin = n == 9 ? .itchy : .fine
            e.gait = n == 8 ? .still : .brisk
            ctx.insert(e)
        }
    }
}
