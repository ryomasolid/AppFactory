import Foundation
import Testing
import UIKit
@testable import HariNuku

struct AlbumTests {
    private func night(_ back: Int, wobbly: Bool = false, poop: Dropping = .normal) -> NightFact {
        NightFact(night: Calendar.current.date(byAdding: .day, value: -back, to: Date())!, ate: 18, worms: 3, wheel: .lots, poop: poop, wobbly: wobbly, chilly: false, quillsOut: false)
    }

    @Test func asksOncePerVersionWhenWell() {
        let good = (1...4).map { night($0) }
        #expect(Cheer.isGoodMoment(nights: good, hasUrgent: false, askedVersion: nil, version: "1.1"))
        #expect(!Cheer.isGoodMoment(nights: good, hasUrgent: false, askedVersion: "1.1", version: "1.1"))
        #expect(!Cheer.isGoodMoment(nights: good, hasUrgent: true, askedVersion: nil, version: "1.1"))
        #expect(!Cheer.isGoodMoment(nights: Array(good.prefix(3)), hasUrgent: false, askedVersion: nil, version: "1.1"))
    }

    @Test func staysQuietAfterABadNight() {
        let nights = (2...6).map { night($0) }
        #expect(!Cheer.isGoodMoment(nights: nights + [night(1, wobbly: true)], hasUrgent: false, askedVersion: nil, version: "1.1"))
        #expect(!Cheer.isGoodMoment(nights: nights + [night(1, poop: .none)], hasUrgent: false, askedVersion: nil, version: "1.1"))
    }

    @Test func shrinksBigPhotosKeepingShape() throws {
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        let big = UIGraphicsImageRenderer(size: CGSize(width: 3200, height: 2400), format: fmt).image { $0.fill(CGRect(x: 0, y: 0, width: 3200, height: 2400)) }
        let png = try #require(big.pngData())
        let small = try #require(NightPhoto.shrink(png))
        let out = try #require(UIImage(data: small))
        #expect(out.size == CGSize(width: 1600, height: 1200))
        #expect(NightPhoto.shrink(Data([1, 2, 3])) == nil)
    }
}
