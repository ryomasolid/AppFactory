import XCTest

/// はじめての1日：登録 → おなかチェック（うんちが小さい）→ 部屋の温度 → 体重 → 換毛期 → ブラッシング → 設定。
/// 審査に添える画面収録でも流す（scheme UsaMoguWalkthrough）。
final class FirstDayTour: XCTestCase {
    func testFirstDay() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-noAds"]
        app.launch()
        wait(2)

        app.buttons["うちの子を登録する"].tap()
        let name = app.textFields["bunny-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Mochi")
        wait(1)
        app.navigationBars.buttons["保存"].tap()
        wait(2)

        // いつもどおりのチェック
        let open = app.buttons["open-check"]
        XCTAssertTrue(open.waitForExistence(timeout: 5))
        open.tap()
        XCTAssertTrue(app.buttons["drop-normal"].waitForExistence(timeout: 5))
        wait(1)
        app.navigationBars.buttons["保存"].tap()
        wait(1)

        // うんちが出ていない → うっ滞の注意
        open.tap()
        let none = app.buttons["drop-none"]
        XCTAssertTrue(none.waitForExistence(timeout: 5))
        none.tap()
        wait(1)
        app.navigationBars.buttons["保存"].tap()
        XCTAssertTrue(app.staticTexts["うっ滞のおそれ"].waitForExistence(timeout: 5))
        wait(2)

        // もう一度：出た
        open.tap()
        XCTAssertTrue(app.buttons["drop-plenty"].waitForExistence(timeout: 5))
        app.buttons["drop-plenty"].tap()
        app.navigationBars.buttons["保存"].tap()
        wait(1)
        XCTAssertFalse(app.staticTexts["うっ滞のおそれ"].exists)

        // 部屋の温度
        app.swipeUp()
        let temp = app.textFields["room-temp"]
        XCTAssertTrue(temp.waitForExistence(timeout: 5))
        temp.tap()
        temp.typeText("23")
        app.textFields["room-humidity"].tap()
        app.textFields["room-humidity"].typeText("55")
        app.buttons["save-room"].tap()
        wait(1)

        // 体重
        app.tabBars.buttons["体重"].tap()
        let grams = app.textFields["weigh-grams"]
        XCTAssertTrue(grams.waitForExistence(timeout: 5))
        grams.tap()
        grams.typeText("1580")
        app.buttons["save-weight"].tap()
        wait(2)

        // 換毛期とブラッシング
        app.tabBars.buttons["お手入れ"].tap()
        let molt = app.buttons["start-molt"]
        XCTAssertTrue(molt.waitForExistence(timeout: 5))
        molt.tap()
        XCTAssertTrue(app.buttons["end-molt"].waitForExistence(timeout: 5))
        wait(1)
        app.buttons["done-brushing"].tap()
        wait(2)

        app.tabBars.buttons["設定"].tap()
        wait(2)
        app.tabBars.buttons["おなか"].tap()
        wait(1)
    }

    private func wait(_ seconds: TimeInterval) { Thread.sleep(forTimeInterval: seconds) }
}
