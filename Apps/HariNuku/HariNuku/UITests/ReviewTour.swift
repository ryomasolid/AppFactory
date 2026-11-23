import XCTest

/// 登録 → 温度を下げて記録（擬似冬眠の注意）→ 上げて記録 → ゆうべの様子 → 体重 → 温度 → 体重・ごはん → お世話 → 設定。
/// 審査に添える画面収録でも流す（scheme HariNukuReviewTour）。
final class ReviewTour: XCTestCase {
    func testFirstMorning() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-noAds"]
        app.launch()
        pause(2)

        app.buttons["start"].tap()
        let name = app.textFields["hog-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Kuri")
        app.buttons["男の子"].tap()
        pause(1)
        app.navigationBars.buttons["保存"].tap()

        // 25.0℃ から 0.5 ずつ下げて 19.5℃ で記録 → 急ぎの注意。
        let down = app.buttons["temp-down"]
        XCTAssertTrue(down.waitForExistence(timeout: 5))
        pause(1)
        for _ in 0..<11 { down.tap() }
        pause(1)
        app.buttons["save-temp"].tap()
        XCTAssertTrue(app.staticTexts["19.5℃：擬似冬眠のおそれ"].waitForExistence(timeout: 5))
        pause(3)

        // 温めてから、もう一度はかった。
        let up = app.buttons["temp-up"]
        for _ in 0..<12 { up.tap() }
        app.buttons["save-temp"].tap()
        pause(3)

        // ゆうべの様子。
        app.swipeUp()
        let night = app.buttons["open-night"]
        XCTAssertTrue(night.waitForExistence(timeout: 5))
        night.tap()
        let served = app.textFields["served"]
        XCTAssertTrue(served.waitForExistence(timeout: 5))
        served.tap()
        served.typeText("25")
        let left = app.textFields["left"]
        left.tap()
        left.typeText("7")
        pause(1)
        app.buttons["たくさん"].tap()
        pause(1)
        app.navigationBars.buttons["保存"].tap()
        pause(2)

        // 体重。
        let grams = app.textFields["grams"]
        XCTAssertTrue(grams.waitForExistence(timeout: 5))
        grams.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        grams.typeText("412")
        app.buttons["save-grams"].tap()
        pause(2)

        app.tabBars.buttons["温度"].tap()
        pause(2)
        app.tabBars.buttons["体重・ごはん"].tap()
        pause(2)
        app.tabBars.buttons["お世話"].tap()
        let nails = app.buttons["done-nails"]
        XCTAssertTrue(nails.waitForExistence(timeout: 5))
        nails.tap()
        pause(2)
        app.tabBars.buttons["設定"].tap()
        pause(2)
        app.tabBars.buttons["きょう"].tap()
        pause(1)
    }

    private func pause(_ s: TimeInterval) { Thread.sleep(forTimeInterval: s) }
}
