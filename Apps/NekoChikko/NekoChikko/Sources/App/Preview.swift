import Foundation
import SwiftData

/// スクショ用の見本。`-sample` 見本／`-tab N` 最初のタブ／`-sampleAlert` むぎが少量頻尿／`-second` そらを選ぶ
enum Preview {
    private static var a: [String] { ProcessInfo.processInfo.arguments }
    static var on: Bool { a.contains("-sample") }

    static var tab: Int {
        guard let i = a.firstIndex(of: "-tab"), a.indices.contains(i + 1) else { return 0 }
        return Int(a[i + 1]) ?? 0
    }

    @MainActor
    static func stock(_ ctx: ModelContext, now: Date = Date()) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        func t(_ dayBack: Int, _ h: Int, _ m: Int = 0) -> Date {
            cal.date(bySettingHour: h, minute: m, second: 0, of: cal.date(byAdding: .day, value: -dayBack, to: today)!)!
        }
        let alert = a.contains("-sampleAlert")

        let mugi = Cat(name: "むぎ", sex: .male, neutered: true, bornOn: cal.date(byAdding: .year, value: -10, to: today), diet: .dry, order: 0)
        let sora = Cat(name: "そら", sex: .female, neutered: true, bornOn: cal.date(byAdding: .year, value: -3, to: today), diet: .mixed, order: 1)
        ctx.insert(mugi)
        ctx.insert(sora)
        UserDefaults.standard.set((a.contains("-second") ? sora : mugi).key.uuidString, forKey: Picked.key)

        // きのうまでの14日：むぎは1日3回（中・中・大）、2日に1回うんち。
        for d in 1...14 {
            for (h, size) in [(7, Deposit.peeMedium), (14, .peeMedium), (22, .peeLarge)] {
                ctx.insert(ToiletVisit(at: t(d, h, (d * 7) % 50), deposit: size, cat: mugi))
            }
            if d % 2 == 0 { ctx.insert(ToiletVisit(at: t(d, 9), deposit: .poopNormal, cat: mugi)) }
            for h in [8, 19] { ctx.insert(ToiletVisit(at: t(d, h, 20), deposit: .peeMedium, cat: sora)) }
            if d % 2 == 1 { ctx.insert(ToiletVisit(at: t(d, 10), deposit: .poopNormal, cat: sora)) }
            ctx.insert(WaterDay(day: t(d, 0), ml: 190 + Double((d * 13) % 40), cat: mugi))
            ctx.insert(WaterDay(day: t(d, 0), ml: 120 + Double((d * 11) % 30), cat: sora))
        }
        // きょう
        if alert {
            for (h, m) in [(6, 10), (7, 40), (8, 55), (9, 30), (10, 45), (11, 20), (12, 5), (13, 15)] {
                let v = ToiletVisit(at: t(0, h, m), deposit: .peeSmall, cat: mugi)
                if h == 12 { v.straining = true }
                ctx.insert(v)
            }
        } else {
            ctx.insert(ToiletVisit(at: t(0, 7, 5), deposit: .peeMedium, cat: mugi))
            ctx.insert(ToiletVisit(at: t(0, 9, 30), deposit: .poopNormal, cat: mugi))
        }
        ctx.insert(ToiletVisit(at: t(0, 8, 15), deposit: .peeMedium, cat: sora))
        ctx.insert(Throwup(at: t(3, 6), kind: .hairball, cat: mugi))

        // 体重（月1回・半年）。
        for mo in 0...6 {
            let on = cal.date(byAdding: .month, value: -mo, to: today)!
            ctx.insert(BodyWeight(on: on, kg: 5.42 - Double(6 - mo) * 0.0 + (mo == 0 ? -0.06 : 0) + Double(mo % 2) * 0.03, cat: mugi))
            ctx.insert(BodyWeight(on: on, kg: 3.8 + Double(6 - mo) * 0.02, cat: sora))
        }
    }
}
