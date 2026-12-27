import Foundation
import SwiftData
import Testing
@testable import Dounaga

@MainActor struct DogrunTests {
    let t = 20261227
    private func ids(_ f: [Fact], ideal: Double? = nil, rest: Int? = nil) -> [String] { BackWatch.look(f, ideal: ideal, today: t, restLeft: rest).map(\.id) }

    @Test func gaitDecidesUrgency() {
        #expect(ids([Fact(stamp: t, gait: .down)]) == ["now"])
        #expect(ids([Fact(stamp: t, gait: .fine, signs: [.noPee])]) == ["now"])
        #expect(ids([Fact(stamp: t, gait: .wobbly)]) == ["wobbly"])
        #expect(ids([Fact(stamp: t, gait: .fine, signs: [.scuff])]) == ["wobbly"])
        #expect(ids([Fact(stamp: t, gait: .sore)]) == ["sore"])
        #expect(ids([Fact(stamp: t, gait: .fine, signs: [.shiver])]).isEmpty)
    }

    @Test func oldSignsDoNotStay() {
        #expect(ids([Fact(stamp: Stamp.move(t, -1), gait: .down)]) == ["now"])
        #expect(ids([Fact(stamp: Stamp.move(t, -2), gait: .down)]).isEmpty)
        #expect(ids([Fact(stamp: Stamp.move(t, -1), gait: .down), Fact(stamp: t, gait: .fine)]).isEmpty)
    }

    @Test func hopsAreCountedForSevenDays() {
        #expect(ids([Fact(stamp: t, hops: 5), Fact(stamp: Stamp.move(t, -6), hops: 5)]) == ["hops"])
        #expect(ids([Fact(stamp: t, hops: 5), Fact(stamp: Stamp.move(t, -7), hops: 5)]).isEmpty)
    }

    @Test func weightBand() {
        #expect(ids([Fact(stamp: t, kilos: 5.5)], ideal: 5) == ["heavy"])
        #expect(ids([Fact(stamp: t, kilos: 5.4)], ideal: 5).isEmpty)
        #expect(ids([Fact(stamp: t, kilos: 4.5)], ideal: 5) == ["light"])
        #expect(ids([Fact(stamp: t, kilos: 9)]).isEmpty)
    }

    @Test func restWarnsWhenActive() {
        #expect(ids([Fact(stamp: t, walk: 10)], rest: 5) == ["rest"])
        #expect(ids([Fact(stamp: t, walk: 10)], rest: 0).isEmpty)
        let r = Rest(start: 20261201, days: 28)
        #expect(r.day(20261201) == 1 && r.left(20261201) == 28)
        #expect(r.left(20261229) == 0 && r.left(20270110) == 0)
    }

    @Test func dogBodyRunsToToday() {
        let b = BackWatch.body([Fact(stamp: t), Fact(stamp: 20261225, gait: .sore)], days: 3, today: t)
        #expect(b.map(\.stamp) == [20261225, 20261226, 20261227])
        #expect(b.map(\.gait) == [.sore, nil, .fine])
        #expect(Stamp.move(20261231, 1) == 20270101 && Stamp.gap(20260228, 20260301) == 1)
    }

    @Test func numbers() {
        #expect(Say.number("４．８") == 4.8 && Say.number("4,8") == 4.8)
        #expect(Say.number("0") == nil && Say.number("60") == nil && Say.number("まめ") == nil)
    }

    @Test func suitcaseRoundTrip() throws {
        let make = { try ModelContainer(for: Pup.self, Page.self, Rest.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true)) }
        let a = try make(), b = try make()
        let p = Pup(name: "まめ", coat: .cream, ideal: 4.8)
        a.mainContext.insert(p)
        p.pages.append(Page(stamp: t, gait: .fine, signs: [.yelp], walk: 30, hops: 2, kilos: 4.9, words: "やあ", photo: Data([1, 2])))
        p.rests.append(Rest(start: t, days: 14))
        let d = try Suitcase.pack(a.mainContext)
        try Suitcase.open(d, into: b.mainContext); try Suitcase.open(d, into: b.mainContext)
        let got = try b.mainContext.fetch(FetchDescriptor<Pup>())
        #expect(got.count == 1 && got[0].pages.count == 1 && got[0].rests.count == 1)
        #expect(got[0].pages[0].fact == p.pages[0].fact && got[0].pages[0].photo == Data([1, 2]) && got[0].coat == .cream)
        #expect(throws: (any Error).self) { try Suitcase.open(Data("{}".utf8), into: b.mainContext) }
    }
}
