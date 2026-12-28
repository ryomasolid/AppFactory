import XCTest

/// ゆうべの様子に写真をつける → アルバムに並ぶ → 絵はがきを開く。
final class AlbumFlow: XCTestCase {
    func testPhotoBecomesPostcard() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-noAds"]
        app.launch()
        if app.buttons["start"].waitForExistence(timeout: 4) {
            app.buttons["start"].tap()
            let name = app.textFields["hog-name"]
            XCTAssertTrue(name.waitForExistence(timeout: 5))
            name.tap()
            name.typeText("Kuri")
            app.navigationBars.buttons["保存"].tap()
        }
        app.swipeUp()
        let open = app.buttons["open-night"].exists ? app.buttons["open-night"] : app.buttons["直す"]
        XCTAssertTrue(open.waitForExistence(timeout: 5))
        open.tap()
        app.buttons["night-photo"].tap()
        let first = app.images.matching(identifier: "PXGGridLayout-Info").firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 15))
        // 写真えらびは別プロセスの画面なので、位置で押す。
        sleep(1)
        first.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons["写真を外す"].waitForExistence(timeout: 15))
        app.navigationBars.buttons["保存"].tap()

        let all = app.buttons["open-album"]
        XCTAssertTrue(all.waitForExistence(timeout: 8))
        if !all.isHittable { app.swipeUp() }
        all.tap()
        XCTAssertTrue(app.navigationBars["Kuriのアルバム"].waitForExistence(timeout: 5))
        // 後ろの「きょう」にも同じ写真があるので、押せるほう（手前のアルバム）をえらぶ。
        sleep(1)
        let tiles = app.buttons.matching(NSPredicate(format: "label CONTAINS 'の写真'")).allElementsBoundByIndex
        try XCTUnwrap(tiles.first { $0.isHittable }).tap()
        XCTAssertTrue(app.buttons["絵はがきを送る"].waitForExistence(timeout: 8))
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.lifetime = .keepAlways
        add(shot)
    }
}
