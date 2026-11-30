import Foundation
import Testing
@testable import EraFusa

struct GuideTests {
    let now = Calendar.current.date(from: DateComponents(year: 2026, month: 7, day: 22, hour: 20))!

    func back(_ n: Int, _ h: Int = 9) -> Date {
        Calendar.current.date(bySettingHour: h, minute: 0, second: 0, of: Day.shift(-n, now))!
    }

    @Test func stageByLength() {
        #expect(Stage.of(6) == .baby)
        #expect(Stage.of(10) == .young)
        #expect(Stage.of(17.9) == .young)
        #expect(Stage.of(18) == .adult)
        #expect(Stage.adult.every == 3)
    }

    @Test func nextMeal() {
        #expect(Meals.next([], stage: .adult, now: now) == Day.top(now))
        let ate = [FeedPoint(at: back(1, 19), food: .pellet, ate: true)]
        #expect(Day.between(now, Meals.next(ate, stage: .adult, now: now)) == 2)
        #expect(Day.between(now, Meals.next(ate, stage: .baby, now: now)) == 0)
        let refused = [FeedPoint(at: back(1, 19), food: .pellet, ate: false)]
        #expect(Meals.next(refused, stage: .adult, now: now) == Day.top(now))
        let old = [FeedPoint(at: back(9, 19), food: .pellet, ate: true)]
        #expect(Meals.next(old, stage: .young, now: now) == Day.top(now))
    }

    @Test func tempHints() {
        #expect(Temp.hints([TempPoint(at: back(0, 8), celsius: 18)], cooler: false, now: now).isEmpty)
        #expect(Temp.hints([TempPoint(at: back(0, 8), celsius: 21.5)], cooler: false, now: now).isEmpty)
        #expect(Temp.hints([TempPoint(at: back(0, 8), celsius: 23)], cooler: false, now: now).first?.level == .watch)
        let boiling = Temp.hints([TempPoint(at: back(0, 8), celsius: 26)], cooler: true, now: now)
        #expect(boiling.first?.level == .urgent)
        #expect(boiling.first?.body.contains("冷却ファンやクーラー") == true)
        #expect(Temp.hints([TempPoint(at: back(0, 8), celsius: 8)], cooler: false, now: now).first?.level == .note)
        #expect(Temp.hints([TempPoint(at: back(0, 8), celsius: 3)], cooler: false, now: now).first?.level == .urgent)
        #expect(Temp.hints([TempPoint(at: back(3, 8), celsius: 27)], cooler: false, now: now).isEmpty)
        let streak = (0...3).map { TempPoint(at: back($0, 15), celsius: 22.5) }.reversed()
        #expect(Temp.hints(Array(streak), cooler: false, now: now).map(\.title) == ["水温 22.5℃・高め", "5日のうち4日が22℃超え"])
        let swing = [TempPoint(at: back(1, 8), celsius: 15), TempPoint(at: back(0, 7), celsius: 19)]
        #expect(Temp.hints(swing, cooler: false, now: now).map(\.title) == ["1日で水温が4℃動いた"])
    }

    @Test func mealHints() {
        #expect(Meals.hints([], stage: .adult, floor: .bare, latest: nil, now: now).isEmpty)
        let twoNo = [FeedPoint(at: back(4, 19), food: .pellet, ate: true), FeedPoint(at: back(2, 19), food: .pellet, ate: false), FeedPoint(at: back(1, 19), food: .bloodworm, ate: false)]
        let hot = Meals.hints(twoNo, stage: .adult, floor: .bare, latest: TempPoint(at: back(0, 8), celsius: 23.5), now: now)
        #expect(hot.map(\.title) == ["食べない日がつづく"])
        #expect(hot[0].body.contains("23.5℃"))
        let gravel = Meals.hints(twoNo, stage: .adult, floor: .gravel, latest: TempPoint(at: back(0, 8), celsius: 18), now: now)
        #expect(gravel[0].body.contains("砂利"))
        let long = [FeedPoint(at: back(15, 19), food: .pellet, ate: true)]
        #expect(Meals.hints(long, stage: .adult, floor: .bare, latest: nil, now: now).map(\.level) == [.urgent])
        let week = [FeedPoint(at: back(9, 19), food: .pellet, ate: true)]
        #expect(Meals.hints(week, stage: .adult, floor: .bare, latest: nil, now: now).map(\.title) == ["最後に食べてから9日"])
        let daily = [FeedPoint(at: back(1, 19), food: .pellet, ate: true), FeedPoint(at: back(0, 19), food: .pellet, ate: true)]
        #expect(Meals.hints(daily, stage: .adult, floor: .bare, latest: nil, now: now).map(\.title) == ["2日つづけてごはん"])
        #expect(Meals.hints(daily, stage: .baby, floor: .bare, latest: nil, now: now).isEmpty)
    }

    @Test func waterHints() {
        let fresh = [RefillPoint(at: back(6), share: .third)]
        #expect(Water.hints(fresh, scoops: [], feeds: [], now: now).isEmpty)
        #expect(Water.hints([RefillPoint(at: back(9), share: .third)], scoops: [], feeds: [], now: now).map(\.title) == ["水換えが2日おくれています"])
        #expect(Water.hints([RefillPoint(at: back(15), share: .third)], scoops: [], feeds: [], now: now).first?.level == .urgent)
        let whole = [RefillPoint(at: back(8), share: .whole), RefillPoint(at: back(1), share: .whole)]
        #expect(Water.hints(whole, scoops: [], feeds: [], now: now).map(\.title) == ["全換えがつづいています"])
        let fed = [FeedPoint(at: back(1, 19), food: .pellet, ate: true)]
        #expect(Water.hints([], scoops: [back(4)], feeds: fed, now: now).map(\.title) == ["フン取りから4日"])
        #expect(Water.hints([], scoops: [back(1)], feeds: fed, now: now).isEmpty)
        #expect(Water.hints([], scoops: [back(4)], feeds: [], now: now).isEmpty)
    }

    @Test func lookHints() {
        let d = Day.top(now)
        let bad = Looks.hints([CheckPoint(day: d, gill: .fuzz, hide: .red, move: .gulping)], floor: .bare, now: now)
        #expect(bad.map(\.level) == [.urgent, .urgent, .watch])
        let float = Looks.hints([CheckPoint(day: d, gill: nil, hide: .floating, move: nil)], floor: .gravel, now: now)
        #expect(float[0].body.contains("砂利"))
        let thin = [CheckPoint(day: Day.shift(-1, d), gill: .thin, hide: nil, move: nil), CheckPoint(day: d, gill: .thin, hide: nil, move: nil)]
        #expect(Looks.hints(thin, floor: .bare, now: now)[0].body.hasPrefix("2日つづいて"))
        #expect(Looks.hints([CheckPoint(day: Day.shift(-4, d), gill: .fuzz, hide: nil, move: nil)], floor: .bare, now: now).isEmpty)
        #expect(Looks.hints([CheckPoint(day: d, gill: .fluffy, hide: .smooth, move: .calm)], floor: .bare, now: now).isEmpty)
        #expect(CheckPoint(day: d, gill: .curled, hide: .haze, move: nil).level == 2)
    }

    @Test func growth() {
        let pts = [LengthPoint(at: back(60), cm: 10), LengthPoint(at: back(0), cm: 14)]
        #expect(Growth.pace(pts) == 2)
        #expect(Growth.pace([LengthPoint(at: back(5), cm: 10), LengthPoint(at: back(0), cm: 11)]) == nil)
        #expect(Growth.hints([LengthPoint(at: back(31), cm: 12)], stage: .young, now: now).map(\.title) == ["全長を測って31日"])
        #expect(Growth.hints([LengthPoint(at: back(31), cm: 20)], stage: .adult, now: now).isEmpty)
    }

    @Test func formatting() {
        #expect(Show.c(18) == "18℃")
        #expect(Show.cm(12.5) == "12.5cm")
        #expect(Show.number("１８.５") == 18.5)
        #expect(Show.ahead(Day.shift(1, now), now: now) == "あした")
        #expect(Show.ahead(Day.shift(-3, now), now: now) == "3日おくれ")
        #expect(Show.ago(Day.shift(-2, now), now: now) == "2日前")
    }
}
