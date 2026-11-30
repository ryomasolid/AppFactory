import Foundation
import SwiftData

/// スクショ・録画用の見本（保存しない）。
/// `-demo` 見本／`-tab N` 最初のタブ／`-sick` もちのエラが縮む・水温高め・2回食べない／`-second` きなこを選ぶ
enum Demo {
    private static var args: [String] { ProcessInfo.processInfo.arguments }
    static var on: Bool { args.contains("-demo") }

    static var firstTab: Int {
        guard let i = args.firstIndex(of: "-tab"), i + 1 < args.count else { return 0 }
        return Int(args[i + 1]) ?? 0
    }

    @MainActor
    static func load(_ ctx: ModelContext, now: Date = Date()) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        func at(_ n: Int, _ h: Int, _ m: Int = 0) -> Date {
            cal.date(bySettingHour: h, minute: m, second: 0, of: Day.shift(-n, today))!
        }
        let sick = args.contains("-sick")
        let hour = cal.component(.hour, from: now)

        let mochi = Upa(name: "もち", morph: .leucistic, length: 16.5, floor: .bare, cooler: false, position: 0)
        let kinako = Upa(name: "きなこ", morph: .gold, length: 6, floor: .sand, cooler: false, position: 1)
        ctx.insert(mochi)
        ctx.insert(kinako)
        UserDefaults.standard.set((args.contains("-second") ? kinako : mochi).uid.uuidString, forKey: Pick.key)

        // 全長：月に1回。
        for (i, cm) in [16.5, 17.6, 18.7, 19.5, 20.3, 21.0].enumerated() {
            ctx.insert(Measure(at: at((5 - i) * 30 + 2, 10), cm: cm, upa: mochi))
        }
        for (i, cm) in [6.0, 7.8, 9.6, 11.2, 12.4].enumerated() {
            ctx.insert(Measure(at: at((4 - i) * 30 + 4, 10), cm: cm, upa: kinako))
        }

        // 水温：毎朝と夕方。-sick はここ3日 暖房の効いた部屋で高め。
        for n in 0...13 {
            for (h, base) in [(8, 16.2), (18, 17.4)] where !(n == 0 && h > hour) {
                let hot = sick && n <= 2
                let v = hot ? 22.6 + Double(2 - n) * 0.4 + (h == 18 ? 0.5 : 0) : base + Double((n * 5 + h) % 4) * 0.3
                ctx.insert(Reading(at: at(n, h), celsius: v, upa: mochi))
                ctx.insert(Reading(at: at(n, h, 5), celsius: base + 0.6 + Double((n * 3) % 3) * 0.2, upa: kinako))
            }
        }

        // ごはん：もちは3日に1回、きなこは2日に1回。-sick はもちが2回つづけて食べない。
        for n in stride(from: 27, through: 0, by: -3) where !(n == 0 && hour < 19) {
            let refuse = sick && n <= 3
            ctx.insert(Feeding(at: at(n, 19), food: n % 9 == 0 ? .earthworm : .pellet, ate: !refuse, upa: mochi))
        }
        if sick { ctx.insert(Feeding(at: at(1, 19), food: .bloodworm, ate: false, upa: mochi)) }
        for n in stride(from: 26, through: 0, by: -2) where !(n == 0 && hour < 19) {
            ctx.insert(Feeding(at: at(n, 19, 10), food: n % 6 == 0 ? .bloodworm : .pellet, upa: kinako))
        }

        // 水換え：週1回 1/3。フン取りはごはんの翌朝。
        for n in [28, 21, 14, 7, 1] {
            ctx.insert(Refill(at: at(n, 10), share: n == 14 ? .half : .third, upa: mochi))
            ctx.insert(Refill(at: at(n, 10, 30), share: .third, upa: kinako))
        }
        for n in stride(from: 26, through: 0, by: -3) where !(n == 0 && hour < 9) {
            ctx.insert(Scoop(at: at(n, 9), upa: mochi))
        }
        for n in stride(from: 25, through: 1, by: -2) {
            ctx.insert(Scoop(at: at(n, 9), upa: kinako))
        }

        // エラ・からだ・ようす。
        for n in stride(from: 13, through: 0, by: -1) where n % 4 != 2 {
            let c = GillCheck(day: at(n, 9), upa: mochi)
            c.gill = sick && n <= 1 ? .thin : n == 9 ? .curled : .fluffy
            c.hide = .smooth
            c.move = sick && n == 0 ? .gulping : .calm
            ctx.insert(c)
            let k = GillCheck(day: at(n, 9), upa: kinako)
            k.gill = .fluffy
            k.hide = n == 8 ? .scratch : .smooth
            k.move = .calm
            ctx.insert(k)
        }
    }
}
