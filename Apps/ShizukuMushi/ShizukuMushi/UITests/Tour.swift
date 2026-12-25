import XCTest

/// 登録 → 霧吹き ×2・飲むのを見た → ごはん → からだチェック → 温度・体重 → 各タブ。
/// 審査に添える画面収録でも流す（scheme ShizukuMushiTour）。
final class Tour: XCTestCase {
    func testDay() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-noAds"]
        app.launch()
        pause(2)

        app.buttons["intro-add"].tap()
        let name = app.textFields["cham-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Midori")
        app.buttons["メス"].tap()
        let g = app.textFields["first-grams"]
        g.tap()
        g.typeText("98")
        pause(1)
        app.navigationBars.buttons["保存"].tap()

        // しずく。
        let mist = app.buttons["mist-add"]
        XCTAssertTrue(mist.waitForExistence(timeout: 5))
        pause(1)
        mist.tap()
        pause(1)
        mist.tap()
        XCTAssertTrue(app.staticTexts["2 / 2回"].waitForExistence(timeout: 3))
        app.buttons["saw-drink"].tap()
        XCTAssertTrue(app.staticTexts["きょう飲むのを見ました"].waitForExistence(timeout: 3))
        pause(2)

        // ごはん。
        app.swipeUp()
        let feed = app.buttons["feed-add"]
        XCTAssertTrue(feed.waitForExistence(timeout: 5))
        feed.tap()
        pause(2)

        // からだチェック。
        let urate = app.buttons["urate-white"]
        if !urate.isHittable { app.swipeUp() }
        urate.tap()
        app.buttons["eye-normal"].tap()
        pause(1)

        // 温度・体重。
        app.swipeUp()
        let b = app.textFields["basking"]
        XCTAssertTrue(b.waitForExistence(timeout: 5))
        b.tap()
        b.typeText("33")
        let a = app.textFields["ambient"]
        a.tap()
        a.typeText("27")
        app.buttons["save-temp"].tap()
        pause(1)
        let w = app.textFields["grams"]
        w.tap()
        w.typeText("99")
        app.buttons["save-grams"].tap()
        pause(2)

        for tab in ["しずく", "ごはん", "からだ", "設定", "きょう"] {
            app.tabBars.buttons[tab].tap()
            pause(2)
        }
    }

    private func pause(_ s: TimeInterval) { Thread.sleep(forTimeInterval: s) }
}
