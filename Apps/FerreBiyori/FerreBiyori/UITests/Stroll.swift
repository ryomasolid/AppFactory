import XCTest

/// まっさらな状態から：登録 → きょうのページ → 遊びタイマー → ふらつき → 各タブ → 設定。
final class Stroll: XCTestCase {
    func testFirstDay() {
        let app = XCUIApplication()
        app.launchArguments = ["-noAds"]
        app.launch()
        press(app.buttons["welcome-add"])
        let name = app.textFields["ferret-name"]
        press(name)
        name.typeText("Anzu")
        press(app.buttons["ferret-save"])

        press(app.buttons["write-today"])
        let memo = app.descendants(matching: .any)["page-memo"].firstMatch
        press(memo)
        memo.typeText("Dancing all day")
        app.buttons["閉じる"].firstMatch.tap()
        let grams = app.textFields["page-grams"]
        press(grams)
        grams.typeText("880")
        app.buttons["閉じる"].firstMatch.tap()
        for id in ["meal-plenty", "poop-good", "pee-good", "energy-lively"] { press(app.buttons[id], app) }
        app.swipeUp()
        app.switches["page-fur"].switches.firstMatch.tap()
        press(app.buttons["fur-tail"], app)
        press(app.buttons["page-save"])
        XCTAssertTrue(app.staticTexts["Dancing all day"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["880g"].exists)
        XCTAssertTrue(app.staticTexts["毛 しっぽ うすい"].exists)

        press(app.buttons["play-start"], app)
        press(app.buttons["play-stop"], app)
        XCTAssertTrue(app.staticTexts["遊び 1分"].waitForExistence(timeout: 5))

        press(app.buttons["wobble-add"], app)
        press(app.buttons["sign-stagger"])
        press(app.buttons["wobble-save"])

        for tab in ["日記", "からだ", "お世話"] {
            app.tabBars.buttons[tab].tap()
            sleep(2)
        }
        press(app.buttons["done-0"])
        XCTAssertTrue(app.staticTexts["あと14日"].waitForExistence(timeout: 5))
        app.tabBars.buttons["ホーム"].tap()
        press(app.buttons["open-settings"])
        sleep(1)
        press(app.buttons["settings-close"])
    }

    /// 開き直しても残っている。1匹目を消すともう1匹に、最後の1匹を消すと最初の画面にもどる。
    func testKeepAndRemove() {
        let app = XCUIApplication()
        app.launchArguments = ["-noAds"]
        app.launch()
        if !app.buttons["welcome-add"].waitForExistence(timeout: 5) { remove(app, all: true) }
        for (n, opener) in [("Uno", "welcome-add"), ("Dos", "もう1匹登録する")] {
            if n == "Dos" { press(app.buttons["open-settings"]) }
            press(app.buttons[opener])
            press(app.textFields["ferret-name"])
            app.textFields["ferret-name"].typeText(n)
            press(app.buttons["ferret-save"])
        }
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["switch-ferret"].waitForExistence(timeout: 8))
        remove(app, all: false)
        XCTAssertTrue(app.buttons["write-today"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["switch-ferret"].exists)
        remove(app, all: true)
        XCTAssertTrue(app.buttons["welcome-add"].waitForExistence(timeout: 8))
    }

    /// 写真をはる → 保存 → 書き出し → 読みこみ。
    func testPhotoAndArchive() {
        let app = XCUIApplication()
        app.launchArguments = ["-noAds"]
        app.launch()
        if app.buttons["welcome-add"].waitForExistence(timeout: 5) {
            press(app.buttons["welcome-add"])
            press(app.textFields["ferret-name"])
            app.textFields["ferret-name"].typeText("Uno")
            press(app.buttons["ferret-save"])
        }
        press(app.buttons["write-today"])
        press(app.buttons["写真をはる"])
        let shot = app.images.matching(NSPredicate(format: "identifier == 'PXGGridLayout-Info'")).firstMatch
        XCTAssertTrue(shot.waitForExistence(timeout: 20))
        shot.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons["えらびなおす"].waitForExistence(timeout: 20))
        press(app.buttons["page-save"])
        XCTAssertTrue(app.images["写真"].waitForExistence(timeout: 8) || app.otherElements["写真"].exists)
        press(app.buttons["open-settings"])
        press(app.buttons["データを書き出す"], app)
        let save = app.buttons.matching(NSPredicate(format: "label IN {'保存', 'Save', '移動', 'Move'}")).firstMatch
        press(save)
        let replace = app.buttons.matching(NSPredicate(format: "label IN {'置き換え', '置き換える', 'Replace'}")).firstMatch
        if replace.waitForExistence(timeout: 3) { replace.tap() }
        XCTAssertTrue(app.alerts["書き出しました。"].waitForExistence(timeout: 10))
        app.alerts.buttons.firstMatch.tap()
        press(app.buttons["データを読みこむ"], app)
        let file = app.cells.matching(NSPredicate(format: "label CONTAINS 'ferrebiyori'")).firstMatch
        press(file)
        XCTAssertTrue(app.alerts["読みこみました。"].waitForExistence(timeout: 10))
    }

    /// 広告：登録のあとに許可をたずね、ことわってもテスト広告が出て、タブの上におさまる。
    func testHammock() {
        let app = XCUIApplication()
        app.launch()
        if app.buttons["welcome-add"].waitForExistence(timeout: 5) {
            press(app.buttons["welcome-add"])
            press(app.textFields["ferret-name"])
            app.textFields["ferret-name"].typeText("Anzu")
            press(app.buttons["ferret-save"])
        }
        let no = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.buttons.element(boundBy: 0)
        if no.waitForExistence(timeout: 25) { no.tap() }
        XCTAssertTrue(app.webViews.firstMatch.waitForExistence(timeout: 40))
        sleep(2)
        XCTAssertLessThanOrEqual(app.webViews.firstMatch.frame.maxY, app.tabBars.firstMatch.frame.minY + 1)
        for tab in ["日記", "からだ", "お世話", "ホーム"] { app.tabBars.buttons[tab].tap(); sleep(1) }
        press(app.buttons["write-today"])
    }

    /// いま見ている子を消す。
    private func remove(_ app: XCUIApplication, all: Bool) {
        repeat {
            press(app.buttons["open-settings"])
            let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'セーブル'"))
            press(row.element(boundBy: row.count > 1 ? 1 : 0))
            press(app.buttons["この子の記録をすべて消す"], app)
            press(app.buttons["すべて消す"].firstMatch)
            // 消すと設定はひとりでに閉じる。閉じる途中のボタンを押さないように待つ。
            XCTAssertTrue(app.buttons["settings-close"].waitForNonExistence(timeout: 10))
            XCTAssertEqual(app.state, .runningForeground)
        } while all && app.buttons["open-settings"].waitForExistence(timeout: 3)
    }

    private func press(_ e: XCUIElement, _ scroll: XCUIApplication? = nil) {
        XCTAssertTrue(e.waitForExistence(timeout: 8), "\(e)")
        for _ in 0..<4 where scroll != nil && !e.isHittable { scroll!.swipeUp(velocity: .slow) }
        e.tap()
    }
}
