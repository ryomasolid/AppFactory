import XCTest

/// 登録 → おはよう → 発情サイン → 卵を産んだ → 抱卵 → 体重 → 換羽 → おやすみ → 各タブ。
/// 審査に添える画面収録でも流す（scheme BunTamaWalkthrough）。
final class FirstDays: XCTestCase {
    func testFirstDays() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-noAds"]
        app.launch()
        pause(2)

        app.buttons["begin"].tap()
        let name = app.textFields["bird-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Sakura")
        app.buttons["メス"].tap()
        let g = app.textFields["first-grams"]
        g.tap()
        g.typeText("26.5")
        pause(1)
        app.navigationBars.buttons["保存"].tap()

        // 明るくした。
        let on = app.buttons["light-on"]
        XCTAssertTrue(on.waitForExistence(timeout: 5))
        pause(1)
        on.tap()
        pause(2)

        // 発情のサイン。
        app.buttons["sign-tailUp"].tap()
        pause(1)
        app.buttons["sign-nesting"].tap()
        XCTAssertTrue(app.staticTexts["1日"].waitForExistence(timeout: 3))
        pause(2)

        // 卵を産んだ。
        app.swipeUp()
        let egg = app.buttons["egg-add"]
        XCTAssertTrue(egg.waitForExistence(timeout: 5))
        egg.tap()
        XCTAssertTrue(app.navigationBars.buttons["保存"].waitForExistence(timeout: 5))
        pause(1)
        app.navigationBars.buttons["保存"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'いま 1個目'")).firstMatch.waitForExistence(timeout: 3))
        pause(2)
        app.buttons["sit-toggle"].tap()
        pause(1)

        // 体重。
        app.swipeUp()
        let w = app.textFields["grams"]
        XCTAssertTrue(w.waitForExistence(timeout: 5))
        w.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        w.typeText("27.8")
        app.buttons["save-grams"].tap()
        pause(1)

        // 換羽。
        app.buttons["moult-toggle"].tap()
        pause(1)

        // 暗くした。
        app.swipeDown()
        app.swipeDown()
        app.buttons["light-off"].tap()
        pause(2)

        for tab in ["たまご", "発情・明るさ", "体重・換羽", "設定", "きょう"] {
            app.tabBars.buttons[tab].tap()
            pause(2)
        }
    }

    private func pause(_ s: TimeInterval) { Thread.sleep(forTimeInterval: s) }
}
