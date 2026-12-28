import XCTest

/// はじめて開く → 数える → 症状 → 薬を登録して使う → 受診の予定 → まとめ → ふりかえり → 設定。
/// 審査に添える録画でも流す（scheme KushunChoWalk）。
final class Walk: XCTestCase {
    func testFirstDay() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-noAds"]
        // 通知の許可が出たら閉じる。
        let board = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        app.launch()
        rest(2)
        app.buttons["start"].tap()

        let sneeze = app.buttons["sneeze-plus"]
        XCTAssertTrue(sneeze.waitForExistence(timeout: 5))
        for _ in 0..<6 { sneeze.tap() }
        for _ in 0..<3 { app.buttons["blow-plus"].tap() }
        XCTAssertTrue(app.staticTexts["むずむずする日"].exists)
        rest(1)
        reveal(app, app.buttons["t-1"])
        app.buttons["n-2"].tap()
        app.buttons["e-1"].tap()
        app.buttons["t-1"].tap()
        rest(1)
        reveal(app, app.buttons["窓をあけた"])
        app.buttons["外に出た"].tap()
        app.buttons["マスクした"].tap()
        rest(1)

        app.tabBars.buttons["くすり"].tap()
        app.buttons["remedy-add"].tap()
        let name = app.textFields["remedy-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Allergy tablet")
        app.switches["残りを数える"].switches.firstMatch.tap()
        let stock = app.textFields["remedy-stock"]
        XCTAssertTrue(stock.waitForExistence(timeout: 3))
        stock.tap()
        stock.typeText("5")
        rest(1)
        app.navigationBars.buttons["保存"].tap()
        XCTAssertTrue(app.staticTexts["残り 5回分"].waitForExistence(timeout: 5))
        rest(1)

        app.tabBars.buttons["きょう"].tap()
        let dose = app.buttons["Allergy tablet 1回目"]
        if !dose.isHittable { reveal(app, dose) }
        dose.tap()
        rest(1)
        app.tabBars.buttons["くすり"].tap()
        XCTAssertTrue(app.staticTexts["残り 4回分"].waitForExistence(timeout: 5))
        rest(1)

        app.tabBars.buttons["受診メモ"].tap()
        app.buttons["visit-add"].tap()
        let place = app.textFields["visit-place"]
        XCTAssertTrue(place.waitForExistence(timeout: 5))
        place.tap()
        place.typeText("ENT clinic")
        app.navigationBars.buttons["保存"].tap()
        let allow = board.buttons.matching(NSPredicate(format: "label IN %@", ["許可", "Allow"])).firstMatch
        if allow.waitForExistence(timeout: 4) { allow.tap() }
        XCTAssertTrue(app.staticTexts["ENT clinic"].waitForExistence(timeout: 5))
        rest(1)
        let share = app.buttons["brief-share"]
        reveal(app, share)
        rest(1)
        share.tap()
        rest(3)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
        rest(1)

        app.tabBars.buttons["ふりかえり"].tap()
        rest(2)
        app.swipeUp()
        rest(2)
        app.tabBars.buttons["きょう"].tap()
        app.navigationBars.buttons["設定"].tap()
        rest(2)
        app.navigationBars.buttons["閉じる"].tap()
        rest(1)
    }

    /// 広告あり：はじめる → 許可の窓はことわる → 下にテスト広告 → ほかのタブも使える。
    func testZAdSlip() {
        let app = XCUIApplication()
        app.launch()
        if app.buttons["start"].waitForExistence(timeout: 4) { app.buttons["start"].tap() }
        let window = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        if window.waitForExistence(timeout: 25) { window.buttons.element(boundBy: 0).tap() }
        XCTAssertTrue(app.webViews.firstMatch.waitForExistence(timeout: 40))
        rest(2)
        let bar = app.tabBars.firstMatch.frame, ad = app.webViews.firstMatch.frame
        XCTAssertLessThanOrEqual(ad.maxY, bar.minY + 1)
        for tab in ["ふりかえり", "くすり", "受診メモ", "きょう"] { app.tabBars.buttons[tab].tap(); rest(1) }
        app.buttons["sneeze-plus"].tap()
    }

    private func reveal(_ app: XCUIApplication, _ e: XCUIElement) {
        for _ in 0..<6 where !e.isHittable { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(e.isHittable)
    }

    private func rest(_ s: TimeInterval) { Thread.sleep(forTimeInterval: s) }
}
