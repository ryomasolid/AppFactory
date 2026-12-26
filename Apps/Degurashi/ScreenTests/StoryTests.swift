import XCTest

final class StoryTests: XCTestCase {
    let app = XCUIApplication()

    /// 登録 → 歯と体重 → ひとこと → おやつ・水 → 日記帳 → グラフ → 食べもの → 設定
    func test1_FirstPage() {
        app.launch()
        push(app.buttons["welcome"])
        push(app.textFields["degu-name"])
        app.textFields["degu-name"].typeText("Mame")
        push(app.buttons["degu-save"])
        let words = app.descendants(matching: .any)["words"].firstMatch
        push(words)
        words.typeText("Singing all morning")
        push(app.buttons["words-done"])
        push(app.buttons["check-Mame"])
        for n in [2, 4] { push(app.buttons["tooth-\(n)"]); sleep(1) }
        push(app.textFields["grams"])
        app.textFields["grams"].typeText("230")
        app.buttons["入力おわり"].firstMatch.tap()
        sleep(1)
        push(app.buttons["mood-lively"])
        push(app.buttons["check-save"])
        XCTAssertTrue(app.staticTexts["ごきげん・230g"].waitForExistence(timeout: 5))
        push(app.buttons["treat-オオバコ"])
        app.swipeUp()
        push(app.buttons["water-up"])
        XCTAssertEqual(app.staticTexts["water"].label, "50 mL")
        sleep(1)
        app.tabBars.buttons["日記帳"].tap()
        push(app.staticTexts["Singing all morning"])
        app.swipeUp()
        push(app.buttons["この日をカードにする"])
        XCTAssertTrue(app.buttons["シェアする"].waitForExistence(timeout: 5))
        sleep(2)
        app.swipeDown(velocity: .fast)
        sleep(1)
        app.tabBars.buttons["歯と体重"].tap()
        XCTAssertTrue(app.staticTexts["オレンジ"].waitForExistence(timeout: 5))
        sleep(2)
        app.tabBars.buttons["食べもの"].tap()
        sleep(1)
        app.swipeUp()
        sleep(1)
        app.tabBars.buttons["きょう"].tap()
        push(app.buttons["settings"])
        sleep(1)
        push(app.buttons["home-close"])
        sleep(1)
    }

    /// test1 のあと：開き直しても残り、消すと最初にもどる。
    func test2_ReopenAndRemove() {
        app.launch()
        XCTAssertTrue(app.staticTexts["ごきげん・230g"].waitForExistence(timeout: 8))
        push(app.buttons["settings"])
        push(app.buttons["degu-Mame"])
        push(app.buttons["この子を消す"])
        push(app.buttons["消す"].firstMatch)
        XCTAssertTrue(app.buttons["welcome"].waitForExistence(timeout: 8))
    }

    /// 写真をはると、すぐに保存されて残る。
    func test3_Photo() {
        app.launch()
        if app.buttons["welcome"].waitForExistence(timeout: 4) {
            push(app.buttons["welcome"])
            push(app.textFields["degu-name"])
            app.textFields["degu-name"].typeText("Mame")
            push(app.buttons["degu-save"])
        }
        push(app.buttons["写真をはる"])
        let shot = app.images.matching(NSPredicate(format: "identifier == 'PXGGridLayout-Info'")).firstMatch
        XCTAssertTrue(shot.waitForExistence(timeout: 25))
        shot.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons["はがす"].waitForExistence(timeout: 25))
        app.terminate()
        app.launch()
        push(app.buttons["はがす"])
        XCTAssertTrue(app.buttons["写真をはる"].waitForExistence(timeout: 8))
    }

    private func push(_ e: XCUIElement) {
        XCTAssertTrue(e.waitForExistence(timeout: 8), "\(e)")
        e.tap()
    }
}
