import XCTest

/// 登録 → 食べた → 食べなかった ×2（拒食の見守り）→ 体重 → 目が青い → 脱皮した → ケージの温度 → 各タブ。
/// 審査に添える画面収録でも流す（scheme PythonGohanReviewWalk）。
final class ReviewWalk: XCTestCase {
    func testFirstWeeks() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-noAds"]
        app.launch()
        wait(2)

        app.buttons["begin"].tap()
        let name = app.textFields["snake-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Kinako")
        app.textFields["snake-morph"].tap()
        app.textFields["snake-morph"].typeText("Pastel")
        app.buttons["メス"].tap()
        let grams = app.textFields["first-grams"]
        grams.tap()
        grams.typeText("1200")
        wait(1)
        app.navigationBars.buttons["保存"].tap()

        // 食べた。
        let ate = app.buttons["meal-ate"]
        XCTAssertTrue(ate.waitForExistence(timeout: 5))
        wait(1)
        ate.tap()
        let prey = app.textFields["prey-grams"]
        XCTAssertTrue(prey.waitForExistence(timeout: 5))
        prey.tap()
        prey.typeText("140")
        wait(1)
        app.navigationBars.buttons["保存"].tap()
        wait(2)

        // 2回つづけて食べなかった → 拒食の見守りが出る。
        for _ in 0..<2 {
            app.buttons["meal-refused"].tap()
            XCTAssertTrue(app.navigationBars.buttons["保存"].waitForExistence(timeout: 5))
            wait(1)
            app.navigationBars.buttons["保存"].tap()
            wait(1)
        }
        XCTAssertTrue(app.staticTexts["拒食の見守り"].waitForExistence(timeout: 5))
        wait(2)

        // 体重。
        app.swipeUp()
        let w = app.textFields["grams"]
        XCTAssertTrue(w.waitForExistence(timeout: 5))
        w.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        w.typeText("1150")
        app.buttons["save-grams"].tap()
        wait(2)

        // 脱皮。
        app.buttons["went-blue"].tap()
        wait(2)
        app.buttons["shed-done"].tap()
        XCTAssertTrue(app.navigationBars.buttons["保存"].waitForExistence(timeout: 5))
        wait(1)
        app.navigationBars.buttons["保存"].tap()
        wait(1)

        // ケージ。
        app.swipeUp()
        app.buttons["open-climate"].tap()
        XCTAssertTrue(app.navigationBars.buttons["保存"].waitForExistence(timeout: 5))
        wait(1)
        app.navigationBars.buttons["保存"].tap()
        wait(2)

        for tab in ["ごはん", "脱皮", "体重・温度", "設定", "きょう"] {
            app.tabBars.buttons[tab].tap()
            wait(2)
        }
    }

    private func wait(_ s: TimeInterval) { Thread.sleep(forTimeInterval: s) }
}
