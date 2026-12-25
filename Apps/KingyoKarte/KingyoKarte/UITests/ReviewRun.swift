import XCTest

/// 登録 → 水換え → ようすを記録 → 白点病の治療をはじめる → 水温・様子・水換え → 計算 → 治療を終える → 各タブ。
/// 審査に添える画面収録でも流す（scheme KingyoKarteReviewRun）。
final class ReviewRun: XCTestCase {
    func testCareFlow() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-noAds"]
        app.launch()
        wait(2)

        app.buttons["hello-add"].tap()
        let name = app.textFields["fish-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Fuku")
        let l = app.textFields["tank-liters"]
        l.tap()
        l.typeText("45")
        wait(1)
        app.navigationBars.buttons["保存"].tap()

        // ふだんの水換え。
        let change = app.buttons["change-1/3"]
        XCTAssertTrue(change.waitForExistence(timeout: 5))
        wait(1)
        change.tap()
        wait(1)

        // ようす → 白点病の治療。
        app.buttons["note-symptom"].tap()
        let clamped = app.buttons["sym-clamped"]
        XCTAssertTrue(clamped.waitForExistence(timeout: 5))
        clamped.tap()
        wait(1)
        app.buttons["sym-whiteDots"].tap()
        wait(2)
        let start = app.buttons["start-whiteSpot"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        XCTAssertTrue(app.navigationBars.buttons["はじめる"].waitForExistence(timeout: 5))
        wait(2)
        app.navigationBars.buttons["はじめる"].tap()

        // 治療のチェック。
        let temp = app.textFields["temp"]
        XCTAssertTrue(temp.waitForExistence(timeout: 5))
        wait(1)
        temp.tap()
        temp.typeText("25.5")
        app.buttons["save-temp"].tap()
        XCTAssertTrue(app.staticTexts["25.5℃"].waitForExistence(timeout: 3))
        app.buttons["mood-same"].tap()
        app.buttons["changed"].tap()
        wait(2)

        // 計算。
        app.tabBars.buttons["塩・薬の計算"].tap()
        let cl = app.textFields["calc-liters"]
        XCTAssertTrue(cl.waitForExistence(timeout: 5))
        wait(2)

        // 治療タブ → 中身 → 終える。
        app.tabBars.buttons["治療"].tap()
        let row = app.staticTexts["Fuku・白点病"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        wait(2)
        let end = app.buttons["end-care"]
        app.swipeUp()
        XCTAssertTrue(end.waitForExistence(timeout: 5))
        end.tap()
        XCTAssertTrue(app.navigationBars.buttons["終える"].waitForExistence(timeout: 5))
        wait(2)
        app.navigationBars.buttons["終える"].tap()
        wait(1)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        wait(1)

        for tab in ["金魚・水槽", "設定", "きょう"] {
            app.tabBars.buttons[tab].tap()
            wait(2)
        }
    }

    private func wait(_ s: TimeInterval) { Thread.sleep(forTimeInterval: s) }
}
