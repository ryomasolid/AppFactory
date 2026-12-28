import XCTest

final class StrollTests: XCTestCase {
    private let app: XCUIApplication = { let a = XCUIApplication(); a.launchArguments = ["-noAds"]; return a }()
    override func setUp() { continueAfterFailure = false }

    /// 迎える → 記録 → ライト → 日記・はがき → ごはん → からだ → 設定
    func testA_FirstBask() {
        app.launch()
        hit("welcome")
        let name = app.textFields["name"]
        XCTAssertTrue(name.waitForExistence(timeout: 8)); name.tap(); name.typeText("Don")
        hit("dragon-save")
        hit("record")
        flip("hot-on")
        for _ in 0..<2 { hit("hot-up") }
        XCTAssertEqual(app.staticTexts["hot-value"].label, "41℃")
        XCTAssertEqual(app.staticTexts["hot-word"].label, "ちょうどいい")
        flip("cool-on")
        hit("greens-3"); hit("bugs-1")
        app.buttons["カルシウム"].tap()
        app.swipeUp()
        hit("mood-wave")
        app.textFields["weight"].tap(); app.textFields["weight"].typeText("412")
        app.buttons["入力おわり"].firstMatch.tap()
        app.swipeUp()
        let words = app.descendants(matching: .any)["words"].firstMatch
        words.tap(); words.typeText("Basking all day")
        app.buttons["入力おわり"].firstMatch.tap()
        hit("save")
        XCTAssertTrue(app.buttons["きょうの記録をなおす"].waitForExistence(timeout: 6))
        sleep(2)
        app.swipeUp(); hit("lamp"); hit("lamp-new")
        XCTAssertTrue(app.staticTexts["交換まで あと365日"].waitForExistence(timeout: 6))
        app.tabBars.buttons["日記"].tap()
        XCTAssertTrue(app.staticTexts["Basking all day"].waitForExistence(timeout: 6))
        app.buttons.matching(NSPredicate(format: "label ENDSWITH 'のメニュー'")).firstMatch.tap()
        app.buttons["カードにする"].tap()
        XCTAssertTrue(app.buttons["share"].waitForExistence(timeout: 6)); sleep(2)
        hit("card-close")
        app.tabBars.buttons["ごはん"].tap(); sleep(2); app.swipeUp(); sleep(1)
        app.tabBars.buttons["からだ"].tap()
        XCTAssertTrue(app.staticTexts["412g"].waitForExistence(timeout: 6)); sleep(2)
        app.tabBars.buttons["ひなた"].tap(); app.swipeDown()
        hit("prefs"); sleep(2); hit("prefs-close"); sleep(1)
    }

    /// 開き直しても残る → 別の日は白紙 → 記録を消す → 子を消すと最初にもどる
    func testB_ReturnAndLeave() {
        app.launch()
        hit("record")
        XCTAssertEqual(app.staticTexts["hot-value"].label, "41℃")
        app.buttons["やめる"].tap()
        app.tabBars.buttons["日記"].tap()
        app.buttons["日をえらんで書く"].tap()
        XCTAssertTrue(app.switches["hot-on"].waitForExistence(timeout: 6))
        XCTAssertFalse(app.staticTexts["hot-value"].exists)
        hit("greens-2"); hit("save")
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label ENDSWITH 'のメニュー'")).count, 2)
        app.buttons.matching(NSPredicate(format: "label ENDSWITH 'のメニュー'")).element(boundBy: 1).tap()
        app.buttons["この日を消す"].tap()
        app.buttons["消す"].firstMatch.tap()
        sleep(2)
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label ENDSWITH 'のメニュー'")).count, 1)
        app.tabBars.buttons["ひなた"].tap()
        hit("prefs"); hit("profile-Don")
        app.swipeUp()
        app.buttons["この子の記録を消す"].tap(); app.buttons["消す"].firstMatch.tap()
        // 設定の画面は、ホームといっしょに自動で閉じる
        XCTAssertTrue(app.buttons["welcome"].waitForExistence(timeout: 8))
    }

    func testC_Photo() {
        app.launch()
        if app.buttons["welcome"].waitForExistence(timeout: 4) { hit("welcome"); app.textFields["name"].tap(); app.textFields["name"].typeText("Don"); hit("dragon-save") }
        hit("record"); app.swipeUp(); app.swipeUp()
        app.buttons["写真をえらぶ"].tap()
        let p = app.images.matching(identifier: "PXGGridLayout-Info").firstMatch
        XCTAssertTrue(p.waitForExistence(timeout: 25)); p.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons["写真をはずす"].waitForExistence(timeout: 25))
        hit("save"); app.terminate(); app.launch()
        hit("record"); app.swipeUp(); app.swipeUp()
        XCTAssertTrue(app.buttons["写真をはずす"].waitForExistence(timeout: 8))
    }

    /// 広告つき：許可はことわる → 下にテスト広告 → 記録も開ける
    func testD_Pebble() {
        app.launchArguments = []; app.launch()
        if app.buttons["welcome"].waitForExistence(timeout: 4) { hit("welcome"); app.textFields["name"].tap(); app.textFields["name"].typeText("Don"); hit("dragon-save") }
        let no = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.buttons.element(boundBy: 0)
        if no.waitForExistence(timeout: 25) { no.tap() }
        let ad = app.webViews.firstMatch
        XCTAssertTrue(ad.waitForExistence(timeout: 40)); sleep(2)
        XCTAssertLessThanOrEqual(ad.frame.maxY, app.tabBars.firstMatch.frame.minY + 1)
        for t in ["日記", "ごはん", "からだ", "ひなた"] { app.tabBars.buttons[t].tap(); sleep(1) }
        hit("record"); XCTAssertTrue(app.switches["hot-on"].waitForExistence(timeout: 6))
    }

    private func hit(_ id: String) { let b = app.descendants(matching: .any)[id].firstMatch; XCTAssertTrue(b.waitForExistence(timeout: 8), id); b.tap() }
    private func flip(_ id: String) { let s = app.switches[id].firstMatch; XCTAssertTrue(s.waitForExistence(timeout: 8), id); s.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap() }
}
