import XCTest

/// 運賃と定期代 → 期間の比較 → 保存 → 期限のお知らせ → 起動しなおしても入力が残る。
final class ExpiryFlow: XCTestCase {
    func testCompareSaveAndRemind() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-hideAds"]
        app.launch()
        if app.buttons["はじめる"].waitForExistence(timeout: 4) { app.buttons["はじめる"].tap() }

        fill(app, app.textFields.element(boundBy: 0), "220")
        fill(app, app.textFields.element(boundBy: 1), "6930")
        app.buttons["完了"].tap()
        XCTAssertTrue(app.staticTexts["定期を買うべき！"].waitForExistence(timeout: 5))

        // 6930 ÷ 往復440円 → 16往復。桁がずれていないことも確かめる。
        XCTAssertTrue(app.staticTexts["16"].exists)

        app.swipeUp()
        fill(app, app.textFields["offer-1"], "6930")
        app.buttons["完了"].tap()
        fill(app, app.textFields["offer-6"], "37420")
        app.buttons["完了"].tap()
        XCTAssertTrue(app.staticTexts["いちばん安い"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["37,420円"].exists)
        attach("compare")

        app.navigationBars.buttons.element(boundBy: 0).tap()
        let name = app.alerts.textFields.firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.typeText("Home")
        app.alerts.buttons["保存"].tap()

        app.tabBars.buttons["マイ定期"].tap()
        app.staticTexts["Home"].tap()
        let toggle = app.switches["expiry-toggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        toggle.switches.firstMatch.exists ? toggle.switches.firstMatch.tap() : toggle.tap()
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.buttons.element(boundBy: 1)
        if allow.waitForExistence(timeout: 5) { allow.tap() }
        XCTAssertTrue(app.buttons["更新した"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'あと'")).firstMatch.exists)
        attach("expiry")

        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["定期を買うべき！"].waitForExistence(timeout: 8))
    }

    private func fill(_ app: XCUIApplication, _ field: XCUIElement, _ text: String) {
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(text)
    }

    private func attach(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
