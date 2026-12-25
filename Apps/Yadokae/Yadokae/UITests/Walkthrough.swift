import XCTest

/// 登録（ケース＋1匹目）→ 温度・湿度 → 水皿 → ごはん → 潜った・出てきた・ようす → 各タブ。
/// 審査に添える画面収録でも流す（scheme YadokaeWalk）。
final class Walkthrough: XCTestCase {
    func testFirstEvening() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-noAds"]
        app.launch()
        hold(2)

        app.buttons["first-add"].tap()
        let name = app.textFields["first-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Sango")
        hold(1)
        app.navigationBars.buttons["保存"].tap()

        // 温度・湿度。
        let temp = app.textFields["air-temp"]
        XCTAssertTrue(temp.waitForExistence(timeout: 5))
        hold(1)
        temp.tap()
        temp.typeText("26")
        let humid = app.textFields["air-humid"]
        humid.tap()
        humid.typeText("76")
        app.buttons["air-save"].tap()
        XCTAssertTrue(app.staticTexts["76%"].waitForExistence(timeout: 3))
        hold(1)

        // 水皿・ごはん。
        app.buttons["dish-both"].tap()
        hold(1)
        let bite = app.buttons["bite-fruit"]
        if !bite.isHittable { app.swipeUp() }
        bite.tap()
        hold(1)

        // 1匹：ようす → 潜った → 出てきた。
        app.swipeUp()
        let leg = app.buttons["leg-Sango-whole"]
        XCTAssertTrue(leg.waitForExistence(timeout: 5))
        leg.tap()
        app.buttons["mood-Sango-roaming"].tap()
        hold(1)
        app.buttons["dig-Sango"].tap()
        hold(2)
        app.buttons["dig-Sango"].tap()
        hold(2)

        for tab in ["湿度", "脱皮", "ごはん", "設定", "きょう"] {
            app.tabBars.buttons[tab].tap()
            hold(2)
        }
    }

    private func hold(_ s: TimeInterval) { Thread.sleep(forTimeInterval: s) }
}
