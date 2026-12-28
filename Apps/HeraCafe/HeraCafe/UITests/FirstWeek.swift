import XCTest

/// 計画を作る → 飲む → 体のようす → 階段でもう1週 → これまで → 飲み物を足す。
/// 審査に添える録画でも流す（scheme HeraCafeSteps）。
final class FirstWeek: XCTestCase {
    func testPlanAndDrink() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-noAds"]
        app.launch()
        let next = app.buttons["next"]
        XCTAssertTrue(next.waitForExistence(timeout: 10))
        pause(1)
        next.tap()

        let plus = app.steppers["cup-coffee"].buttons.element(boundBy: 1)
        XCTAssertTrue(plus.waitForExistence(timeout: 5))
        for _ in 0..<4 { plus.tap() }
        XCTAssertTrue(app.staticTexts["いつもの量 360mg"].exists)
        pause(1)
        next.tap()
        pause(1)
        app.swipeUp()
        pause(1)
        next.tap()

        // 10% ずつ：はじめの段は 325mg。
        let coffee = app.buttons["pour-coffee"]
        XCTAssertTrue(coffee.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["0 / 325mg"].exists)
        coffee.tap()
        pause(1)
        app.buttons["半分"].tap()
        app.buttons["pour-black"].tap()
        XCTAssertTrue(app.staticTexts["113 / 325mg"].waitForExistence(timeout: 3))
        app.buttons["pour-decaf"].tap()
        pause(1)
        let night = app.buttons["night-0"]
        for _ in 0..<5 where !night.isHittable { app.swipeUp(velocity: .slow) }
        app.buttons["headache-1"].tap()
        app.buttons["drowsy-1"].tap()
        night.tap()
        pause(1)

        app.tabBars.buttons["階段"].tap()
        pause(1)
        app.buttons["stay"].tap()
        app.buttons["もう1週このまま"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'あと14日'")).firstMatch.waitForExistence(timeout: 3))
        pause(2)
        app.tabBars.buttons["これまで"].tap()
        pause(2)
        app.swipeUp()
        pause(1)

        app.tabBars.buttons["設定"].tap()
        let add = app.buttons["own-add"]
        for _ in 0..<5 where !add.isHittable { app.swipeUp(velocity: .slow) }
        add.tap()
        let name = app.textFields["own-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Latte")
        app.textFields["own-mg"].tap()
        app.textFields["own-mg"].typeText("75")
        app.navigationBars.buttons["足す"].tap()
        pause(1)
        app.swipeUp()
        pause(1)
        app.tabBars.buttons["きょう"].tap()
        app.swipeDown()
        let latte = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Latte'")).firstMatch
        XCTAssertTrue(latte.waitForExistence(timeout: 3))
        pause(1)
    }

    /// 開きなおしても残っている（ホーム画面が映るので、録画には入れない）。
    func testRecordsSurviveRelaunch() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-noAds"]
        app.launch()
        let next = app.buttons["next"]
        let coffee = app.buttons["pour-coffee"]
        if next.waitForExistence(timeout: 5) {
            next.tap()
            app.steppers["cup-coffee"].buttons.element(boundBy: 1).tap()
            next.tap()
            next.tap()
        }
        XCTAssertTrue(coffee.waitForExistence(timeout: 5))
        coffee.tap()
        let total = app.staticTexts.matching(NSPredicate(format: "label MATCHES '[0-9]+ / [0-9]+mg'")).firstMatch
        let before = total.label
        app.terminate()
        app.launch()
        XCTAssertTrue(total.waitForExistence(timeout: 10))
        XCTAssertEqual(total.label, before)
    }

    /// 広告が出ても、飲んだ記録ができる。許可はしない。
    func testZCoasterShowsAd() throws {
        let app = XCUIApplication()
        app.launch()
        let next = app.buttons["next"]
        if next.waitForExistence(timeout: 5) {
            next.tap()
            app.steppers["cup-coffee"].buttons.element(boundBy: 1).tap()
            next.tap()
            next.tap()
        }
        let deny = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.buttons.element(boundBy: 0)
        if deny.waitForExistence(timeout: 25) { deny.tap() }
        let ad = app.webViews.firstMatch
        XCTAssertTrue(ad.waitForExistence(timeout: 40))
        pause(2)
        XCTAssertLessThanOrEqual(ad.frame.maxY, app.tabBars.firstMatch.frame.minY + 1)
        for name in ["階段", "これまで", "設定", "きょう"] { app.tabBars.buttons[name].tap(); pause(1) }
        app.buttons["pour-coffee"].tap()
    }

    private func pause(_ s: TimeInterval) { Thread.sleep(forTimeInterval: s) }
}
