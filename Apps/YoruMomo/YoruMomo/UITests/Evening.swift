import XCTest

/// 登録（体重つき）→ 夜ごはん → 体重・室温 → 夜のようす → ふれあい → 各タブ。
/// 審査に添える画面収録でも流す（scheme YoruMomoWalk）。
final class EveningTour: XCTestCase {
    func testOneNight() throws {
        let app = XCUIApplication()
        app.launch()
        pause(2)

        app.buttons["welcome-add"].tap()
        let name = app.textFields["glider-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Sora")
        let grams = app.textFields["glider-grams"]
        grams.tap()
        grams.typeText("118")
        pause(1)
        app.navigationBars.buttons["保存"].tap()

        // 夜ごはん。
        let plate = app.buttons["plate-add"]
        XCTAssertTrue(plate.waitForExistence(timeout: 5))
        pause(1)
        plate.tap()
        pause(1)

        // 体重・室温。
        app.swipeUp()
        let g = app.textFields["grams"]
        XCTAssertTrue(g.waitForExistence(timeout: 5))
        g.tap()
        g.typeText("119")
        let room = app.textFields["room"]
        room.tap()
        room.typeText("25")
        app.buttons["body-save"].tap()
        pause(1)

        // 夜のようす・ふれあい。
        app.swipeUp()
        let voice = app.buttons["voice-chirp"]
        XCTAssertTrue(voice.waitForExistence(timeout: 5))
        voice.tap()
        app.buttons["pace-lively"].tap()
        app.buttons["fur-fine"].tap()
        let cuddle = app.buttons["cuddle"]
        if !cuddle.isHittable { app.swipeUp() }
        cuddle.tap()
        pause(2)

        for tab in ["体重", "ごはん", "ようす", "設定", "こんや"] {
            app.tabBars.buttons[tab].tap()
            pause(2)
        }
    }

    private func pause(_ s: TimeInterval) { Thread.sleep(forTimeInterval: s) }
}
