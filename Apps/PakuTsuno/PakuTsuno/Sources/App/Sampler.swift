import Foundation
import SwiftData

/// スクショ・録画用の見本（保存しない）。
/// `-demo` 見本／`-tab N` 最初のタブ／`-trouble` だいふくがきのう吐き戻し・温度 22℃・床材の水換えおくれ／`-second` ぽんずを選ぶ
enum Sampler {
    private static var args: [String] { ProcessInfo.processInfo.arguments }
    static var on: Bool { args.contains("-demo") }

    static var tab: Int {
        guard let i = args.firstIndex(of: "-tab"), i + 1 < args.count else { return 0 }
        return Int(args[i + 1]) ?? 0
    }

    @MainActor
    static func seed(_ ctx: ModelContext, now: Date = Date()) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        func at(_ n: Int, _ h: Int, _ m: Int = 0) -> Date {
            cal.date(bySettingHour: h, minute: m, second: 0, of: Cal.move(-n, today))!
        }
        let trouble = args.contains("-trouble")
        let hour = cal.component(.hour, from: now)

        let daifuku = Frog(name: "だいふく", line: .bell, bedding: .moss, slot: 0)
        let ponzu = Frog(name: "ぽんず", line: .cranwell, bedding: .water, slot: 1)
        ctx.insert(daifuku)
        ctx.insert(ponzu)
        UserDefaults.standard.set((args.contains("-second") ? ponzu : daifuku).tag.uuidString, forKey: Focus.key)

        // 体重：だいふくは半年でアダルトに。ぽんずは育ちざかり。
        for (i, g) in [42.0, 61, 78, 94, 108, 121, 129].enumerated() {
            ctx.insert(WeighRec(at: at((6 - i) * 28 + 1, 10), grams: g, frog: daifuku))
        }
        for (i, g) in [6.0, 9.5, 14.2, 19.8, 26.5].enumerated() {
            ctx.insert(WeighRec(at: at((4 - i) * 14 + 2, 10), grams: g, frog: ponzu))
        }

        // ごはん：だいふくは週1、ぽんずは4日ごと。
        let big: [Prey] = [.mouse, .pellet, .roach, .pellet]
        for (k, n) in stride(from: 63, through: 0, by: -7).enumerated() where !(n == 0 && hour < 21) {
            ctx.insert(MealRec(at: at(n, 21), prey: big[k % big.count], end: .ate, frog: daifuku))
        }
        if trouble {
            ctx.insert(MealRec(at: at(4, 21), prey: .cricket, end: .refused, frog: daifuku))
            ctx.insert(MealRec(at: at(1, 21), prey: .mouse, end: .vomit, frog: daifuku))
        }
        for (k, n) in stride(from: 40, through: 0, by: -4).enumerated() where !(n == 0 && hour < 21) {
            ctx.insert(MealRec(at: at(n, 21, 10), prey: k % 3 == 0 ? .cricket : .pellet, end: k == 4 ? .refused : .ate, frog: ponzu))
        }

        // 温度：毎朝。
        for n in 0...13 where !(n == 0 && hour < 8) {
            let cold = trouble && n <= 1
            ctx.insert(HeatRec(at: at(n, 8), celsius: cold ? 21.8 + Double(n) * 0.4 : 25.6 + Double((n * 5) % 4) * 0.4, frog: daifuku))
            ctx.insert(HeatRec(at: at(n, 8, 5), celsius: 26.2 + Double((n * 3) % 3) * 0.3, frog: ponzu))
        }

        // 床材：だいふく（水苔）は3日ごと、-trouble は5日前で止まる。ぽんず（水だけ）は毎日。
        for n in stride(from: 29, through: trouble ? 5 : 2, by: -3) {
            ctx.insert(WetRec(at: at(n, 9), frog: daifuku))
        }
        for n in 0...20 where !(n == 0 && hour < 9) {
            ctx.insert(WetRec(at: at(n, 9, 10), frog: ponzu))
        }

        // 脱皮・休眠。
        for n in [52, 33, 15] { ctx.insert(ShedRec(at: at(n, 7), frog: daifuku)) }
        for n in [24, 12, 3] { ctx.insert(ShedRec(at: at(n, 7), frog: ponzu)) }
        ctx.insert(NapRec(from: at(160, 0), to: at(128, 0), frog: daifuku))
    }
}
