import XCTest

/// はじめての起動から、登録 → 日記 → トリミング → 体重・予防 → 設定 をひと回りする（審査用の画面収録にも使う）。
final class Walkthrough: XCTestCase {
    func testFirstDay() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-calm"]
        app.launch()
        rest(2)

        app.buttons["うちの子を登録する"].tap()
        let name = app.textFields["dog-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Mugi")
        rest(1)
        app.navigationBars.buttons["保存"].tap()
        rest(2)

        // 日記
        app.buttons["write-today"].tap()
        XCTAssertTrue(app.buttons["mood-happy"].waitForExistence(timeout: 5))
        app.buttons["mood-happy"].tap()
        rest(1)
        app.steppers["walk-count"].buttons.element(boundBy: 1).tap()
        app.steppers["walk-count"].buttons.element(boundBy: 1).tap()
        for _ in 0..<6 { app.steppers["walk-minutes"].buttons.element(boundBy: 1).tap() }
        rest(1)
        app.navigationBars.buttons["保存"].tap()
        rest(2)
        XCTAssertTrue(app.staticTexts["散歩30分"].waitForExistence(timeout: 5))

        // トリミング
        app.tabBars.buttons["トリミング"].tap()
        rest(1)
        app.buttons["add-trim"].tap()
        XCTAssertTrue(app.buttons["テディベアカット"].waitForExistence(timeout: 5))
        app.buttons["テディベアカット"].tap()
        rest(1)
        app.navigationBars.buttons["保存"].tap()
        rest(2)
        XCTAssertTrue(app.staticTexts["カットしたて"].waitForExistence(timeout: 5))

        // 体重と予防
        app.tabBars.buttons["けんこう"].tap()
        rest(1)
        app.buttons["add-weight"].tap()
        let kg = app.textFields["weight-kg"]
        XCTAssertTrue(kg.waitForExistence(timeout: 5))
        kg.typeText("3.2")
        app.navigationBars.buttons["保存"].tap()
        rest(2)
        XCTAssertTrue(app.staticTexts["3.20kg"].waitForExistence(timeout: 5))
        app.staticTexts["フィラリアの薬"].tap()
        rest(1)
        app.buttons["done-heartworm"].tap()
        rest(2)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        rest(2)

        app.tabBars.buttons["設定"].tap()
        rest(3)
        app.tabBars.buttons["日記"].tap()
        rest(2)
    }

    /// 予防の記録をタップしてなおし、けせること。
    func testEditAndDeleteCare() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-calm"]
        app.launch()
        if app.buttons["うちの子を登録する"].waitForExistence(timeout: 3) {
            app.buttons["うちの子を登録する"].tap()
            let name = app.textFields["dog-name"]
            XCTAssertTrue(name.waitForExistence(timeout: 5))
            name.tap()
            name.typeText("Mugi")
            app.navigationBars.buttons["保存"].tap()
        }

        app.tabBars.buttons["けんこう"].tap()
        XCTAssertTrue(app.staticTexts["混合ワクチン"].waitForExistence(timeout: 5))
        app.staticTexts["混合ワクチン"].tap()
        app.buttons["done-combo"].tap()

        let row = app.buttons["shot-row"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        let memo = app.textFields["メモ"]
        XCTAssertTrue(memo.waitForExistence(timeout: 5))
        memo.tap()
        memo.typeText("Memo1")
        app.navigationBars.buttons["保存"].tap()
        XCTAssertTrue(app.staticTexts["Memo1"].waitForExistence(timeout: 5))

        let before = app.buttons.matching(identifier: "shot-row").count
        app.buttons["shot-row"].firstMatch.tap()
        XCTAssertTrue(app.buttons["delete-shot"].waitForExistence(timeout: 5))
        app.buttons["delete-shot"].tap()
        let confirm = app.buttons["けす"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(app.staticTexts["Memo1"].waitForNonExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(identifier: "shot-row").count, before - 1)
    }

    /// アルバムから選んだ写真を、切りぬいてからのせられること。
    func testCropPhoto() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-calm"]
        app.launch()
        if app.buttons["うちの子を登録する"].waitForExistence(timeout: 3) {
            app.buttons["うちの子を登録する"].tap()
            let name = app.textFields["dog-name"]
            XCTAssertTrue(name.waitForExistence(timeout: 5))
            name.tap()
            name.typeText("Mugi")
            app.navigationBars.buttons["保存"].tap()
        }
        app.buttons["write-today"].tap()
        let slot = app.buttons["photo-slot"].firstMatch
        XCTAssertTrue(slot.waitForExistence(timeout: 5))
        slot.tap()
        let album = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'アルバムから選'")).firstMatch
        XCTAssertTrue(album.waitForExistence(timeout: 5))
        album.tap()
        rest(3)
        snap(app, "picker")
        // 写真ピッカーは別プロセスなので、1枚目のあたりを座標でタップする。
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.43)).tap()

        let done = app.buttons["crop-done"]
        XCTAssertTrue(done.waitForExistence(timeout: 10))
        app.buttons["正方形"].tap()
        rest(1)
        app.pinch(withScale: 2, velocity: 1)
        rest(1)
        snap(app, "cropper")
        done.tap()
        rest(2)
        snap(app, "after-crop")
        XCTAssertFalse(done.exists)
    }

    private func snap(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func rest(_ seconds: TimeInterval) {
        Thread.sleep(forTimeInterval: seconds)
    }
}
