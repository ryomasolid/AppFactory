import Foundation
import SwiftData

/// スクリーンショットの見本。
/// `-sample` 見本を入れる／`-tab N` 最初のタブ／`-samplePhotos <フォルダ>` 写真（face.jpg）／`-sampleMolt` もちが換毛中・うんちが小さい／`-pickSecond` 2羽目（きなこ）を開く
enum Demo {
    private static var args: [String] { ProcessInfo.processInfo.arguments }
    static var isOn: Bool { args.contains("-sample") }

    static var firstTab: Int {
        guard let i = args.firstIndex(of: "-tab"), args.indices.contains(i + 1) else { return 0 }
        return Int(args[i + 1]) ?? 0
    }

    private static func picture(_ name: String) -> Data? {
        guard let i = args.firstIndex(of: "-samplePhotos"), args.indices.contains(i + 1) else { return nil }
        return try? Data(contentsOf: URL(fileURLWithPath: args[i + 1]).appending(path: "\(name).jpg"))
    }

    @MainActor
    static func load(into context: ModelContext, now: Date = Date()) {
        let cal = Calendar.current
        let midnight = cal.startOfDay(for: now)
        func at(_ daysBack: Int, _ hour: Int, _ minute: Int = 0) -> Date {
            let d = cal.date(byAdding: .day, value: -daysBack, to: midnight)!
            return cal.date(bySettingHour: hour, minute: minute, second: 0, of: d)!
        }
        let molt = args.contains("-sampleMolt")

        let mochi = Bunny(name: "もち", breed: .hollandLop, sex: .doe, bornOn: cal.date(byAdding: .month, value: -40, to: midnight), cameOn: cal.date(byAdding: .month, value: -37, to: midnight)!, order: 0)
        mochi.neutered = true
        mochi.photo = picture("face")
        let kinako = Bunny(name: "きなこ", breed: .netherlandDwarf, sex: .buck, bornOn: cal.date(byAdding: .month, value: -4, to: midnight), cameOn: cal.date(byAdding: .day, value: -40, to: midnight)!, order: 1)
        context.insert(mochi)
        context.insert(kinako)
        UserDefaults.standard.set((args.contains("-pickSecond") ? kinako : mochi).key.uuidString, forKey: Current.key)

        // もち：半年ぶんの体重（週1回）。
        for week in stride(from: 26, through: 0, by: -1) {
            let wave = sin(Double(week) / 3) * 18
            var g = 1620 + wave
            if molt, week <= 2 { g -= Double(3 - week) * 25 }
            context.insert(Weighing(on: at(week * 7, 8), grams: g.rounded(), bunny: mochi))
        }
        // おなかチェック（朝8時・夜21時）。
        for d in stride(from: 6, through: 0, by: -1) {
            for hour in [8, 21] where !(d == 0 && hour == 21) {
                let c = TummyCheck(at: at(d, hour), appetite: .finished, hay: d % 3 == 0 ? .plenty : .usual, droppings: d % 2 == 0 ? .plenty : .normal, bunny: mochi)
                if molt, d == 0 || (d == 1 && hour == 21) {
                    c.droppings = d == 0 ? .chained : .small
                    c.hay = .little
                    c.appetite = .leftSome
                }
                context.insert(c)
            }
        }
        if let today = (mochi.checks ?? []).max(by: { $0.at < $1.at }) {
            today.memo = molt ? "ケージの床に毛がいっぱい。" : "朝いちばんに牧草をもりもり。"
        }
        let groomed: [(GroomKind, Int)] = [(.brushing, molt ? 1 : 3), (.nails, 26), (.teeth, 5), (.scentGland, 33), (.ears, 9), (.vet, 150)]
        for (kind, back) in groomed { context.insert(Grooming(kind: kind, on: at(back, 20), bunny: mochi)) }
        if molt { context.insert(Molt(startedOn: at(6, 9), bunny: mochi)) }

        // きなこ：お迎え40日・成長中。
        for week in stride(from: 5, through: 0, by: -1) {
            context.insert(Weighing(on: at(week * 7, 8), grams: Double(620 - week * 45), bunny: kinako))
        }
        for d in stride(from: 2, through: 0, by: -1) {
            context.insert(TummyCheck(at: at(d, 8, 30), appetite: .finished, hay: .plenty, droppings: .plenty, bunny: kinako))
        }
        context.insert(Grooming(kind: .nails, on: at(20, 20), bunny: kinako))
        context.insert(Grooming(kind: .brushing, on: at(2, 20), bunny: kinako))

        context.insert(RoomReading(at: at(0, 8), celsius: 22.5, humidity: 52))
    }
}
