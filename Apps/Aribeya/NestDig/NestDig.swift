import XCTest

final class NestDig: XCTestCase {
    let app = XCUIApplication()
    override func setUp() {
        continueAfterFailure = false; app.launchArguments = ["-plain"]; app.launch()
        if app.buttons["start"].waitForExistence(timeout: 4) { hit("start"); let n = app.textFields["nest-name"]; XCTAssertTrue(n.waitForExistence(timeout: 8)); n.tap(); n.typeText("Nest One"); app.buttons["入力おわり"].tap(); hit("nest-ok") }
    }

    func testA_Count() {
        hit("observe"); flip(); hit("plus-workers"); hit("plus-eggs"); hit("care-honey")
        let f = app.descendants(matching: .any)["found"].firstMatch; show(f); f.tap(); f.typeText("Busy ants"); app.buttons["入力おわり"].tap()
        hit("record")
        XCTAssertTrue(has("働きアリ1、卵1"))
        app.terminate(); app.launch()
        XCTAssertTrue(has("働きアリ1、卵1"))
        hit("tab2"); XCTAssertTrue(has("Busy ants")); hit("tab1"); XCTAssertTrue(has("はじめての 働きアリ")); hit("tab3"); XCTAssertTrue(has("女王を つかまえたら"))
    }

    func testB_Winter() {
        hit("did-water"); XCTAssertTrue(has("あと7日"))
        hit("winter"); app.buttons["冬眠にする"].tap(); XCTAssertTrue(has("冬眠 1日目"))
        for _ in 0..<4 { app.swipeDown() }
        XCTAssertTrue(has("あと14日")); XCTAssertFalse(app.buttons["did-honey"].exists)
        hit("winter"); app.buttons["目ざめた"].tap(); XCTAssertTrue(has("冬眠を はじめる"))
    }

    func testC_Photo() {
        hit("observe"); let add = app.buttons["写真をつける"]; show(add); add.tap()
        let p = app.images.matching(identifier: "PXGGridLayout-Info").firstMatch
        XCTAssertTrue(p.waitForExistence(timeout: 25)); p.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons["写真を外す"].waitForExistence(timeout: 25)); hit("record")
        app.terminate(); app.launch(); hit("tab2"); XCTAssertTrue(has("写真"))
    }

    /// 追跡を断っても、下に広告（練習用）が出て、画面が使えること
    func testD_Ad() {
        app.terminate(); app.launchArguments = []; app.launch()
        let no = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.buttons.element(boundBy: 0)
        if no.waitForExistence(timeout: 25) { no.tap() }
        XCTAssertTrue(app.webViews.firstMatch.waitForExistence(timeout: 40))
        hit("tab1"); XCTAssertTrue(has("町の大きさ"))
    }

    private func flip() { let s = app.switches["counting"].firstMatch; XCTAssertTrue(s.waitForExistence(timeout: 6)); if !app.buttons["plus-workers"].exists { s.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap() } }
    private func has(_ t: String) -> Bool { app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", t)).firstMatch.waitForExistence(timeout: 8) }
    private func show(_ e: XCUIElement) { for _ in 0..<6 where !(e.exists && e.isHittable) { app.swipeUp() } }
    private func hit(_ id: String) { let e = app.descendants(matching: .any)[id].firstMatch; _ = e.waitForExistence(timeout: 6); show(e); e.tap() }
}
