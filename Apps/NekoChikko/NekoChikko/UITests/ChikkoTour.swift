import XCTest

/// 登録（オス）→ おしっこ 中・小 → 力みつきのおしっこ（急ぎの注意）→ うんち → 吐いた → 水 → 記録 → 体重 → 設定。
/// 審査に添える画面収録でも流す（scheme NekoChikkoWalkthrough）。
final class ChikkoTour: XCTestCase {
    func testOneDay() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-noAds"]
        app.launch()
        hold(2)

        app.buttons["うちの猫を登録する"].tap()
        let name = app.textFields["cat-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Mugi")
        app.buttons["オス"].tap()
        hold(1)
        app.navigationBars.buttons["保存"].tap()
        hold(2)

        // ワンタップのおしっこ
        let medium = app.buttons["pee-中"]
        XCTAssertTrue(medium.waitForExistence(timeout: 5))
        medium.tap()
        hold(2)
        app.buttons["pee-小"].tap()
        hold(5)

        // 力んでいる（オス）
        app.buttons["pee-detail"].tap()
        let strain = app.switches["flag-strain"]
        XCTAssertTrue(strain.waitForExistence(timeout: 5))
        strain.switches.firstMatch.tap()
        hold(2)
        app.navigationBars.buttons["保存"].tap()
        XCTAssertTrue(app.staticTexts["力んでも出ない（オス）"].waitForExistence(timeout: 5))
        hold(2)

        // うんち
        app.buttons["add-poop"].tap()
        XCTAssertTrue(app.navigationBars.buttons["保存"].waitForExistence(timeout: 5))
        hold(1)
        app.navigationBars.buttons["保存"].tap()
        hold(1)

        // 吐いた
        app.buttons["add-vomit"].tap()
        XCTAssertTrue(app.navigationBars.buttons["保存"].waitForExistence(timeout: 5))
        hold(1)
        app.navigationBars.buttons["保存"].tap()
        hold(1)

        // 水
        app.swipeUp()
        let water = app.textFields["water-ml"]
        XCTAssertTrue(water.waitForExistence(timeout: 5))
        water.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        water.typeText("180")
        app.buttons["save-water"].tap()
        hold(2)

        app.tabBars.buttons["記録"].tap()
        hold(2)

        app.tabBars.buttons["水・体重"].tap()
        let kg = app.textFields["weight-kg"]
        XCTAssertTrue(kg.waitForExistence(timeout: 5))
        kg.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        kg.typeText("5.4")
        app.buttons["save-weight"].tap()
        hold(2)

        app.tabBars.buttons["設定"].tap()
        hold(2)
        app.tabBars.buttons["きょう"].tap()
        hold(1)
    }

    private func hold(_ s: TimeInterval) { Thread.sleep(forTimeInterval: s) }
}
