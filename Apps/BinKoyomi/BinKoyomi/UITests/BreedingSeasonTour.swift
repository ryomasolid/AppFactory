import XCTest

/// 登録（まとめて3頭）→ ビン交換と体重 → 見回り（蛹室）→ 段階（前蛹→蛹）→ 予定 → 温度 → 設定。
/// 審査に添える画面収録でも流す（scheme BinKoyomiWalkthrough）。
final class BreedingSeasonTour: XCTestCase {
    func testSeason() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-noAds"]
        app.launch()
        rest(2)

        app.buttons["幼虫を登録する"].tap()
        let line = app.textFields["grub-line"]
        XCTAssertTrue(line.waitForExistence(timeout: 5))
        line.tap()
        line.typeText("Noseyg")
        app.buttons["grub-count-Increment"].firstMatch.tap()
        app.buttons["grub-count-Increment"].firstMatch.tap()
        rest(1)
        app.navigationBars.buttons["保存"].tap()
        rest(2)

        // 個体タブで1頭目を開く
        app.tabBars.buttons["個体"].tap()
        let first = app.staticTexts["OK-01"]
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["OK-03"].exists)
        first.tap()

        // ビン交換と体重
        let swap = app.buttons["do-swap"]
        XCTAssertTrue(swap.waitForExistence(timeout: 5))
        swap.tap()
        let grams = app.textFields["swap-grams"]
        XCTAssertTrue(grams.waitForExistence(timeout: 5))
        grams.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        grams.typeText("12.4")
        rest(1)
        app.navigationBars.buttons["保存"].tap()
        rest(2)

        // 見回り：蛹室
        app.buttons["do-patrol"].tap()
        let chamber = app.switches["flag-chamber"]
        XCTAssertTrue(chamber.waitForExistence(timeout: 5))
        chamber.switches.firstMatch.tap()
        rest(1)
        app.navigationBars.buttons["保存"].tap()
        XCTAssertTrue(app.staticTexts["蛹室を作っています"].waitForExistence(timeout: 5))
        rest(2)

        // 段階を進める（3頭とも1齢から、ここでは1段だけ）
        app.buttons["do-stage"].tap()
        XCTAssertTrue(app.navigationBars.buttons["保存"].waitForExistence(timeout: 5))
        rest(1)
        app.navigationBars.buttons["保存"].tap()
        rest(2)

        // 予定
        app.tabBars.buttons["予定"].tap()
        rest(2)

        // 温度
        app.tabBars.buttons["温度"].tap()
        let now = app.textFields["temp-now"]
        XCTAssertTrue(now.waitForExistence(timeout: 5))
        now.tap()
        now.typeText("27")
        app.buttons["save-temp"].tap()
        rest(2)

        app.tabBars.buttons["設定"].tap()
        rest(2)
        app.tabBars.buttons["予定"].tap()
        rest(1)
    }

    private func rest(_ s: TimeInterval) { Thread.sleep(forTimeInterval: s) }
}
