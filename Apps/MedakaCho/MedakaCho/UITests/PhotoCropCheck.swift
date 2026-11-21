import XCTest

/// 記録に付ける写真を、切りぬいてから のせられること。
final class PhotoCropCheck: XCTestCase {
    func testCropBeforeAttach() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-quiet"]
        app.launch()

        if app.buttons["容器を登録する"].waitForExistence(timeout: 3) {
            app.buttons["容器を登録する"].tap()
            let name = app.textFields["vessel-name"]
            name.tap()
            name.typeText("Bowl")
            app.navigationBars.buttons["保存"].tap()
        }
        XCTAssertTrue(app.staticTexts["Bowl"].waitForExistence(timeout: 5))
        app.staticTexts["Bowl"].tap()
        XCTAssertTrue(app.buttons["quick-memo"].waitForExistence(timeout: 5))
        app.buttons["quick-memo"].tap()

        let pick = app.descendants(matching: .any)["pick-photo"].firstMatch
        for _ in 0..<4 where !pick.isHittable { app.swipeUp() }
        XCTAssertTrue(pick.waitForExistence(timeout: 5))
        snap(app, "medaka-sheet")
        pick.tap()
        Thread.sleep(forTimeInterval: 3)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.43)).tap()

        let done = app.buttons["crop-done"]
        XCTAssertTrue(done.waitForExistence(timeout: 10))
        app.buttons["正方形"].tap()
        app.pinch(withScale: 2, velocity: 1)
        snap(app, "medaka-cropper")
        done.tap()
        XCTAssertTrue(app.descendants(matching: .any)["log-photo"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(done.exists)

        // 切りぬき直し
        let again = app.descendants(matching: .any)["recrop-photo"].firstMatch
        for _ in 0..<4 where !again.isHittable { app.swipeUp() }
        again.tap()
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        done.tap()
        XCTAssertFalse(done.waitForExistence(timeout: 2))
        snap(app, "medaka-after")
    }

    private func snap(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
