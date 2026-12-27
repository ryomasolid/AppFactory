import XCTest

final class ForestTrail: XCTestCase {
    let app = XCUIApplication()
    override func setUpWithError() throws { continueAfterFailure = false; app.launchArguments = ["-quiet"]; app.launch(); open() }

    func testA_Season() {
        tap("today"); tap("mood-0")
        write("room", "21"); write("grams", "96"); write("memo", "Nuts x9")
        tap("keep")
        XCTAssertTrue(app.staticTexts["Nuts x9"].waitForExistence(timeout: 8)); XCTAssertTrue(app.staticTexts["96g"].exists)
        app.terminate(); app.launch()
        XCTAssertTrue(app.staticTexts["Nuts x9"].waitForExistence(timeout: 8))
        app.tabBars.buttons["手帳"].tap(); XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Nuts x9'")).firstMatch.waitForExistence(timeout: 5))
        for t in ["季節", "ごはん", "巣箱"] { app.tabBars.buttons[t].tap(); XCTAssertTrue(app.navigationBars[t].waitForExistence(timeout: 5)) }
    }

    func testB_Cold() {
        tap("today"); tap("sleep-2"); write("room", "12"); tap("keep")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '寒くて 起きられない'")).firstMatch.waitForExistence(timeout: 8))
        tap("today"); tap("sleep-0"); write("room", "22"); tap("keep")
        XCTAssertTrue(app.staticTexts["22℃"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '寒くて 起きられない'")).firstMatch.exists)
    }

    func testC_Photo() {
        tap("today")
        let off = app.buttons["写真をはずす"], on = app.buttons["写真をはる"]
        for _ in 0..<5 where !(on.exists && on.isHittable) && !(off.exists && off.isHittable) { app.swipeUp() }
        if off.exists { off.tap() }
        on.tap()
        let p = app.images.matching(identifier: "PXGGridLayout-Info").firstMatch
        XCTAssertTrue(p.waitForExistence(timeout: 25)); p.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(off.waitForExistence(timeout: 25))
        tap("keep"); app.terminate(); app.launch(); app.tabBars.buttons["手帳"].tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label == '写真'")).firstMatch.waitForExistence(timeout: 8))
    }

    /// 追跡を断っても、下に広告（練習用）が出て、画面が使えること
    func testD_Ad() {
        app.terminate(); app.launchArguments = []; app.launch(); open()
        let no = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.buttons.element(boundBy: 0)
        if no.waitForExistence(timeout: 25) { no.tap() }
        XCTAssertTrue(app.webViews.firstMatch.waitForExistence(timeout: 40))
        app.tabBars.buttons["ごはん"].tap(); XCTAssertTrue(app.navigationBars["ごはん"].waitForExistence(timeout: 5))
    }

    private func open() {
        if app.buttons["begin"].waitForExistence(timeout: 4) { tap("begin"); let n = app.textFields["name"]; XCTAssertTrue(n.waitForExistence(timeout: 8)); n.tap(); n.typeText("Kurumi"); app.buttons["入力おわり"].tap(); tap("decide") }
    }
    private func tap(_ id: String) { let e = app.descendants(matching: .any)[id].firstMatch; _ = e.waitForExistence(timeout: 6); for _ in 0..<5 where !e.isHittable { app.swipeUp() }; e.tap() }
    private func write(_ id: String, _ t: String) {
        let e = app.descendants(matching: .any)[id].firstMatch; for _ in 0..<5 where !e.isHittable { app.swipeUp() }
        // 右よせの欄なので、右はしを押して 文字のうしろに カーソルを置く
        e.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap(); if let v = e.value as? String, Double(v) != nil { e.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: v.count)) }
        e.typeText(t); app.buttons["入力おわり"].tap()
    }
}
