import Foundation
import Testing
import UIKit
@testable import Korotama

@MainActor struct ReckonTests {
    let now = Date.cal.date(from: DateComponents(year: 2026, month: 12, day: 27, hour: 10))!
    func eggs(_ ago: [Int], _ s: Shell = .good) -> [Egg] { ago.map { Egg(day: now.plus(-$0).dawn, shell: s) } }
    func reckon(_ f: (inout CoopData) -> Void) -> Reckon { var d = CoopData(); f(&d); return Reckon(data: d, today: now) }

    @Test func countsOnlyGrownHens() {
        let r = reckon { d in
            d.quails = [Quail(name: "a", sex: .hen), Quail(name: "b", sex: .hen, hatched: now.plus(-42)), Quail(name: "c", sex: .hen, hatched: now.plus(-41)), Quail(name: "d", sex: .cock)]
            d.eggs = eggs([0, 1, 6, 7])
        }
        #expect(r.layers == 2 && r.recent(7).count == 3 && r.perHen == 1.5 && r.streak == 2)
        #expect(reckon { $0.eggs = eggs([1, 2, 4]) }.streak == 2 && reckon { _ in }.perHen == nil)
    }

    @Test func noticesDrop() {
        let steady = Array(4..<18)
        #expect(reckon { $0.eggs = eggs(steady) }.dropped)
        #expect(!reckon { $0.eggs = eggs(steady + [1, 2]) }.dropped)
        #expect(!reckon { $0.eggs = eggs([4, 5, 6]) }.dropped)
        #expect(reckon { $0.eggs = eggs(steady); $0.light.wish = .rest }.advice.isEmpty)
    }

    @Test func weakShellsAndTroubles() {
        #expect(reckon { $0.eggs = eggs([0], .soft) + eggs([1], .cracked) }.advice.map(\.id) == ["shell"])
        #expect(reckon { $0.eggs = eggs([0], .soft) + eggs([7], .cracked) }.advice.isEmpty)
        let r = reckon { $0.notes[now.plus(-1).key] = Note(troubles: [.tail]) }
        #expect(r.advice.first?.id == "bound" && r.advice.first?.grave == true)
        #expect(reckon { $0.notes[now.plus(-2).key] = Note(troubles: [.tail]) }.advice.isEmpty)
        #expect(reckon { $0.notes[now.key] = Note(troubles: [.moult]) }.advice.isEmpty)
    }

    @Test func lightHours() {
        func word(_ on: Int, _ off: Int, _ w: Wish) -> Reckon.LightWord { reckon { $0.light = LightPlan(on: on * 60, off: off * 60, wish: w) }.light }
        #expect(word(6, 20, .lay) == .good && word(6, 19, .lay) == .short && word(4, 23, .lay) == .long)
        #expect(word(8, 18, .rest) == .good && word(6, 20, .rest) == .long)
        #expect(LightPlan(on: 20 * 60, off: 10 * 60).minutes == 840)
    }

    @Test func hatchSteps() {
        func at(_ n: Int) -> Warmth { Warmth(clutch: Clutch(start: now.plus(-n).dawn, eggs: 5), today: now) }
        #expect(at(0).now == nil && at(7).now?.day == 7 && at(8).now == nil && at(15).now?.day == 15)
        #expect(at(17).left == 0 && at(19).now?.day == 17 && at(20).now?.day == 20 && at(12).left == 5)
    }

    @Test func savesAndMoves() throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let a = CoopBook(folder: dir), q = Quail(name: "きなこ", sex: .hen)
        a.save(q)
        a.pick(on: now, .pale)
        let pic = UIGraphicsImageRenderer(size: CGSize(width: 20, height: 10)).jpegData(withCompressionQuality: 0.8) { _ in }
        a.write(Note(words: "ころころ", photo: a.keep(pic), weights: [q.id: 140]), on: now)
        let b = CoopBook(folder: dir)
        #expect(b.data.quails == [q] && b.eggs(on: now).map(\.shell) == [.pale] && b.note(now).words == "ころころ")
        #expect(b.note(now).photo.flatMap(b.image) != nil)
        let c = CoopBook(folder: nil)
        c.save(Quail(name: "むかし"))
        try c.unpack(b.pack())
        #expect(c.data.quails == [q] && c.note(now).weights[q.id] == 140 && c.note(now).photo.flatMap(c.image) != nil)
        #expect(throws: (any Error).self) { try c.unpack(Data("{}".utf8)) }
        let old = b.note(now).photo!
        b.remove(q)
        #expect(b.data.eggs.isEmpty && b.data.notes.isEmpty && b.image(old) == nil)
    }

    @Test func brokenFileIsKept() throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data("こわれた".utf8).write(to: dir.appending(path: "coop.json"))
        CoopBook(folder: dir).save(Quail(name: "a"))
        #expect(try FileManager.default.contentsOfDirectory(atPath: dir.path).contains { $0.hasPrefix("coop-unreadable") })
    }
}
