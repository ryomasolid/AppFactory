import XCTest

/// 登録 → 水をかえた・水温 → ごはん ×2・残した → ひれチェック → フレアリング・泡巣 → 各タブ。
/// 審査に添える画面収録でも流す（scheme HireToAwaWalk）。
final class Walk: XCTestCase {
    func testOneDay() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-noAds"]
        app.launch()
        wait(2)

        app.buttons["welcome-add"].tap()
        let name = app.textFields["betta-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Ruby")
        wait(1)
        app.navigationBars.buttons["保存"].tap()

        // みず。
        let change = app.buttons["change-add"]
        XCTAssertTrue(change.waitForExistence(timeout: 5))
        wait(1)
        change.tap()
        wait(1)
        let temp = app.textFields["temp"]
        temp.tap()
        temp.typeText("26.5")
        app.buttons["temp-save"].tap()
        wait(2)

        // ごはん。
        app.swipeUp()
        let meal = app.buttons["meal-add"]
        XCTAssertTrue(meal.waitForExistence(timeout: 5))
        meal.tap()
        wait(1)
        meal.tap()
        XCTAssertTrue(app.staticTexts["6粒"].waitForExistence(timeout: 3))
        wait(1)

        // ひれチェック。
        let fin = app.buttons["fin-fine"]
        if !fin.isHittable { app.swipeUp() }
        fin.tap()
        app.buttons["skin-clear"].tap()
        app.buttons["swim-lively"].tap()
        wait(1)

        // フレアリング・泡巣。
        app.swipeUp()
        let flare = app.buttons["flare-add"]
        XCTAssertTrue(flare.waitForExistence(timeout: 5))
        flare.tap()
        app.buttons["nest-add"].tap()
        wait(2)

        for tab in ["みず", "ごはん", "ひれ", "設定", "きょう"] {
            app.tabBars.buttons[tab].tap()
            wait(2)
        }
    }

    private func wait(_ s: TimeInterval) { Thread.sleep(forTimeInterval: s) }
}
