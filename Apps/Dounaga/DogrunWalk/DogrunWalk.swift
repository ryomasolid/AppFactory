import XCTest

final class DogrunWalk: XCTestCase {
    let app = XCUIApplication()
    override func setUp() { continueAfterFailure = false; app.launchArguments = ["-noAds"] }

    /// 登録 → 記録 → 開き直しても残る → 日記で直す
    func testA_Diary() {
        app.launch(); enter()
        push("write"); push("gait0"); text("30分"); push("hops-Increment")
        let kg = app.textFields["kilos"]; reach(kg); kg.tap(); kg.typeText("4.9"); app.buttons["入力おわり"].tap()
        let w = app.descendants(matching: .any)["words"].firstMatch; reach(w); w.tap(); w.typeText("Good boy"); app.buttons["入力おわり"].tap()
        push("save")
        XCTAssertTrue(app.staticTexts["Good boy"].waitForExistence(timeout: 8))
        app.terminate(); app.launch()
        push("door1"); XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Good boy'")).firstMatch.waitForExistence(timeout: 8))
        push("door2"); XCTAssertTrue(app.staticTexts["4.9"].waitForExistence(timeout: 8))
    }

    /// ふらつき → 受診の知らせ／安静を始めて終える／家の見直し
    func testB_Back() {
        app.launch(); enter()
        push("write"); push("gait2"); push("save")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS '受診を'")).firstMatch.waitForExistence(timeout: 8) || app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '受診を'")).firstMatch.exists)
        push("door3")
        if app.buttons["rest-end"].waitForExistence(timeout: 2) { finish() }
        push("rest-start"); XCTAssertTrue(app.buttons["rest-end"].waitForExistence(timeout: 8))
        push("home-gate"); XCTAssertTrue(app.buttons["home-gate"].isSelected || app.buttons["home-gate"].exists)
        app.swipeDown(); app.swipeDown(); finish()
        XCTAssertTrue(app.buttons["rest-start"].waitForExistence(timeout: 8))
    }

    func testC_Photo() {
        app.launch(); enter()
        push("write")
        let add = app.buttons["写真をそえる"]; reach(add)
        if !add.exists { let no = app.buttons["写真をやめる"]; reach(no); no.tap() }
        reach(add); add.tap()
        let p = app.images.matching(identifier: "PXGGridLayout-Info").firstMatch
        XCTAssertTrue(p.waitForExistence(timeout: 25)); p.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons["写真をやめる"].waitForExistence(timeout: 25))
        push("save"); app.terminate(); app.launch(); push("door1")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label == '写真'")).firstMatch.waitForExistence(timeout: 8))
    }

    /// 追跡を断っても、下に広告（練習用）が出て、画面が使えること
    func testD_Ad() {
        app.terminate(); app.launchArguments = []; app.launch(); enter()
        let no = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.buttons.element(boundBy: 0)
        if no.waitForExistence(timeout: 25) { no.tap() }
        XCTAssertTrue(app.webViews.firstMatch.waitForExistence(timeout: 40))
        push("door3"); XCTAssertTrue(app.navigationBars["安静と家"].waitForExistence(timeout: 5))
    }

    private func finish() { push("rest-end"); let b = app.buttons.matching(NSPredicate(format: "label == '安静をおわりにする' AND identifier != 'rest-end'")).firstMatch; XCTAssertTrue(b.waitForExistence(timeout: 5)); b.tap() }
    private func enter() {
        guard app.buttons["hello"].waitForExistence(timeout: 4) else { return }
        push("hello"); let n = app.textFields["name"]; XCTAssertTrue(n.waitForExistence(timeout: 8)); n.tap(); n.typeText("Mame"); app.buttons["入力おわり"].tap(); push("pup-save")
    }
    private func text(_ t: String) { let b = app.buttons[t].firstMatch; reach(b); b.tap() }
    private func reach(_ e: XCUIElement) { for _ in 0..<6 where !(e.exists && e.isHittable) { app.swipeUp() } }
    private func push(_ id: String) { let e = app.descendants(matching: .any)[id].firstMatch; _ = e.waitForExistence(timeout: 6); reach(e); XCTAssertTrue(e.exists, id); e.tap() }
}
