import XCTest

final class WalkTests: XCTestCase {
    private let app: XCUIApplication = { let a = XCUIApplication(); a.launchArguments = ["-noAds"]; return a }()

    /// はじめての日：登録 → とさか → 日記 → カード → こよみ → パニック → 体重 → 設定。
    func testFirstDay() {
        app.launch()
        tap(app.buttons["hello-add"])
        tap(app.textFields["bird-name"])
        app.textFields["bird-name"].typeText("Popo")
        tap(app.buttons["bird-save"])
        for c in ["up", "flat", "soft"] { tap(app.buttons["crest-\(c)"]); sleep(1) }
        tap(app.buttons["write-note"])
        let words = app.descendants(matching: .any)["note-words"].firstMatch
        tap(words)
        words.typeText("Whistled a new song")
        app.buttons["閉じる"].firstMatch.tap()
        tap(app.textFields["note-grams"])
        app.textFields["note-grams"].typeText("92.5")
        app.buttons["閉じる"].firstMatch.tap()
        reach(app.buttons["appetite-good"])
        reach(app.buttons["dropping-usual"])
        tap(app.buttons["note-save"])
        reach(app.buttons["make-card"])
        sleep(2)
        tap(app.buttons["card-close"])
        app.tabBars.buttons["こよみ"].tap()
        XCTAssertTrue(app.staticTexts["Whistled a new song"].waitForExistence(timeout: 5))
        sleep(1)
        app.tabBars.buttons["よる"].tap()
        tap(app.buttons["panic-add"])
        app.switches["panic-lamp"].switches.firstMatch.tap()
        tap(app.buttons["panic-save"])
        XCTAssertTrue(app.staticTexts["quiet-days"].waitForExistence(timeout: 5))
        sleep(1)
        app.tabBars.buttons["体重"].tap()
        XCTAssertTrue(app.staticTexts["latest-grams"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["latest-grams"].label, "92.5g")
        sleep(1)
        app.tabBars.buttons["とまり木"].tap()
        tap(app.buttons["open-settings"])
        sleep(1)
        tap(app.buttons["settings-close"])
        sleep(1)
    }

    /// 開き直しても残り、消すと最初の画面にもどる（testFirstDay のあと）。
    func testLaterKeepAndErase() {
        app.launch()
        XCTAssertTrue(app.staticTexts["きょうは「ふんわり」"].waitForExistence(timeout: 8))
        tap(app.buttons["open-settings"])
        tap(app.buttons.matching(NSPredicate(format: "label CONTAINS 'Popo'")).firstMatch)
        app.swipeUp()
        tap(app.buttons["この子の記録をすべて消す"])
        tap(app.buttons["すべて消す"].firstMatch)
        XCTAssertTrue(app.buttons["hello-add"].waitForExistence(timeout: 8))
    }

    /// 写真をえらんで保存すると、ホームに出る。
    func testPhoto() {
        app.launch()
        if app.buttons["hello-add"].waitForExistence(timeout: 4) {
            tap(app.buttons["hello-add"])
            tap(app.textFields["bird-name"])
            app.textFields["bird-name"].typeText("Popo")
            tap(app.buttons["bird-save"])
        }
        tap(app.buttons["write-note"])
        tap(app.buttons["写真をえらぶ"])
        let shot = app.images.matching(NSPredicate(format: "identifier == 'PXGGridLayout-Info'")).firstMatch
        XCTAssertTrue(shot.waitForExistence(timeout: 25))
        shot.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons["写真をかえる"].waitForExistence(timeout: 25))
        tap(app.buttons["note-save"])
        XCTAssertTrue(app.descendants(matching: .any)["写真"].firstMatch.waitForExistence(timeout: 8))
    }

    /// 広告つきで開く。追跡はことわる。
    func testSeedTray() {
        app.launchArguments = []
        app.launch()
        if app.buttons["hello-add"].waitForExistence(timeout: 4) {
            tap(app.buttons["hello-add"])
            tap(app.textFields["bird-name"])
            app.textFields["bird-name"].typeText("Popo")
            tap(app.buttons["bird-save"])
        }
        let refuse = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.buttons.element(boundBy: 0)
        if refuse.waitForExistence(timeout: 25) { refuse.tap() }
        let ad = app.webViews.firstMatch
        XCTAssertTrue(ad.waitForExistence(timeout: 40))
        sleep(2)
        XCTAssertLessThanOrEqual(ad.frame.maxY, app.tabBars.firstMatch.frame.minY + 1)
        for t in ["こよみ", "よる", "体重", "とまり木"] { app.tabBars.buttons[t].tap(); sleep(1) }
        tap(app.buttons["crest-up"])
    }

    private func tap(_ e: XCUIElement) {
        XCTAssertTrue(e.waitForExistence(timeout: 8), "\(e)")
        e.tap()
    }

    private func reach(_ e: XCUIElement) {
        XCTAssertTrue(e.waitForExistence(timeout: 8), "\(e)")
        for _ in 0..<4 where !e.isHittable { app.swipeUp(velocity: .slow) }
        e.tap()
    }
}
