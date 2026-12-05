import XCTest

/// P1 验收：模拟器上弹键盘 → 敲 nihao → 出候选 → 点选上屏 → 地球仪切走。
/// 前置：键盘须先在设置里启用（本测试自己去设置里开）。
final class QingjianUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    /// 只验容器 App 进程内的 FFI：字体自检 + nihao 候选/上屏（不依赖系统键盘）。
    func testSelfTestInApp() throws {
        let app = XCUIApplication()
        app.launch()
        app.buttons["selfTestButton"].tap()
        let fonts = app.staticTexts["selfTestResult"]
        XCTAssertTrue(fonts.waitForExistence(timeout: 10), "selfTestResult 没出现")
        let fontPred = NSPredicate(format: "label CONTAINS %@", "pingfang=1")
        expectation(for: fontPred, evaluatedWith: fonts, handler: nil)
        waitForExpectations(timeout: 10)
        let engine = app.staticTexts["engineResult"]
        XCTAssertTrue(engine.waitForExistence(timeout: 10), "engineResult 没出现")
        let pred = NSPredicate(format: "label CONTAINS %@", "commit=你好")
        expectation(for: pred, evaluatedWith: engine, handler: nil)
        waitForExpectations(timeout: 10)
    }

    func testKeyboardEndToEnd() throws {
        let app = XCUIApplication()
        app.launch()
        // 先确认 App 进程内引擎是好的，再去验真键盘
        app.buttons["selfTestButton"].tap()
        let engine = app.staticTexts["engineResult"]
        XCTAssertTrue(engine.waitForExistence(timeout: 10))
        let pred = NSPredicate(format: "label CONTAINS %@", "commit=你好")
        expectation(for: pred, evaluatedWith: engine, handler: nil)
        waitForExpectations(timeout: 10)

        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)

        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        // 系统键盘出现时有 Keyboard 元素；青简出现时没有（扩展进程的 UI 不挂在它下面）
        let keyboards = app.keyboards
        let kbAppeared = keyboards.element.waitForExistence(timeout: 5)
            || app.buttons["key_n"].waitForExistence(timeout: 5)
        XCTAssertTrue(kbAppeared, "键盘没弹出来")

        // 如果当前不是青简键盘，用地球仪切到它（最多 6 次）。
        // 注意：青简是扩展进程的 UI，app.keyboards 查不到它，键都在 App 级查。
        var progress = ""
        for i in 0..<6 {
            if app.buttons["key_n"].exists { progress += "round\(i):已是青简;"; break }
            progress += "round\(i):未切;"
            if app.buttons["key_globe"].exists {
                app.buttons["key_globe"].tap()
            } else if app.buttons["Next keyboard"].exists {
                // iOS 27 里地球仪键不在 Keyboard 元素内，是同级的 Other 下的 Button；
                // 单点切不过去时改长按出列表直接选
                app.buttons["Next keyboard"].press(forDuration: 1.2)
                sleep(1)
                let pick = app.cells.containing(.staticText, identifier: "青简").firstMatch
                if pick.waitForExistence(timeout: 3) {
                    pick.tap()
                    progress += "picked-青简;"
                } else if app.staticTexts["青简"].firstMatch.waitForExistence(timeout: 2) {
                    app.staticTexts["青简"].firstMatch.tap()
                    progress += "picked-青简;"
                } else if app.buttons["青简"].firstMatch.waitForExistence(timeout: 2) {
                    app.buttons["青简"].firstMatch.tap()
                    progress += "picked-青简;"
                } else {
                    app.buttons["Next keyboard"].tap()
                    progress += "longpress-no-list;"
                }
            } else if keyboards.keys["下一个键盘"].exists {
                keyboards.keys["下一个键盘"].tap()
            } else if keyboards.keys["Next keyboard"].exists {
                keyboards.keys["Next keyboard"].tap()
            } else if keyboards.buttons["Next keyboard"].exists {
                keyboards.buttons["Next keyboard"].tap()
            } else if keyboards.buttons["下一个键盘"].exists {
                keyboards.buttons["下一个键盘"].tap()
            } else {
                // iOS 27 系统键盘的地球仪键没有可用标识，按左下角坐标点
                keyboards.element.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.9)).tap()
                progress += "coord-globe;"
            }
            sleep(1)
        }
        XCTAssertTrue(app.buttons["key_n"].exists, "切了 6 次还没到青简键盘 progress=" + progress)

        for ch in ["n", "i", "h", "a", "o"] {
            app.buttons["key_\(ch)"].tap()
        }
        let cand0 = app.buttons["candidate_0"]
        XCTAssertTrue(cand0.waitForExistence(timeout: 5), "敲 nihao 后没出候选")
        XCTAssertEqual(cand0.label, "你好", "首选应为 你好")
        cand0.tap()
        XCTAssertEqual(field.value as? String, "你好", "点选候选后应上屏 你好")

        // 地球仪切走：青简的键消失
        app.buttons["key_globe"].tap()
        sleep(1)
        XCTAssertFalse(app.buttons["key_n"].exists, "切走后青简的键应消失")
    }








    /// 设置 → 通用 → 键盘 → 键盘 → 添加新键盘 → 青简。返回走到了哪一步。
    private func enableKeyboardInSettings() -> String {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.launch()
        var progress = ""
        for names in [["通用"], ["键盘"], ["键盘"], ["添加新键盘", "添加新键盘…"], ["青简"]] {
            var done = false
            for name in names {
                if tapCell(settings, name) {
                    progress += name + " OK;"
                    done = true
                    break
                }
            }
            if done {
                sleep(1)
            } else {
                progress += names[0] + " FAIL;"
                settings.terminate()
                return progress
            }
        }
        settings.terminate()
        return progress
    }

    @discardableResult
    private func tapCell(_ app: XCUIApplication, _ name: String) -> Bool {
        // iOS 27 的设置用 collection view；行本身的标识匹配不上时直接点行内文字；
        // 目标不在屏内时往上滑再找
        for _ in 0..<6 {
            let cell = app.cells.containing(.staticText, identifier: name).firstMatch
            if cell.waitForExistence(timeout: 3) {
                cell.tap()
                return true
            }
            let text = app.staticTexts[name].firstMatch
            if text.waitForExistence(timeout: 2) {
                text.tap()
                return true
            }
            let button = app.buttons[name].firstMatch
            if button.waitForExistence(timeout: 2) {
                button.tap()
                return true
            }
            if app.collectionViews.firstMatch.exists {
                app.collectionViews.firstMatch.swipeUp()
            } else {
                app.swipeUp()
            }
        }
        return false
    }
}
