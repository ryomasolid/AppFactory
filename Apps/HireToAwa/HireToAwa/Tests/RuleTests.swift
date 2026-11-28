import Foundation
import Testing
@testable import HireToAwa

struct RuleTests {
    let now = Calendar.current.date(from: DateComponents(year: 2026, month: 6, day: 17, hour: 21))!

    func ago(_ n: Int, _ h: Int = 9) -> Date {
        Calendar.current.date(bySettingHour: h, minute: 0, second: 0, of: Cal.add(-n, now))!
    }

    @Test func changeIntervalByVolume() {
        #expect(Exchange.interval(liters: 0.8) == 2)
        #expect(Exchange.interval(liters: 3) == 4)
        #expect(Exchange.interval(liters: 8) == 7)
        #expect(Exchange.interval(liters: 30) == 10)
        #expect(Exchange.due([], liters: 3, now: now) == Cal.start(now))
        let c = [ChangeNote(at: ago(3), portion: .half, conditioner: true)]
        #expect(Cal.gap(now, Exchange.due(c, liters: 3, now: now)) == 1)
    }

    @Test func changeNotices() {
        #expect(Exchange.notices([ChangeNote(at: ago(4), portion: .half, conditioner: true)], liters: 3, now: now).isEmpty)
        let late = Exchange.notices([ChangeNote(at: ago(6), portion: .half, conditioner: true)], liters: 3, now: now)
        #expect(late.map(\.head) == ["水換えが2日おくれています"])
        #expect(late[0].weight == .caution)
        let way = Exchange.notices([ChangeNote(at: ago(9), portion: .half, conditioner: false)], liters: 3, now: now)
        #expect(way.first?.weight == .alert)
        #expect(way.contains { $0.head == "前回はカルキ抜きなし" })
        let big = [ChangeNote(at: ago(10), portion: .all, conditioner: true), ChangeNote(at: ago(2), portion: .all, conditioner: true)]
        #expect(Exchange.notices(big, liters: 20, now: now).map(\.head) == ["全換えがつづいています"])
        #expect(Exchange.notices(big, liters: 1, now: now).isEmpty)
    }

    @Test func heatNotices() {
        #expect(Heat.notices([HeatNote(at: ago(0, 8), celsius: 26.5)], heater: true, now: now).isEmpty)
        #expect(Heat.notices([HeatNote(at: ago(0, 8), celsius: 24)], heater: true, now: now).first?.weight == .caution)
        #expect(Heat.notices([HeatNote(at: ago(0, 8), celsius: 20)], heater: false, now: now).first?.weight == .alert)
        #expect(Heat.notices([HeatNote(at: ago(0, 8), celsius: 32)], heater: true, now: now).first?.weight == .alert)
        #expect(Heat.notices([HeatNote(at: ago(0, 8), celsius: 28.8)], heater: true, now: now).isEmpty)
        let swing = [HeatNote(at: ago(1, 8), celsius: 27.5), HeatNote(at: ago(0, 8), celsius: 25.2)]
        #expect(Heat.notices(swing, heater: true, now: now).map(\.head) == ["水温が2.3℃動きました"])
        let far = [HeatNote(at: ago(4, 8), celsius: 27.5), HeatNote(at: ago(0, 8), celsius: 25.2)]
        #expect(Heat.notices(far, heater: true, now: now).isEmpty)
        #expect(Heat.notices([HeatNote(at: ago(3), celsius: 18)], heater: true, now: now).isEmpty)
    }

    @Test func conditionNotices() {
        let d = Cal.start(now)
        #expect(Condition.notices([LookNote(day: d, fin: .melting, skin: .pinecone, swim: .gasping)], longFin: true, now: now).map(\.weight) == [.alert, .alert, .caution])
        #expect(Condition.notices([LookNote(day: d, fin: .frayed, skin: .spots, swim: nil)], longFin: true, now: now).count == 2)
        let once = [LookNote(day: d, fin: .clamped, skin: nil, swim: .bottom)]
        #expect(Condition.notices(once, longFin: false, now: now).isEmpty)
        let twice = [LookNote(day: Cal.add(-1, d), fin: .clamped, skin: nil, swim: .bottom)] + once
        #expect(Condition.notices(twice, longFin: false, now: now).map(\.head) == ["ヒレをたたんだまま", "底でじっとしがち"])
        #expect(Condition.notices([LookNote(day: Cal.add(-4, d), fin: .melting, skin: nil, swim: nil)], longFin: true, now: now).isEmpty)
        #expect(Condition.notices([LookNote(day: d, fin: .bitten, skin: nil, swim: nil)], longFin: true, now: now)[0].detail.contains("長いヒレ"))
    }

    @Test func feedingNotices() {
        #expect(Feeding.notices([], now: now).isEmpty)
        let heavy = [MealNote(at: ago(1, 8), food: .pellet, pieces: 5, leftover: false), MealNote(at: ago(1, 19), food: .bloodworm, pieces: 5, leftover: false)]
        #expect(Feeding.notices(heavy, now: now).map(\.head) == ["きのうは10粒"])
        let noFast = (0...8).map { MealNote(at: ago($0, 8), food: .pellet, pieces: 3, leftover: false) }.reversed()
        #expect(Feeding.notices(Array(noFast), now: now).map(\.head) == ["まだ絶食日がありません"])
        let fasted = Array(noFast) + [MealNote(at: ago(2, 8), food: .fast, pieces: 0, leftover: false)]
        #expect(Feeding.notices(fasted.sorted { $0.at < $1.at }, now: now).isEmpty)
        let left = [3, 2, 1].map { MealNote(at: ago($0, 8), food: .pellet, pieces: 3, leftover: $0 != 2) } + [MealNote(at: ago(0, 8), food: .pellet, pieces: 3, leftover: true)]
        #expect(Feeding.notices(left, now: now).map(\.head) == ["食べ残しがつづく"])
        #expect(Feeding.pieces(on: ago(1), heavy) == 10)
    }

    @Test func nextFastDay() {
        #expect(Feeding.nextFast([], now: now) == nil)
        let m = [MealNote(at: ago(3, 8), food: .fast, pieces: 0, leftover: false)]
        #expect(Cal.gap(now, Feeding.nextFast(m, now: now)!) == 4)
        let old = [MealNote(at: ago(10, 8), food: .fast, pieces: 0, leftover: false)]
        #expect(Feeding.nextFast(old, now: now) == Cal.start(now))
    }

    @Test func flaringNotices() {
        let f = [FlareNote(at: ago(0, 20), minutes: 6), FlareNote(at: ago(0, 21), minutes: 6)]
        #expect(Flaring.notices(f, sex: .male, now: now).map(\.head) == ["きょうのフレアリング12分"])
        let old = [FlareNote(at: ago(8, 20), minutes: 3)]
        #expect(Flaring.notices(old, sex: .male, now: now).map(\.head) == ["フレアリングから8日"])
        #expect(Flaring.notices(old, sex: .female, now: now).isEmpty)
    }

    @Test func formatting() {
        #expect(Fmt.c(26) == "26℃")
        #expect(Fmt.liters(2.5) == "2.5L")
        #expect(Fmt.num("２６.５") == 26.5)
        #expect(Fmt.until(Cal.add(1, now), now: now) == "あした")
        #expect(Fmt.until(Cal.add(-2, now), now: now) == "2日おくれ")
    }
}
