import XCTest

/// 登録（体重つき）→ ごはん（食べた）→ 体重 → 床材の水換え・温度 → 脱皮 → 各タブ。
/// 審査に添える画面収録でも流す（scheme PakuTsunoWalk）。
final class FirstDay: XCTestCase {
    func testCareRound() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-noAds"]
        app.launch()
        rest(2)

        app.buttons["intro-add"].tap()
        let name = app.textFields["frog-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Daifuku")
        let grams = app.textFields["frog-grams"]
        grams.tap()
        grams.typeText("85")
        rest(1)
        app.navigationBars.buttons["保存"].tap()

        // ごはん。
        let ate = app.buttons["end-ate"]
        XCTAssertTrue(ate.waitForExistence(timeout: 5))
        rest(1)
        app.buttons["prey-cricket"].tap()
        ate.tap()
        rest(1)

        // 体重。
        let g = app.textFields["grams"]
        if !g.isHittable { app.swipeUp() }
        g.tap()
        g.typeText("86.5")
        app.buttons["grams-save"].tap()
        XCTAssertTrue(app.staticTexts["86.5g"].firstMatch.waitForExistence(timeout: 3))
        rest(1)

        // 床材・温度・脱皮。
        app.swipeUp()
        let wet = app.buttons["wet"]
        XCTAssertTrue(wet.waitForExistence(timeout: 5))
        wet.tap()
        let heat = app.textFields["heat"]
        heat.tap()
        heat.typeText("26")
        app.buttons["heat-save"].tap()
        rest(1)
        let shed = app.buttons["shed"]
        if !shed.isHittable { app.swipeUp() }
        shed.tap()
        rest(2)

        for tab in ["体重", "ごはん", "床・温度", "設定", "きょう"] {
            app.tabBars.buttons[tab].tap()
            rest(2)
        }
    }

    private func rest(_ s: TimeInterval) { Thread.sleep(forTimeInterval: s) }
}
