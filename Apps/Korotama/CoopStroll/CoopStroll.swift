import XCTest

final class CoopStroll: XCTestCase {
    let app: XCUIApplication = { let a = XCUIApplication(); a.launchArguments = ["-noAds"]; return a }()
    override func setUpWithError() throws { continueAfterFailure = false }

    /// 登録 → たまご → ようす → 明るい時間 → こよみ・カード → うずら → ふ化 → 設定
    func testA_Morning() {
        app.launch()
        tap("hello")
        let n = app.textFields["name"]; XCTAssertTrue(n.waitForExistence(timeout: 8)); n.tap(); n.typeText("Kinako")
        app.buttons["メス"].tap()
        tap("quail-save")
        tap("gather"); sleep(1); tap("hole-1")
        XCTAssertEqual(app.staticTexts["count"].label, "2")
        tap("egg-1"); tap("shell-pale"); sleep(1); tap("shell-done")
        XCTAssertTrue(app.buttons["たまご もようがうすい"].waitForExistence(timeout: 6))
        tap("write")
        let w = app.descendants(matching: .any)["words"].firstMatch
        XCTAssertTrue(w.waitForExistence(timeout: 8)); w.tap(); w.typeText("Two eggs today")
        app.buttons["入力おわり"].firstMatch.tap(); sleep(1)
        let g = app.textFields["gram-Kinako"]; g.tap(); g.typeText("142")
        app.buttons["入力おわり"].firstMatch.tap()
        tap("note-save")
        XCTAssertTrue(app.staticTexts["Two eggs today"].waitForExistence(timeout: 6)); sleep(1)
        app.swipeUp(); tap("light"); sleep(1); app.buttons["体を休ませたい"].tap(); sleep(1); app.buttons["産んでほしい"].tap(); tap("light-save")
        app.tabBars.buttons["こよみ"].tap()
        tap("month-card"); XCTAssertTrue(app.buttons["share"].waitForExistence(timeout: 6)); sleep(2); tap("card-close")
        app.tabBars.buttons["うずら"].tap()
        XCTAssertTrue(app.staticTexts["142g"].waitForExistence(timeout: 6)); sleep(1)
        app.tabBars.buttons["ふ化"].tap()
        tap("hatch-start"); tap("hatch-go")
        XCTAssertTrue(app.staticTexts["0日目"].waitForExistence(timeout: 6)); sleep(2)
        app.tabBars.buttons["たまご"].tap(); app.swipeDown()
        tap("prefs"); sleep(2); tap("prefs-close"); sleep(1)
    }

    /// 開き直す → ようすの赤い知らせ → ふ化の終わり → 取り消し → 最後の1羽を消す
    func testB_LaterDays() {
        app.launch()
        XCTAssertEqual(app.staticTexts["count"].label, "2")
        tap("write"); app.swipeUp(); app.swipeUp(); tap("trouble-strain"); tap("note-save")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '卵づまりかもしれません'")).firstMatch.waitForExistence(timeout: 6))
        tap("egg-0"); tap("egg-toss"); sleep(1)
        XCTAssertEqual(app.staticTexts["count"].label, "1")
        app.tabBars.buttons["ふ化"].tap()
        tap("hatch-finish")
        for _ in 0..<2 { app.buttons["born-Increment"].tap() }
        tap("born-save")
        XCTAssertTrue(app.staticTexts["6このうち 2羽が生まれました"].waitForExistence(timeout: 6))
        app.tabBars.buttons["うずら"].tap()
        tap("quail-Kinako"); tap("quail-erase"); app.buttons["消す"].firstMatch.tap()
        XCTAssertTrue(app.buttons["hello"].waitForExistence(timeout: 8))
    }

    func testC_Photo() {
        app.launch()
        if app.buttons["hello"].waitForExistence(timeout: 4) { tap("hello"); app.textFields["name"].tap(); app.textFields["name"].typeText("Kinako"); tap("quail-save") }
        tap("write"); app.buttons["写真をつける"].tap()
        let p = app.images.matching(identifier: "PXGGridLayout-Info").firstMatch
        XCTAssertTrue(p.waitForExistence(timeout: 25)); p.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons["photo-off"].waitForExistence(timeout: 25))
        tap("note-save"); app.terminate(); app.launch()
        tap("write"); XCTAssertTrue(app.buttons["photo-off"].waitForExistence(timeout: 8))
    }

    /// 広告つきで登録 → 許可はしない → 立て札 → たまごを足せる
    func testD_Signpost() {
        app.launchArguments = []; app.launch()
        if app.buttons["hello"].waitForExistence(timeout: 4) { tap("hello"); app.textFields["name"].tap(); app.textFields["name"].typeText("Kinako"); tap("quail-save") }
        let no = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.buttons.element(boundBy: 0)
        if no.waitForExistence(timeout: 25) { no.tap() }
        let ad = app.webViews.firstMatch; XCTAssertTrue(ad.waitForExistence(timeout: 40)); sleep(2)
        XCTAssertLessThanOrEqual(ad.frame.maxY, app.tabBars.firstMatch.frame.minY + 1)
        for t in ["こよみ", "うずら", "ふ化", "たまご"] { app.tabBars.buttons[t].tap(); sleep(1) }
        tap("gather")
    }

    private func tap(_ id: String) { let e = app.descendants(matching: .any)[id].firstMatch; XCTAssertTrue(e.waitForExistence(timeout: 8), id); e.tap() }
}
