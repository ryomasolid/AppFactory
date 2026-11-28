import Foundation
import SwiftData

/// スクショ用の見本（メモリだけ）。
/// `-demo` 見本／`-tab N` 最初のタブ／`-calm` 治療中の子なし／`-symptom` ようすの画面を開く（白い点・ヒレをたたむ）
enum Demo {
    private static var args: [String] { ProcessInfo.processInfo.arguments }
    static var on: Bool { args.contains("-demo") }

    static var tab: Int {
        guard let i = args.firstIndex(of: "-tab"), i + 1 < args.count else { return 0 }
        return Int(args[i + 1]) ?? 0
    }

    static var symptomSheet: Bool { on && args.contains("-symptom") }

    @MainActor
    static func seed(_ ctx: ModelContext, now: Date = Date()) {
        let cal = Calendar.current
        func ago(_ n: Int, _ h: Int = 19) -> Date {
            cal.date(bySettingHour: h, minute: 0, second: 0, of: Cal.plus(-n, cal.startOfDay(for: now)))!
        }

        let main = Tank(title: "リビングの60cm水槽", liters: 57, everyDays: 7, rank: 0)
        let bucket = Tank(title: "治療用バケツ", liters: 10, forCare: true, everyDays: 3, rank: 1)
        ctx.insert(main)
        ctx.insert(bucket)
        for n in [27, 20, 13, 6] { ctx.insert(WaterChange(at: ago(n, 10), share: 0.33, tank: main)) }

        let fuku = Goldfish(name: "ふく", breed: .ryukin, since: cal.date(byAdding: .month, value: -20, to: now), tank: bucket, rank: 0)
        let kin = Goldfish(name: "きんちゃん", breed: .ranchu, since: cal.date(byAdding: .month, value: -30, to: now), tank: main, rank: 1)
        let beni = Goldfish(name: "べに", breed: .wakin, since: cal.date(byAdding: .month, value: -9, to: now), tank: main, rank: 2)
        [fuku, kin, beni].forEach(ctx.insert)

        // きんちゃん：40日前に転覆病（治った）。
        let past = Treatment(startedOn: ago(46), illness: .swimBladder, saltPercent: 0.3, targetTemp: 25, fasting: true, liters: 10, fish: kin)
        past.endedOn = ago(39)
        past.result = .cured
        ctx.insert(past)
        ctx.insert(SymptomNote(at: ago(47), symptoms: [.upsideDown, .noFood], fish: kin))
        // べに：半年前に尾ぐされ。
        let rot = Treatment(startedOn: ago(150), illness: .finRot, saltPercent: 0.5, medicine: "グリーンFゴールド顆粒", dosePer10L: 0.5, doseUnit: "g", liters: 10, fish: beni)
        rot.endedOn = ago(141)
        rot.result = .cured
        ctx.insert(rot)

        guard !args.contains("-calm") else { return }
        // ふく：白点病の4日目。0.5% 塩水浴＋28℃。
        ctx.insert(SymptomNote(at: ago(4, 8), symptoms: [.whiteDots, .clamped], memo: "胸ビレに白い点が5〜6こ", fish: fuku))
        let cure = Treatment(startedOn: ago(3, 9), illness: .whiteSpot, saltPercent: 0.5, targetTemp: 28, fasting: true, liters: 10, fish: fuku)
        ctx.insert(cure)
        let days: [(Int, Double, Bool, Mood)] = [(3, 24.5, false, .same), (2, 26.0, false, .same), (1, 27.5, false, .better), (0, 28.0, false, .better)]
        for (n, t, ch, m) in days {
            let d = CareDay(day: ago(n), treatment: cure)
            d.temp = t
            d.changedWater = ch
            d.mood = m
            d.ate = false
            ctx.insert(d)
        }
    }
}
