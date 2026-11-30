import Foundation
import Testing
@testable import Yadokae

struct RulesTests {
    let now = Calendar.current.date(from: DateComponents(year: 2026, month: 8, day: 10, hour: 21))!

    func past(_ n: Int, _ h: Int = 20) -> Date {
        Calendar.current.date(bySettingHour: h, minute: 0, second: 0, of: Days.plus(-n, now))!
    }

    @Test func air() {
        #expect(Air.signs([AirMark(at: past(0), temp: 26, humid: 75)], now: now).isEmpty)
        #expect(Air.signs([AirMark(at: past(0), temp: 26, humid: 55)], now: now).map(\.tone) == [.danger])
        #expect(Air.signs([AirMark(at: past(0), temp: 26, humid: 65)], now: now).map(\.head) == ["湿度 65%・低め"])
        #expect(Air.signs([AirMark(at: past(0), temp: 26, humid: 95)], now: now).map(\.tone) == [.info])
        #expect(Air.signs([AirMark(at: past(0), temp: 19, humid: 75)], now: now).map(\.tone) == [.danger])
        #expect(Air.signs([AirMark(at: past(0), temp: 29, humid: 75)], now: now).map(\.tone) == [.care])
        #expect(Air.signs([AirMark(at: past(4), temp: 10, humid: 30)], now: now).isEmpty)
    }

    @Test func water() {
        #expect(Water.signs([], now: now).isEmpty)
        #expect(Water.signs([DishMark(at: past(0), which: .both)], now: now).isEmpty)
        let fresh = [DishMark(at: past(3), which: .both), DishMark(at: past(0), which: .fresh)]
        #expect(Water.signs(fresh, now: now).map(\.head) == ["海水は3日前にかえたまま"])
        #expect(Water.signs([DishMark(at: past(5), which: .both)], now: now).map(\.tone) == [.danger, .danger])
        #expect(Water.signs([DishMark(at: past(0), which: .fresh)], now: now).map(\.head) == ["海水の記録がありません"])
        #expect(Water.since(fresh, salt: false, now: now) == 0)
    }

    @Test func feed() {
        #expect(Feed.signs([SnackMark(at: past(3), menu: .fruit)], now: now).map(\.head) == ["ごはんから3日"])
        let same = (0..<6).map { SnackMark(at: past(5 - $0), menu: .pellet) }
        #expect(Feed.signs(same, now: now).map(\.head) == ["1週間おなじごはん"])
        let noFish = (0..<8).map { SnackMark(at: past(7 - $0), menu: $0 % 2 == 0 ? .fruit : .veggie) }
        #expect(Feed.signs(noFish, now: now).map(\.head) == ["2週間たんぱく質なし"])
        let mixed = noFish + [SnackMark(at: past(0, 21), menu: .fish)]
        #expect(Feed.signs(mixed, now: now).isEmpty)
    }

    @Test func setup() {
        #expect(Setup.signs(depth: 15, spare: 6, sizes: [.large, .small]).isEmpty)
        #expect(Setup.signs(depth: 8, spare: 6, sizes: [.medium]).map(\.head) == ["砂が浅め（8cm）"])
        #expect(Setup.signs(depth: 20, spare: 2, sizes: [.small, .small]).map(\.tone) == [.info])
        #expect(Setup.signs(depth: 0, spare: 0, sizes: []).isEmpty)
    }

    @Test func crab() {
        let digging = [DigMark(down: past(90), up: past(60)), DigMark(down: past(12), up: nil)]
        #expect(Crab.buried(digging, now: now) == 12)
        #expect(Crab.spans(digging) == [30])
        #expect(Crab.signs(name: "さんご", digs: digging, shells: [], peeks: [], now: now).map(\.head) == ["さんごは脱皮中（12日目）"])
        let long = [DigMark(down: past(65), up: nil)]
        #expect(Crab.signs(name: "a", digs: long, shells: [], peeks: [], now: now).map(\.tone) == [.care])
        let out = [DigMark(down: past(40), up: past(2))]
        #expect(Crab.signs(name: "a", digs: out, shells: [], peeks: [], now: now).map(\.head) == ["aが脱皮から出てきた"])
        #expect(Crab.signs(name: "a", digs: [], shells: [past(10), past(5), past(1)], peeks: [], now: now).map(\.head) == ["aがよく引っ越す"])
        let d = Days.floor(now)
        let naked = [PeekMark(day: d, feeler: .busy, leg: .naked, mood: .limp)]
        #expect(Crab.signs(name: "a", digs: [], shells: [], peeks: naked, now: now).map(\.tone) == [.danger, .danger])
        let slow = [PeekMark(day: Days.plus(-1, d), feeler: .slow, leg: nil, mood: nil), PeekMark(day: d, feeler: .slow, leg: nil, mood: nil)]
        #expect(Crab.signs(name: "a", digs: [], shells: [], peeks: slow, now: now).map(\.head) == ["aの触角が鈍い"])
        #expect(Crab.signs(name: "a", digs: [], shells: [], peeks: [PeekMark(day: Days.plus(-4, d), feeler: nil, leg: .naked, mood: nil)], now: now).isEmpty)
    }

    @Test func format() {
        #expect(Fmt.deg(26) == "26℃")
        #expect(Fmt.pct(74.6) == "75%")
        #expect(Fmt.cm(12.5) == "12.5cm")
        #expect(Fmt.number("７５") == 75)
        #expect(Fmt.ago(Days.plus(-1, now), now: now) == "きのう")
    }
}
