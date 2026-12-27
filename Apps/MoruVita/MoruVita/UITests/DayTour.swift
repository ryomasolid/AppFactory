import XCTest

/// 登録（体重つき）→ ビタミンC（野菜・ペレット）→ 体重・部屋 → ようす → 各タブ。
/// 審査に添える画面収録でも流す（scheme MoruVitaTour）。
final class DayTour: XCTestCase {
    func testOneDay() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-noAds"]
        app.launch()
        wait(2)

        app.buttons["first-add"].tap()
        let name = app.textFields["cavy-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Mugi")
        let grams = app.textFields["cavy-grams"]
        grams.tap()
        grams.typeText("980")
        wait(1)
        app.navigationBars.buttons["保存"].tap()

        // ビタミンC：赤ピーマンを選んで「あげた」。
        let serve = app.buttons["serve"]
        XCTAssertTrue(serve.waitForExistence(timeout: 5))
        app.buttons["food-redPepper"].tap()
        wait(1)
        serve.tap()
        app.buttons["food-parsley"].tap()
        serve.tap()
        wait(1)

        // 体重・部屋。
        app.swipeUp()
        let g = app.textFields["grams"]
        XCTAssertTrue(g.waitForExistence(timeout: 5))
        g.tap()
        g.typeText("985")
        app.textFields["temp"].tap()
        app.textFields["temp"].typeText("22")
        app.textFields["humidity"].tap()
        app.textFields["humidity"].typeText("55")
        app.buttons["body-save"].tap()
        wait(1)

        // きょうのようす。
        app.swipeUp()
        let hay = app.buttons["hay-plenty"]
        XCTAssertTrue(hay.waitForExistence(timeout: 5))
        hay.tap()
        app.buttons["mouth-fine"].tap()
        app.buttons["skin-fine"].tap()
        let gait = app.buttons["gait-brisk"]
        if !gait.isHittable { app.swipeUp() }
        gait.tap()
        wait(2)

        for tab in ["ビタミンC", "体重", "ようす", "設定", "きょう"] {
            app.tabBars.buttons[tab].tap()
            wait(2)
        }
    }

    /// 広告あり：はじめの登録 → 許可の確認 → どのタブでも下にテスト用の広告。
    func testShelfOnEveryTab() throws {
        let app = XCUIApplication()
        app.launch()
        let first = app.buttons["first-add"]
        if first.waitForExistence(timeout: 3) {
            first.tap()
            let name = app.textFields["cavy-name"]
            XCTAssertTrue(name.waitForExistence(timeout: 5))
            name.tap()
            name.typeText("Mugi")
            app.navigationBars.buttons["保存"].tap()
        }
        let ask = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        if ask.waitForExistence(timeout: 12) { ask.buttons.element(boundBy: 0).tap() }
        wait(12)
        for tab in ["きょう", "ビタミンC", "体重", "ようす", "設定"] {
            app.tabBars.buttons[tab].tap()
            wait(5)
            let picture = XCTAttachment(screenshot: app.screenshot())
            picture.name = tab
            picture.lifetime = .keepAlways
            add(picture)
        }
    }

    private func wait(_ s: TimeInterval) { Thread.sleep(forTimeInterval: s) }
}
