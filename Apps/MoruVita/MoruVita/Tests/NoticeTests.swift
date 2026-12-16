import Foundation
import Testing
@testable import MoruVita

struct NoticeTests {
    let now = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 10, hour: 21))!

    func ago(_ n: Int, _ h: Int = 9) -> Date {
        Calendar.current.date(bySettingHour: h, minute: 0, second: 0, of: Day.shift(-n, now))!
    }

    func weights(_ list: [Notice]) -> [Notice.Weight] { list.map { $0.weight } }
    func titles(_ list: [Notice]) -> [String] { list.map { $0.title } }

    @Test func need() {
        #expect(Vita.need(grams: 1000, boost: false) == 10)
        #expect(Vita.need(grams: 950, boost: true) == 29)
        #expect(Vita.need(grams: nil, boost: false) == 9)
        #expect(Food.redPepper.mg(20) == 34)
    }

    @Test func vitaminEnough() {
        let ok = (0..<7).reversed().map { Dose(at: ago($0), source: .veggie, food: .redPepper, mg: 12) }
        #expect(Vita.average(ok, now: now) == 12)
        #expect(Vita.metDays(ok, need: 10, now: now) == 7)
        #expect(Vita.notices(ok, need: 10, pelletOpened: nil, now: now).isEmpty)
    }

    @Test func vitaminShort() {
        let low = (0..<7).reversed().map { Dose(at: ago($0), source: .pellet, food: nil, mg: 4) }
        #expect(weights(Vita.notices(low, need: 10, pelletOpened: nil, now: now)) == [.urgent])
        let some = (0..<7).reversed().map { Dose(at: ago($0), source: .veggie, food: .cabbage, mg: 8) }
        #expect(titles(Vita.notices(some, need: 10, pelletOpened: nil, now: now)) == ["ビタミンCが少し足りない"])
        // 記録をはじめて2日目までは平均を出さない。
        #expect(Vita.average([Dose(at: ago(1), source: .tablet, food: nil, mg: 1)], now: now) == nil)
        // 最後の記録から3日。
        let stale = (3..<10).reversed().map { Dose(at: ago($0), source: .veggie, food: .parsley, mg: 30) }
        #expect(titles(Vita.notices(stale, need: 10, pelletOpened: nil, now: now)).first == "ビタミンCの記録が3日ない")
    }

    @Test func vitaminSweetAndPellet() {
        let fruit = (0..<7).reversed().map { Dose(at: ago($0), source: .veggie, food: .strawberry, mg: 12) }
        #expect(titles(Vita.notices(fruit, need: 10, pelletOpened: nil, now: now)) == ["ビタミンCの多くが果物から"])
        #expect(titles(Vita.notices([], need: 10, pelletOpened: ago(95), now: now)) == ["ペレットを開けて95日"])
        #expect(Vita.notices([], need: 10, pelletOpened: ago(30), now: now).isEmpty)
    }

    @Test func heft() {
        let drop = [Gram(at: ago(14), value: 1000), Gram(at: ago(0), value: 890)]
        #expect(Heft.change(drop).map { $0.rounded() } == -11)
        #expect(weights(Heft.notices(drop, now: now)) == [.urgent])
        #expect(weights(Heft.notices([Gram(at: ago(13), value: 1000), Gram(at: ago(0), value: 940)], now: now)) == [.watch])
        #expect(Heft.change([Gram(at: ago(3), value: 1000), Gram(at: ago(0), value: 800)]) == nil)
        #expect(titles(Heft.notices([Gram(at: ago(12), value: 900)], now: now)) == ["体重を量って12日"])
        // 14日前に近いほうを比べる。
        let three = [Gram(at: ago(20), value: 800), Gram(at: ago(14), value: 1000), Gram(at: ago(0), value: 1000)]
        #expect(Heft.change(three) == 0)
    }

    @Test func room() {
        #expect(Room.notices([Air(at: ago(0), temp: 22, humidity: 55)], now: now).isEmpty)
        #expect(weights(Room.notices([Air(at: ago(0), temp: 29, humidity: nil)], now: now)) == [.urgent])
        #expect(weights(Room.notices([Air(at: ago(0), temp: 27, humidity: 75)], now: now)) == [.watch, .watch])
        #expect(weights(Room.notices([Air(at: ago(0), temp: 14, humidity: nil)], now: now)) == [.urgent])
        #expect(Room.notices([Air(at: ago(3), temp: 35, humidity: nil)], now: now).isEmpty)
    }

    @Test func watch() {
        let d = Day.top(now)
        #expect(weights(Watch.notices([Look(day: d, hay: Hay.none, mouth: .fine, skin: .fine, gait: .brisk)], now: now)) == [.urgent])
        #expect(titles(Watch.notices([Look(day: d, hay: .usual, mouth: .drool, skin: nil, gait: .sore)], now: now))
            == ["よだれ・口のまわりがぬれている", "足をかばう・関節がはれている"])
        let slow = [Look(day: Day.shift(-1, d), hay: .little, mouth: nil, skin: nil, gait: .still), Look(day: d, hay: .little, mouth: nil, skin: .itchy, gait: .still)]
        #expect(titles(Watch.notices(slow, now: now)) == ["牧草が少なめの日がつづく", "じっとしている日がつづく", "体をかゆがっている"])
        #expect(Watch.notices([Look(day: Day.shift(-4, d), hay: Hay.none, mouth: nil, skin: nil, gait: nil)], now: now).isEmpty)
        #expect(Look(day: d, hay: .little, mouth: .drool, skin: nil, gait: nil).worst == 2)
    }

    @Test func format() {
        #expect(Fmt.g(950.5) == "950.5g")
        #expect(Fmt.mg(33.6) == "34mg")
        #expect(Fmt.c(24) == "24℃")
        #expect(Fmt.read("９５０") == 950)
        #expect(Fmt.since(Day.shift(-3, now), now: now) == "3日前")
    }
}
