import XCTest

final class TankStroll: XCTestCase {
    let app: XCUIApplication = { let a = XCUIApplication(); a.launchArguments = ["-noAds"]; return a }()
    override func setUp() { continueAfterFailure = false }

    /// 立ち上げ → はかる → 水換え → 抱卵 → 目 → 水質 → 日誌 → 設定
    func testA_Start() {
        app.launch()
        go("first")
        let n = app.textFields["tank-name"]; XCTAssertTrue(n.waitForExistence(timeout: 8)); n.tap(); n.typeText("Cube 30")
        go("tank-save")
        XCTAssertTrue(app.staticTexts["およそ 10匹"].waitForExistence(timeout: 8)); sleep(2)
        go("measure")
        for (id, v) in [("in-temp", "24"), ("in-ph", "6.3"), ("in-gh", "5"), ("in-tds", "130")] { let f = app.textFields[id]; XCTAssertTrue(f.waitForExistence(timeout: 8)); f.tap(); f.typeText(v) }
        app.buttons["入力おわり"].firstMatch.tap(); sleep(1)
        go("entry-save")
        go("quick-change"); go("bump5"); XCTAssertEqual(app.staticTexts["amount"].label, "25"); go("entry-save")
        go("quick-brood")
        let b = app.textFields["brood-name"]; XCTAssertTrue(b.waitForExistence(timeout: 8)); b.tap(); b.typeText("Mosura"); go("brood-save")
        sleep(2)
        app.tabBars.buttons["抱卵"].tap()
        XCTAssertTrue(app.staticTexts["あと 21日くらい"].waitForExistence(timeout: 6)); sleep(1)
        go("eyes-Mosura")
        XCTAssertTrue(app.staticTexts["あと 3日くらい"].waitForExistence(timeout: 6)); sleep(1)
        app.tabBars.buttons["水質"].tap(); sleep(2); app.swipeUp(); sleep(1)
        app.tabBars.buttons["日誌"].tap()
        XCTAssertTrue(app.staticTexts["25% 水換え"].waitForExistence(timeout: 6)); sleep(2)
        app.tabBars.buttons["水そう"].tap()
        go("settings"); sleep(2); go("settings-close"); sleep(1)
    }

    /// 開き直す → ふ化してカード → ☆ → 日誌を消す → 水そうを消す
    func testB_Grow() {
        app.launch()
        app.tabBars.buttons["抱卵"].tap()
        go("end-Mosura"); go("end-save")
        XCTAssertTrue(app.buttons["share"].waitForExistence(timeout: 10)); sleep(1); go("card-close")
        app.tabBars.buttons["水そう"].tap()
        XCTAssertTrue(app.staticTexts["およそ 20匹"].waitForExistence(timeout: 6))
        go("quick-loss"); go("bump1"); go("bump1"); go("entry-save")
        XCTAssertTrue(app.staticTexts["およそ 17匹"].waitForExistence(timeout: 6))
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '7日で 3匹'")).firstMatch.waitForExistence(timeout: 6))
        app.tabBars.buttons["日誌"].tap()
        app.buttons["記録のメニュー"].firstMatch.tap(); app.buttons["消す"].firstMatch.tap(); app.buttons["消す"].firstMatch.tap()
        app.tabBars.buttons["水そう"].tap()
        XCTAssertTrue(app.staticTexts["およそ 20匹"].waitForExistence(timeout: 6))
        go("settings"); go("tank-Cube 30"); app.swipeUp(); app.swipeUp(); go("tank-erase"); app.buttons["消す"].firstMatch.tap()
        XCTAssertTrue(app.buttons["first"].waitForExistence(timeout: 8))
    }

    func testC_Photo() {
        app.launch()
        if app.buttons["first"].waitForExistence(timeout: 4) { go("first"); app.textFields["tank-name"].tap(); app.textFields["tank-name"].typeText("Cube"); go("tank-save") }
        go("quick-note"); app.buttons["写真をそえる"].tap()
        let p = app.images.matching(identifier: "PXGGridLayout-Info").firstMatch
        XCTAssertTrue(p.waitForExistence(timeout: 25)); p.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons["写真をやめる"].waitForExistence(timeout: 25))
        go("entry-save"); app.terminate(); app.launch()
        app.tabBars.buttons["日誌"].tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label == '写真'")).firstMatch.waitForExistence(timeout: 8))
    }

    /// 底砂（広告）：許可しなくても出て、タブと重ならない
    func testD_Gravel() {
        app.launchArguments = []; app.launch()
        if app.buttons["first"].waitForExistence(timeout: 4) { go("first"); let n = app.textFields["tank-name"]; XCTAssertTrue(n.waitForExistence(timeout: 8)); n.tap(); n.typeText("Cube 30"); go("tank-save") }
        let no = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.buttons.element(boundBy: 0)
        if no.waitForExistence(timeout: 25) { no.tap() }
        let ad = app.webViews.firstMatch; XCTAssertTrue(ad.waitForExistence(timeout: 40)); sleep(2)
        XCTAssertLessThanOrEqual(ad.frame.maxY, app.tabBars.firstMatch.frame.minY + 1)
        for t in ["抱卵", "水質", "日誌", "水そう"] { app.tabBars.buttons[t].tap(); sleep(1) }
        go("measure")
    }

    private func go(_ id: String) { let e = app.descendants(matching: .any)[id].firstMatch; XCTAssertTrue(e.waitForExistence(timeout: 8), id); e.tap() }
}
