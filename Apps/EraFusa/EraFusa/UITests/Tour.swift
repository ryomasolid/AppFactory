import XCTest

/// 登録 → 水温 → ごはん（食べた）→ 水換え・フン取り → エラチェック・全長 → 各タブ。
/// 審査に添える画面収録でも流す（scheme EraFusaWalk）。
final class Tour: XCTestCase {
    func testFirstDay() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-noAds"]
        app.launch()
        pause(2)

        app.buttons["hello-add"].tap()
        let name = app.textFields["upa-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Mochi")
        pause(1)
        app.navigationBars.buttons["保存"].tap()

        // 水温。
        let field = app.textFields["temp-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        pause(1)
        field.tap()
        field.typeText("18.5")
        app.buttons["temp-save"].tap()
        XCTAssertTrue(app.staticTexts["18.5℃"].firstMatch.waitForExistence(timeout: 3))
        pause(1)

        // ごはん。
        let ate = app.buttons["ate"]
        if !ate.isHittable { app.swipeUp() }
        ate.tap()
        pause(1)

        // 水換え・フン取り。
        app.swipeUp()
        let refill = app.buttons["refill"]
        XCTAssertTrue(refill.waitForExistence(timeout: 5))
        refill.tap()
        app.buttons["scoop"].tap()
        pause(1)

        // エラ・からだ・ようす。
        app.swipeUp()
        let gill = app.buttons["gill-fluffy"]
        XCTAssertTrue(gill.waitForExistence(timeout: 5))
        gill.tap()
        app.buttons["hide-smooth"].tap()
        app.buttons["move-calm"].tap()
        pause(2)

        for tab in ["水温", "ごはん", "エラ・体", "設定", "きょう"] {
            app.tabBars.buttons[tab].tap()
            pause(2)
        }
    }

    private func pause(_ s: TimeInterval) { Thread.sleep(forTimeInterval: s) }
}
