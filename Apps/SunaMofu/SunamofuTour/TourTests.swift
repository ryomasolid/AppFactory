import XCTest

final class TourTests: XCTestCase {
    func testA_Tour() {
        let app = XCUIApplication()
        app.launchArguments = ["-noAds"]
        app.launch()
        hit(app.buttons["first-start"])
        hit(app.textFields["chin-name"])
        app.textFields["chin-name"].typeText("Mofuko")
        hit(app.buttons["chin-save"])
        XCTAssertTrue(app.staticTexts["heat-title"].waitForExistence(timeout: 6))
        let up = app.buttons["気温を上げる"], down = app.buttons["気温を下げる"]
        for _ in 0..<15 { up.tap() }
        sleep(1)
        XCTAssertEqual(app.staticTexts["heat-title"].label, "あぶない暑さ")
        for _ in 0..<13 { down.tap() }
        XCTAssertTrue(app.staticTexts["21.0℃"].exists)
        app.sliders["humidity"].adjust(toNormalizedSliderPosition: 0.5)
        sleep(1)
        hit(app.buttons["air-save"])
        sleep(1)
        hit(app.buttons["page-1"])
        hit(app.buttons["bath-start"])
        sleep(4)
        hit(app.buttons["bath-stop"])
        XCTAssertEqual(app.staticTexts["bath-count"].label, "7日間で 1回")
        hit(app.buttons["page-2"])
        hit(app.buttons["moment-add"])
        let words = app.descendants(matching: .any)["moment-words"].firstMatch
        hit(words)
        words.typeText("Fluffy after the bath")
        hit(app.textFields["moment-grams"])
        app.textFields["moment-grams"].typeText("540")
        app.buttons["完了"].firstMatch.tap()
        sleep(1)
        let sign = app.buttons["sign-smallPoop"]
        for _ in 0..<3 where !sign.isHittable { app.swipeUp(velocity: .slow) }
        sign.staticTexts.firstMatch.tap()
        hit(app.buttons["moment-save"])
        XCTAssertTrue(app.staticTexts["Fluffy after the bath"].waitForExistence(timeout: 5))
        sleep(1)
        hit(app.buttons["page-3"])
        XCTAssertEqual(app.staticTexts["trend-grams"].label, "540g")
        sleep(2)
        hit(app.buttons["page-0"])
        sleep(1)
        XCTAssertTrue(app.staticTexts["食べ方・フンに気づきがあります"].exists)
        hit(app.buttons["gear"])
        sleep(1)
        hit(app.buttons["prefs-close"])
        sleep(1)
    }

    /// testA のつづき：開き直しても残り、消すと最初にもどる。
    func testB_StayAndLeave() {
        let app = XCUIApplication()
        app.launchArguments = ["-noAds"]
        app.launch()
        hit(app.buttons["page-3"])
        XCTAssertTrue(app.staticTexts["trend-grams"].waitForExistence(timeout: 6))
        hit(app.buttons["gear"])
        hit(app.buttons.matching(NSPredicate(format: "label CONTAINS 'Mofuko' AND label CONTAINS '編集'")).firstMatch.exists ? app.buttons.matching(NSPredicate(format: "label CONTAINS 'Mofuko' AND label CONTAINS '編集'")).firstMatch : app.cells.buttons.firstMatch)
        hit(app.buttons["この子と記録を消す"])
        hit(app.buttons["すべて消す"].firstMatch)
        XCTAssertTrue(app.buttons["first-start"].waitForExistence(timeout: 8))
        sleep(1)
        XCTAssertTrue(app.buttons["first-start"].isHittable)
    }

    /// 写真だけの1枚を保存して、開きなおすとカードにできる。
    func testC_Photo() {
        let app = XCUIApplication()
        app.launchArguments = ["-noAds"]
        app.launch()
        if app.buttons["first-start"].waitForExistence(timeout: 4) {
            hit(app.buttons["first-start"])
            hit(app.textFields["chin-name"])
            app.textFields["chin-name"].typeText("Mofuko")
            hit(app.buttons["chin-save"])
        }
        hit(app.buttons["page-2"])
        hit(app.buttons["moment-add"])
        app.buttons["写真を入れる"].staticTexts.firstMatch.tap()
        let shot = app.images.matching(NSPredicate(format: "identifier == 'PXGGridLayout-Info'")).firstMatch
        XCTAssertTrue(shot.waitForExistence(timeout: 25))
        shot.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons["写真を入れかえる"].waitForExistence(timeout: 25))
        XCTAssertTrue(app.buttons["moment-save"].isEnabled)
        hit(app.buttons["moment-save"])
        sleep(1)
        app.scrollViews.buttons.element(boundBy: app.scrollViews.buttons.count - 1).tap()
        XCTAssertTrue(app.buttons["写真を外す"].waitForExistence(timeout: 8))
    }

    /// 広告：いちばん下に出て、下のならびと重ならない。
    func testD_Doormat() {
        let app = XCUIApplication()
        app.launch()
        if app.buttons["first-start"].waitForExistence(timeout: 4) {
            hit(app.buttons["first-start"])
            hit(app.textFields["chin-name"])
            app.textFields["chin-name"].typeText("Mofuko")
            hit(app.buttons["chin-save"])
        }
        let no = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.buttons.element(boundBy: 0)
        if no.waitForExistence(timeout: 25) { no.tap() }
        XCTAssertTrue(app.webViews.firstMatch.waitForExistence(timeout: 40))
        sleep(2)
        XCTAssertGreaterThanOrEqual(app.webViews.firstMatch.frame.minY, app.buttons["page-0"].frame.maxY - 1)
        for n in [1, 2, 3, 0] { hit(app.buttons["page-\(n)"]); sleep(1) }
    }

    private func hit(_ e: XCUIElement) {
        XCTAssertTrue(e.waitForExistence(timeout: 8), "\(e)")
        e.tap()
    }
}
