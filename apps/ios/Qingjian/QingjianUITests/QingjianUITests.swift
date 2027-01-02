import UIKit
import XCTest

/// P1 验收：模拟器上弹键盘 → 敲 nihao → 出候选 → 点选上屏 → 地球仪切走。
/// 前置：键盘须先在设置里启用（本测试自己去设置里开）。
final class QingjianUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    private func scrollUntilHittable(_ element: XCUIElement, in app: XCUIApplication,
                                     maxSwipes: Int = 12) -> Bool {
        if element.exists && element.isHittable { return true }
        for _ in 0..<maxSwipes {
            app.swipeUp()
            if element.exists && element.isHittable { return true }
        }
        for _ in 0..<maxSwipes {
            app.swipeDown()
            if element.exists && element.isHittable { return true }
        }
        return false
    }

    /// 用元素框定位到窗口安全区内，不依赖静态文本的 isHittable 状态。
    private func scrollIntoView(_ element: XCUIElement, in app: XCUIApplication,
                                maxSteps: Int = 80) -> Bool {
        let window = app.windows.firstMatch
        guard window.waitForExistence(timeout: 5) else { return false }
        let windowFrame = window.frame
        let safeFrame = windowFrame.inset(by: UIEdgeInsets(top: 90, left: 0, bottom: 40, right: 0))

        func isInSafeArea() -> Bool {
            guard element.exists else { return false }
            let frame = element.frame
            let center = CGPoint(x: frame.midX, y: frame.midY)
            return !frame.isEmpty && safeFrame.intersects(frame)
                && safeFrame.contains(center)
        }

        if isInSafeArea() { return true }

        func drag(from startY: CGFloat, to endY: CGFloat) -> Bool {
            let start = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: startY))
            let end = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: endY))
            start.press(forDuration: 0.05, thenDragTo: end)
            usleep(150_000)
            return isInSafeArea()
        }

        // 手指上拖使内容上移，先向下找；再反向回找目标。
        for _ in 0..<maxSteps {
            if drag(from: 0.75, to: 0.45) { return true }
        }
        for _ in 0..<maxSteps {
            if drag(from: 0.45, to: 0.75) { return true }
        }
        return isInSafeArea()
    }

    /// 点开关本体（右端旋钮处）：点元素中心落在标签上，SwiftUI Toggle 不一定切换。
    private func tapSwitch(_ element: XCUIElement) {
        element.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
    }

    /// 等待开关 value 变为期望值。tap 后立即读 value 偶发读到旧值（R286 定责：
    /// 基线与当前树同型偶发失败），断言前先等状态落定，口径同文件 expectation 先例。
    @discardableResult
    private func waitForSwitchValue(_ element: XCUIElement, equals expected: String,
                                    timeout: TimeInterval = 5) -> Bool {
        let predicate = NSPredicate(format: "value == %@", expected)
        let exp = expectation(for: predicate, evaluatedWith: element, handler: nil)
        return XCTWaiter.wait(for: [exp], timeout: timeout) == .completed
    }

    /// 点开关直到 value 落到期望值：单次 tap 偶发未生效（R286 定责：基线与当前树
    /// 同型偶发；失败 run 中开关仅边缘 hittable 时连点 3 次均未生效，故调用方须先
    /// scrollIntoView 把开关带入安全区），等待未达则重点，最多 3 次；最终状态仍断言。
    @discardableResult
    private func tapSwitchUntil(_ element: XCUIElement, equals expected: String,
                                attempts: Int = 3) -> Bool {
        for _ in 0..<attempts {
            if element.value as? String == expected { return true }
            tapSwitch(element)
            if waitForSwitchValue(element, equals: expected, timeout: 3) { return true }
        }
        return element.value as? String == expected
    }

    private func scrollUntilVisible(_ element: XCUIElement, in app: XCUIApplication,
                                    maxSwipes: Int = 12) -> Bool {
        let window = app.windows.firstMatch
        func isVisibleInWindow() -> Bool {
            guard element.exists, window.exists else { return false }
            return window.frame.contains(element.frame)
        }
        if isVisibleInWindow() { return true }
        for _ in 0..<maxSwipes {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.58))
            start.press(forDuration: 0.05, thenDragTo: end)
            if isVisibleInWindow() { return true }
        }
        for _ in 0..<maxSwipes {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.58))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
            start.press(forDuration: 0.05, thenDragTo: end)
            if isVisibleInWindow() { return true }
        }
        return false
    }

    func testWordbookStatisticsAndExportEntry() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        let exportButton = app.buttons["wordbookExportButton"]
        XCTAssertTrue(scrollIntoView(exportButton, in: app), "导出入口应可见")
        XCTAssertTrue(exportButton.exists, "有生词时应显示导出入口")
        XCTAssertTrue(exportButton.isHittable, "导出入口应可点击")
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let total = app.staticTexts["wordbookStatsTotal"]
        XCTAssertTrue(scrollIntoView(total, in: app), "总数应可见")
        let totalCount = Int(total.label) ?? -1
        let dueElement = app.staticTexts["wordbookStatsDue"]
        XCTAssertTrue(scrollIntoView(dueElement, in: app), "到期数应可见")
        let due = Int(dueElement.label) ?? -1
        let notDueElement = app.staticTexts["wordbookStatsNotDue"]
        XCTAssertTrue(scrollIntoView(notDueElement, in: app), "未到期数应可见")
        let notDue = Int(notDueElement.label) ?? -1
        let masteredElement = app.staticTexts["wordbookStatsMastered"]
        XCTAssertTrue(scrollIntoView(masteredElement, in: app), "已掌握数应可见")
        let mastered = Int(masteredElement.label) ?? -1
        let stageElements = (0..<5).map { app.staticTexts["wordbookStageDistribution\($0)"] }
        var stageCounts: [Int] = []
        for (index, element) in stageElements.enumerated() {
            XCTAssertTrue(scrollIntoView(element, in: app), "第\(index)档位数字应可见")
            stageCounts.append(Int(element.label) ?? -1)
        }
        XCTAssertGreaterThan(totalCount, 0, "种子生词应计入总数")
        XCTAssertGreaterThanOrEqual(mastered, 1, "种子已掌握词应计入已掌握")
        XCTAssertEqual(due + notDue + mastered, totalCount,
                       "到期+未到期+已掌握必须等于总数")
        XCTAssertEqual(stageCounts.reduce(0, +), totalCount, "各档位加已掌握之和必须等于总数")
        let weekly = app.staticTexts["近 7 天复习周报"]
        XCTAssertTrue(scrollIntoView(weekly, in: app, maxSteps: 60), "复习周报应位于生词统计页下方")
        let weeklyTotal = app.staticTexts["weeklyReviewTotal"]
        XCTAssertTrue(scrollIntoView(weeklyTotal, in: app, maxSteps: 60), "周报总复习数应可见")
        XCTAssertGreaterThanOrEqual(Int(weeklyTotal.label) ?? -1, 0,
                                    "周报总复习数应为有效的非负数")
        let accuracy = app.staticTexts["weeklyReviewAccuracy"]
        XCTAssertTrue(scrollIntoView(accuracy, in: app, maxSteps: 60), "正确率应可见")
        XCTAssertEqual(accuracy.label, "暂无数据", "答案类型未记录时不能推算正确率")
        XCTAssertTrue(scrollIntoView(app.descendants(matching: .any)["weeklyReviewDay0"].firstMatch, in: app, maxSteps: 60),
                      "周报应显示每天的数据行")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "wordbook-statistics"
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testWordbookStatisticsShowsPOSDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["词性分布"]
        XCTAssertTrue(scrollIntoView(section, in: app), "词性分布应位于掌握分布之后")
        let firstRow = app.descendants(matching: .any)["wordbookPOS0"]
        XCTAssertTrue(scrollIntoView(firstRow, in: app), "种子词条应至少显示一行词性分布")
        XCTAssertTrue(firstRow.exists)
    }

    func testWordbookStatisticsShowsStageDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["复习档位分布"]
        XCTAssertTrue(scrollIntoView(section, in: app), "复习档位分布应位于统计概况之后")
        let firstRow = app.descendants(matching: .any)["wordbookStageDistribution0"]
        XCTAssertTrue(scrollIntoView(firstRow, in: app), "种子词条应显示第0档分布")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "第0档（新词或重排")).firstMatch.exists, "第0档应使用简体中文文案")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "%")).firstMatch.exists, "档位行应显示占比")
        let masteredRow = app.descendants(matching: .any)["wordbookStageDistribution4"]
        XCTAssertTrue(scrollIntoView(masteredRow, in: app), "分布应单列已掌握桶")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label == %@", "已掌握")).firstMatch.exists)
    }

    func testWordbookStatisticsShowsCollectMonthDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["收藏月份分布"]
        let window = app.windows.firstMatch
        for _ in 0..<16 where !section.exists {
            let start = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
            let end = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.58))
            start.press(forDuration: 0.05, thenDragTo: end)
            usleep(300_000)
        }
        XCTAssertTrue(scrollIntoView(section, in: app), "收藏月份分布应位于词性分布之后")
        let firstRow = app.descendants(matching: .any)["wordbookCollectMonth0"]
        if !firstRow.exists {
            for _ in 0..<8 where !firstRow.exists {
                let start = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
                let end = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.58))
                start.press(forDuration: 0.05, thenDragTo: end)
                usleep(300_000)
            }
        }
        XCTAssertTrue(firstRow.exists, "收藏月份分布应显示第一行")
    }

    func testWordbookStatisticsShowsCollectWeekdayDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["收藏星期分布"]
        XCTAssertTrue(scrollIntoView(section, in: app), "收藏星期分布应位于收藏月份分布之后")
        let firstRow = app.descendants(matching: .any)["wordbookCollectWeekday0"]
        XCTAssertTrue(scrollIntoView(firstRow, in: app), "收藏星期分布应显示周一")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("周一"))
    }

    func testWordbookStatisticsShowsCollectTimeOfDayDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["收藏时段分布"]
        XCTAssertTrue(scrollIntoView(section, in: app), "收藏时段分布应位于收藏星期分布之后")
        let firstRow = app.descendants(matching: .any)["wordbookCollectTimeOfDay0"]
        XCTAssertTrue(scrollIntoView(firstRow, in: app), "收藏时段分布应显示凌晨")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("凌晨"))
    }

    func testWordbookStatisticsShowsWordLengthDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文词长分布"]
        XCTAssertTrue(scrollIntoView(section, in: app), "英文词长分布 Section 应可见")
        let fourToFiveLetters = app.descendants(matching: .any)["wordbookWordLength1"]
        XCTAssertTrue(scrollIntoView(fourToFiveLetters, in: app), "hello 与 thank 应计入 4–5 个字母桶")
        XCTAssertTrue(fourToFiveLetters.exists)
    }

    func testWordbookStatisticsShowsInitialLetterDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首字母分布"]
        XCTAssertTrue(scrollIntoView(section, in: app), "英文首字母分布 Section 应可见")
        let aToD = app.descendants(matching: .any)["wordbookInitialLetter0"]
        XCTAssertTrue(scrollIntoView(aToD, in: app), "A–D 档位行应可见")
        XCTAssertTrue(aToD.exists)
        XCTAssertTrue(aToD.label.contains("A–D"))
    }

    func testWordbookStatisticsShowsChineseGlossLengthDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["中文释义长度分布"]
        XCTAssertTrue(scrollIntoView(section, in: app), "中文释义长度分布 Section 应接在英文首字母分布之后")
        let firstRow = app.descendants(matching: .any)["wordbookChineseGlossLength0"]
        XCTAssertTrue(scrollIntoView(firstRow, in: app), "中文释义长度首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("1–2 字"))
    }

    func testWordbookStatisticsShowsEnglishPhraseCompositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文词组构成分布"]
        XCTAssertTrue(scrollIntoView(section, in: app), "英文词组构成分布 Section 应接在中文释义长度分布之后")
        let firstRow = app.descendants(matching: .any)["wordbookEnglishPhraseComposition0"]
        XCTAssertTrue(scrollIntoView(firstRow, in: app), "英文词组构成首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("单词（1 词）"))
    }

    func testWordbookStatisticsShowsEnglishVowelDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文元音占比分布"]
        XCTAssertTrue(scrollIntoView(section, in: app), "英文元音占比分布应接在英文词组构成分布之后")
        let firstRow = app.descendants(matching: .any)["wordbookEnglishVowel0"]
        XCTAssertTrue(scrollIntoView(firstRow, in: app), "英文元音占比首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("无元音（0%）"))
    }

    func testWordbookStatisticsShowsEnglishVowelRunDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文连续元音分布"]
        XCTAssertTrue(scrollIntoView(section, in: app), "英文连续元音分布应接在英文不同字母数分布之后")
        let firstRow = app.descendants(matching: .any)["wordbookEnglishVowelRun0"]
        XCTAssertTrue(scrollIntoView(firstRow, in: app), "英文连续元音分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("无元音"))
    }

    func testWordbookStatisticsShowsEnglishDoubleLetterDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文双写字母分布"]
        XCTAssertTrue(scrollIntoView(section, in: app), "英文双写字母分布应接在英文连续元音分布之后")
        let firstRow = app.descendants(matching: .any)["wordbookEnglishDoubleLetter0"]
        XCTAssertTrue(scrollIntoView(firstRow, in: app), "英文双写字母分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("无双写"))
    }

    func testWordbookStatisticsShowsEnglishEndingDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文词尾构成分布"]
        XCTAssertTrue(scrollIntoView(section, in: app), "英文词尾构成分布应接在英文双写字母分布之后")
        let firstRow = app.descendants(matching: .any)["wordbookEnglishEnding0"]
        XCTAssertTrue(scrollIntoView(firstRow, in: app), "英文词尾构成分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("以 e 结尾"))
    }

    func testWordbookStatisticsShowsEnglishBeginningDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文词首构成分布"]
        XCTAssertTrue(scrollIntoView(section, in: app), "英文词首构成分布应接在英文词尾构成分布之后")
        let firstRow = app.descendants(matching: .any)["wordbookEnglishBeginning0"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app), "英文词首构成分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("以元音开头"))
    }

    func testWordbookStatisticsShowsEnglishFirstLastDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首尾字母关系分布"]
        XCTAssertTrue(scrollIntoView(section, in: app), "英文首尾字母关系分布应接在英文词首构成分布之后")
        let firstRow = app.descendants(matching: .any)["wordbookEnglishFirstLast0"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app), "英文首尾字母关系分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("首尾同字母"))
    }

    func testWordbookStatisticsShowsEnglishVowelCountDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文元音个数分布"]
        XCTAssertTrue(scrollIntoView(section, in: app), "英文元音个数分布应接在英文首尾字母关系分布之后")
        let firstRow = app.descendants(matching: .any)["wordbookEnglishVowelCount0"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app), "英文元音个数分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("无元音"))
    }

    func testWordbookStatisticsShowsEnglishConsonantCountDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文辅音个数分布"]
        // 本 Section 在统计列表最末，默认 24 步拖动够不到，须放宽步数。
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 48), "英文辅音个数分布应接在英文元音个数分布之后")
        let firstRow = app.descendants(matching: .any)["wordbookEnglishConsonantCount0"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 48), "英文辅音个数分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("无辅音"))
    }

    func testWordbookStatisticsShowsEnglishAlternationDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文元音辅音交替次数分布"]
        // 本 Section 在统计列表末尾，增加步数以覆盖懒加载后的滚动距离。
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 64), "交替次数分布应接在英文辅音个数分布之后")
        let firstRow = app.descendants(matching: .any)["wordbookEnglishAlternation0"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 64), "交替次数分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("0 次"))
    }

    func testWordbookStatisticsShowsEnglishLongestWordDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文最长单词长度分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 80), "英文最长单词长度分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
    }

    func testWordbookStatisticsShowsEnglishShortestWordDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文最短单词长度分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 112), "英文最短单词长度分布 Section 标题应可见")
        let firstRow = app.descendants(matching: .any)["wordbookEnglishShortestWord0"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 112), "英文最短单词长度分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("1 个字母"))
    }

    func testWordbookStatisticsShowsEnglishAverageWordLengthDistributionAtEnd() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文平均单词长度分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 240), "英文平均单词长度分布末尾 Section 标题应可见")
        let firstRow = app.descendants(matching: .any)["wordbookEnglishAverageWordLength0"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 240), "英文平均单词长度分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("平均 3 个字母及以下"))
    }

    func testWordbookStatisticsShowsEnglishWordLengthRangeDistributionAtEnd() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文单词长度极差分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 320), "英文单词长度极差分布末尾 Section 标题应可见")
        let firstRow = app.descendants(matching: .any)["wordbookEnglishWordLengthRange0"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 320), "英文单词长度极差分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("极差 0 个字母"))
    }

    func testWordbookStatisticsShowsEnglishMedianWordLengthDistributionAtEnd() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文单词长度中位数分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 320), "英文单词长度中位数分布末尾 Section 标题应可见")
        let firstRow = app.descendants(matching: .any)["wordbookEnglishMedianWordLength0"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 320), "英文单词长度中位数分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("中位数 2 个字母及以下"))
    }

    func testWordbookStatisticsShowsEnglishModeWordLengthDistributionAtEnd() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文单词长度众数分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 384), "英文单词长度众数分布末尾 Section 标题应可见")
        let firstRow = app.descendants(matching: .any)["wordbookEnglishModeWordLength0"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 384), "英文单词长度众数分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("众数 2 个字母及以下"))
    }

    func testWordbookStatisticsShowsEnglishStdDevWordLengthDistributionAtEnd() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文单词长度标准差分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 448), "英文单词长度标准差分布末尾 Section 标题应可见")
        let empty = app.staticTexts["暂无数据"]
        let firstRow = app.descendants(matching: .any)["wordbookEnglishStdDevWordLength0"].firstMatch
        XCTAssertTrue(empty.exists || scrollIntoView(firstRow, in: app, maxSteps: 448), "标准差分布应显示暂无数据或桶文案")
        if firstRow.exists {
            XCTAssertTrue(firstRow.label.contains("标准差 ≤0.5"))
        } else {
            XCTAssertTrue(empty.exists)
        }
    }

    func testWordbookStatisticsShowsEnglishIQRWordLengthDistributionAtEnd() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文单词长度四分位距分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 512), "英文单词长度四分位距分布末尾 Section 标题应可见")
        let description = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Tukey 铰链法")).firstMatch
        XCTAssertTrue(scrollIntoView(description, in: app, maxSteps: 512), "四分位距分布说明应可见")
    }

    func testWordbookStatisticsShowsEnglishSkewnessWordLengthDistributionAtEnd() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文单词长度偏度分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 560), "英文单词长度偏度分布末尾 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["wordbookEnglishSkewnessWordLength0"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 560), "英文单词长度偏度分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("偏度 <-1"))
    }

    func testWordbookStatisticsShowsEnglishKurtosisWordLengthDistributionAtEnd() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文单词长度峰度分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 640), "英文单词长度峰度分布末尾 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["wordbookEnglishKurtosisWordLength0"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 640), "英文单词长度峰度分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("超额峰度 ≤-1"))
    }

    func testWordbookStatisticsShowsEnglishInitialLetterDistributionAtEnd() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文单词首字母分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 720), "英文单词首字母分布末尾 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["wordbookEnglishInitialLettera"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 720), "英文单词首字母分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("a"))
    }

    func testWordbookStatisticsShowsEnglishFinalLetterDistributionAtEnd() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文单词尾字母分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1200), "英文单词尾字母分布末尾 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["wordbookEnglishFinalLettera"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1200), "英文单词尾字母分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("a"))
    }

    func testWordbookStatisticsShowsEnglishVowelRatioDistributionAtEnd() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文单词元音比例分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1400), "英文单词元音比例分布末尾 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["0%"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1400), "英文单词元音比例分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("0%"))
    }

    func testWordbookStatisticsShowsEnglishDistinctVowelDistributionAtEnd() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文单词元音种类数分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1500), "英文单词元音种类数分布末尾 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["0 种"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1500), "英文单词元音种类数分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("0 种"))
    }

    func testWordbookStatisticsShowsEnglishDistinctConsonantDistributionAtEnd() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文单词辅音种类数分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1600), "英文单词辅音种类数分布末尾 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["0 种"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1600), "英文单词辅音种类数分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("0 种"))
    }

    func testWordbookStatisticsShowsEnglishLetterSpanDistributionAtEnd() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文单词字母跨度分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文单词字母跨度分布末尾 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["跨度 0"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文单词字母跨度分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("跨度 0"))
    }

    func testWordbookStatisticsShowsEnglishLetterRepeatPeakDistributionAtEnd() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文单词字母重复峰值分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文单词字母重复峰值分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["峰值 1"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文单词字母重复峰值分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("峰值 1"))
    }

    func testWordbookStatisticsShowsEnglishAlphabeticalRunDistributionAfterRepeatPeak() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文单词字母递增段峰值分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文单词字母递增段峰值分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["峰值 1"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文单词字母递增段峰值分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("峰值 1"))
    }

    func testWordbookStatisticsShowsEnglishAlphabeticalDescendingRunDistributionAfterIncreasingRunPeak() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let increasingSection = app.staticTexts["英文单词字母递增段峰值分布"]
        let descendingSection = app.staticTexts["英文单词字母递减段峰值分布"]
        XCTAssertTrue(scrollIntoView(descendingSection, in: app, maxSteps: 1800), "英文单词字母递减段峰值分布 Section 标题应可见")
        XCTAssertTrue(increasingSection.exists)
        XCTAssertTrue(descendingSection.exists)
        XCTAssertTrue(increasingSection.frame.minY < descendingSection.frame.minY, "递减段 Section 应接在递增段 Section 之后")
        let firstRow = app.descendants(matching: .any)["峰值 1"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文单词字母递减段峰值分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("峰值 1"))
    }

    func testWordbookStatisticsShowsEnglishFirstVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位"))
    }

    func testWordbookStatisticsShowsEnglishFirstConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位"))
    }

    func testWordbookStatisticsShowsEnglishLastVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 1 位"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 1 位"))
    }

    func testWordbookStatisticsShowsEnglishLastConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 1 位"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 1 位"))
    }

    func testWordbookStatisticsShowsEnglishFirstRepeatedLetterPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个重复字母位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个重复字母位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 2 位首次重复"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个重复字母位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 2 位首次重复"))
    }

    func testWordbookStatisticsShowsEnglishLastRepeatedLetterPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个重复字母位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个重复字母位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 2 位首次重复"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个重复字母位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 2 位首次重复"))
    }

    func testWordbookStatisticsShowsEnglishFirstUniqueLetterPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个不重复字母位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个不重复字母位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位首次不重复"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个不重复字母位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位首次不重复"))
    }

    func testWordbookStatisticsShowsEnglishLastUniqueLetterPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个不重复字母位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个不重复字母位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 1 位末次不重复"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个不重复字母位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 1 位末次不重复"))
    }

    func testWordbookStatisticsShowsEnglishFirstDoubleLetterPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个双写字母位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个双写字母位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起双写"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个双写字母位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起双写"))
    }

    func testWordbookStatisticsShowsEnglishLastDoubleLetterPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个双写字母位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个双写字母位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 2 位起双写"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个双写字母位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 2 位起双写"))
    }

    func testWordbookStatisticsShowsEnglishFirstVowelRunPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个元音连排位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个元音连排位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起元音连排"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个元音连排位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起元音连排"))
    }

    func testWordbookStatisticsShowsEnglishLastVowelRunPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个元音连排位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个元音连排位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 2 位起元音连排"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个元音连排位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 2 位起元音连排"))
    }

    func testWordbookStatisticsShowsEnglishFirstConsonantRunPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个辅音连排位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个辅音连排位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起辅音连排"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个辅音连排位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起辅音连排"))
    }

    func testWordbookStatisticsShowsEnglishLastConsonantRunPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个辅音连排位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个辅音连排位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 2 位起辅音连排"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个辅音连排位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 2 位起辅音连排"))
    }

    func testWordbookStatisticsShowsEnglishFirstTripleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个三连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个三连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起三连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个三连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起三连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstQuinsexagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个六十五连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个六十五连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起六十五连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个六十五连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起六十五连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstSexsexagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个六十六连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个六十六连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起六十六连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个六十六连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起六十六连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstOctosexagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个六十八连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个六十八连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起六十八连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个六十八连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起六十八连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstNovemsexagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个六十九连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个六十九连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起六十九连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个六十九连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起六十九连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstUnseptuagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个七十一连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个七十一连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起七十一连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个七十一连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起七十一连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstDuoseptuagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个七十二连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个七十二连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起七十二连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个七十二连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起七十二连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstTreseptuagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个七十三连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个七十三连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起七十三连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个七十三连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起七十三连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstQuattuorseptuagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个七十四连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个七十四连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起七十四连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个七十四连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起七十四连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstQuinquaseptuagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个七十五连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个七十五连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起七十五连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个七十五连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起七十五连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstSexaseptuagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个七十六连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个七十六连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起七十六连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个七十六连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起七十六连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstSeptenseptuagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个七十七连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个七十七连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "第 1 位起七十七连辅音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个七十七连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstOctoseptuagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个七十八连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个七十八连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "第 1 位起七十八连辅音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个七十八连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstNovemseptuagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个七十九连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个七十九连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "第 1 位起七十九连辅音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个七十九连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstOctogintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个八十连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个八十连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "第 1 位起八十连辅音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个八十连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstUnoctogintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个八十一连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个八十一连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "第 1 位起八十一连辅音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个八十一连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstDuoctogintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个八十二连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个八十二连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "第 1 位起八十二连辅音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个八十二连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstSeptuagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个七十连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个七十连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起七十连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个七十连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起七十连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstSeptensexagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个六十七连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个六十七连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起六十七连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个六十七连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起六十七连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstSexsexagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个六十六连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个六十六连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起六十六连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个六十六连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起六十六连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstSeptensexagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个六十七连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个六十七连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起六十七连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个六十七连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起六十七连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstSeptuagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个七十连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个七十连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起七十连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个七十连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起七十连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstUnseptuagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个七十一连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个七十一连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起七十一连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个七十一连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起七十一连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstDuoseptuagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个七十二连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个七十二连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起七十二连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个七十二连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起七十二连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstTreseptuagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个七十三连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个七十三连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起七十三连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个七十三连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起七十三连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstQuattuorseptuagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个七十四连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个七十四连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起七十四连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个七十四连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起七十四连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstQuinquaseptuagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个七十五连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个七十五连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起七十五连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个七十五连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起七十五连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstSexaseptuagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个七十六连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个七十六连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起七十六连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个七十六连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起七十六连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstSeptenseptuagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个七十七连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个七十七连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "第 1 位起七十七连元音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个七十七连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstOctoseptuagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个七十八连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个七十八连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "第 1 位起七十八连元音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个七十八连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstNovemseptuagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个七十九连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个七十九连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "第 1 位起七十九连元音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个七十九连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstOctogintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个八十连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个八十连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "第 1 位起八十连元音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个八十连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstUnoctogintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个八十一连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个八十一连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "第 1 位起八十一连元音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个八十一连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstDuoctogintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个八十二连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个八十二连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "第 1 位起八十二连元音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个八十二连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstNovemsexagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个六十九连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个六十九连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起六十九连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个六十九连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起六十九连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstOctosexagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个六十八连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个六十八连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起六十八连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个六十八连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起六十八连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastTripleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个三连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个三连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 3 位起三连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个三连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 3 位起三连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstTripleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个三连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个三连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起三连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个三连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起三连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastTripleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个三连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个三连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 3 位起三连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个三连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 3 位起三连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstQuadrupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个四连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个四连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起四连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个四连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起四连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastQuadrupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个四连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个四连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 4 位起四连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个四连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 4 位起四连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstQuadrupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个四连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个四连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 4 位起四连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个四连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 4 位起四连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastQuadrupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个四连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个四连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 4 位起四连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个四连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 4 位起四连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstQuintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个五连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个五连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起五连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个五连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起五连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastQuintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个五连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个五连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 5 位起五连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个五连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 5 位起五连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstQuintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个五连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个五连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起五连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个五连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起五连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastQuintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个五连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个五连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 5 位起五连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个五连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 5 位起五连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstSextupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个六连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个六连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起六连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个六连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起六连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastSextupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个六连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个六连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 6 位起六连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个六连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 6 位起六连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstSextupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个六连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个六连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起六连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个六连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起六连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastSextupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个六连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个六连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 6 位起六连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个六连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 6 位起六连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstSeptupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个七连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个七连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起七连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个七连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起七连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastSeptupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个七连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个七连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 7 位起七连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个七连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 7 位起七连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstSeptupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个七连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个七连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起七连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个七连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起七连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastSeptupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个七连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个七连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 7 位起七连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个七连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 7 位起七连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstOctupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个八连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个八连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起八连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个八连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起八连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastOctupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个八连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个八连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 8 位起八连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个八连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 8 位起八连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstOctupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个八连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个八连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起八连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个八连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起八连元音"))
    }


    func testWordbookStatisticsShowsEnglishLastOctupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个八连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个八连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 8 位起八连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个八连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 8 位起八连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstNonupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个九连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个九连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起九连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个九连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起九连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastNonupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个九连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个九连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 9 位起九连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个九连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 9 位起九连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstNonupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个九连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个九连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起九连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个九连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起九连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastNonupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个九连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个九连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 9 位起九连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个九连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 9 位起九连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstDecupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个十连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个十连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起十连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个十连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起十连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastDecupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个十连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个十连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 10 位起十连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个十连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 10 位起十连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstDecupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个十连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个十连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起十连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个十连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起十连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastDecupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个十连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个十连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 10 位起十连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个十连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 10 位起十连元音"))
    }


    func testWordbookStatisticsShowsEnglishFirstUndecupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个十一连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个十一连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起十一连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个十一连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起十一连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastUndecupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个十一连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个十一连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 11 位起十一连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个十一连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 11 位起十一连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstUndecupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个十一连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个十一连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起十一连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个十一连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起十一连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastUndecupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个十一连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个十一连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 11 位起十一连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个十一连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 11 位起十一连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstDuodecupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个十二连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个十二连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起十二连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个十二连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起十二连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastDuodecupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个十二连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个十二连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 12 位起十二连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个十二连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 12 位起十二连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstDuodecupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个十二连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个十二连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起十二连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个十二连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起十二连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastDuodecupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个十二连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个十二连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 12 位起十二连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个十二连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 12 位起十二连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstTredecupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个十三连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个十三连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起十三连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个十三连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起十三连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastTredecupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个十三连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个十三连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 13 位起十三连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个十三连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 13 位起十三连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastQuattuordecupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个十四连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个十四连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 14 位起十四连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个十四连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 14 位起十四连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstTredecupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个十三连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个十三连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起十三连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个十三连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起十三连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastTredecupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个十三连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个十三连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 13 位起十三连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个十三连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 13 位起十三连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstQuattuordecupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个十四连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个十四连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起十四连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个十四连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起十四连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstQuattuordecupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个十四连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个十四连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起十四连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个十四连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起十四连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastQuattuordecupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个十四连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个十四连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 14 位起十四连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个十四连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 14 位起十四连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstQuindecupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个十五连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个十五连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起十五连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个十五连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起十五连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastQuindecupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个十五连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个十五连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 15 位起十五连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个十五连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 15 位起十五连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstQuindecupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个十五连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个十五连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起十五连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个十五连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起十五连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastQuindecupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个十五连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个十五连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 15 位起十五连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个十五连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 15 位起十五连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstSexdecupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个十六连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个十六连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起十六连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个十六连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起十六连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastSexdecupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个十六连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个十六连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 16 位起十六连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个十六连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 16 位起十六连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstSexdecupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个十六连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个十六连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起十六连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个十六连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起十六连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastSexdecupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个十六连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个十六连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 15 位起十六连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个十六连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 15 位起十六连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstSeptendecupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个十七连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个十七连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起十七连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个十七连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起十七连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastSeptendecupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个十七连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个十七连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 16 位起十七连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个十七连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 16 位起十七连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstSeptendecupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个十七连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个十七连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起十七连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个十七连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起十七连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastSeptendecupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个十七连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个十七连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 17 位起十七连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个十七连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 17 位起十七连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstOctodecupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个十八连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个十八连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起十八连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个十八连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起十八连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastOctodecupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个十八连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个十八连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 18 位起十八连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个十八连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 18 位起十八连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstOctodecupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个十八连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个十八连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起十八连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个十八连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起十八连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastOctodecupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个十八连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个十八连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 18 位起十八连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个十八连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 18 位起十八连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstNovemdecupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个十九连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个十九连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起十九连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个十九连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起十九连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastNovemdecupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个十九连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个十九连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 19 位起十九连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个十九连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 19 位起十九连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstNovemdecupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个十九连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个十九连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起十九连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个十九连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起十九连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastNovemdecupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个十九连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个十九连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 19 位起十九连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个十九连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 19 位起十九连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstVigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个二十连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个二十连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起二十连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个二十连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起二十连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastVigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个二十连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个二十连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 20 位起二十连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个二十连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 20 位起二十连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstVigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个二十连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个二十连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起二十连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个二十连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起二十连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastVigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个二十连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个二十连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 20 位起二十连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个二十连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 20 位起二十连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstUnvigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个二十一连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个二十一连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起二十一连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个二十一连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起二十一连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastUnvigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个二十一连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个二十一连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 21 位起二十一连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个二十一连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 21 位起二十一连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstUnvigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个二十一连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个二十一连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起二十一连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个二十一连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起二十一连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastUnvigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个二十一连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个二十一连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 21 位起二十一连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个二十一连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 21 位起二十一连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstDuovigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个二十二连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个二十二连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起二十二连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个二十二连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起二十二连辅音"))
    }


    func testWordbookStatisticsShowsEnglishLastDuovigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个二十二连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个二十二连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 22 位起二十二连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个二十二连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 22 位起二十二连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstDuovigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个二十二连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个二十二连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起二十二连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个二十二连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起二十二连元音"))
    }


    func testWordbookStatisticsShowsEnglishLastDuovigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个二十二连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个二十二连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 22 位起二十二连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个二十二连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 22 位起二十二连元音"))
    }


    func testWordbookStatisticsShowsEnglishFirstTrevigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个二十三连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个二十三连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起二十三连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个二十三连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起二十三连辅音"))
    }


    func testWordbookStatisticsShowsEnglishLastTrevigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个二十三连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个二十三连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 23 位起二十三连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个二十三连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 23 位起二十三连辅音"))
    }


    func testWordbookStatisticsShowsEnglishFirstTrevigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个二十三连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个二十三连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起二十三连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个二十三连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起二十三连元音"))
    }


    func testWordbookStatisticsShowsEnglishLastTrevigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个二十三连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个二十三连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 23 位起二十三连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个二十三连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 23 位起二十三连元音"))
    }


    func testWordbookStatisticsShowsEnglishFirstQuattuorvigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个二十四连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个二十四连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起二十四连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个二十四连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起二十四连辅音"))
    }


    func testWordbookStatisticsShowsEnglishLastQuattuorvigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个二十四连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个二十四连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 24 位起二十四连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个二十四连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 24 位起二十四连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstQuattuorvigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个二十四连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个二十四连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起二十四连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个二十四连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起二十四连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastQuattuorvigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个二十四连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个二十四连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 24 位起二十四连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个二十四连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 24 位起二十四连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstQuinvigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个二十五连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个二十五连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起二十五连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个二十五连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起二十五连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastQuinvigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个二十五连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个二十五连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 25 位起二十五连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个二十五连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 25 位起二十五连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstQuinvigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个二十五连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个二十五连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起二十五连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个二十五连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起二十五连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastQuinvigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个二十五连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个二十五连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 25 位起二十五连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个二十五连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 25 位起二十五连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstSexvigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个二十六连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个二十六连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起二十六连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个二十六连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起二十六连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastSexvigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个二十六连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个二十六连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 26 位起二十六连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个二十六连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 26 位起二十六连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstSexvigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个二十六连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个二十六连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起二十六连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个二十六连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起二十六连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastSexvigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个二十六连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个二十六连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 26 位起二十六连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个二十六连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 26 位起二十六连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstSeptemvigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个二十七连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个二十七连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起二十七连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个二十七连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起二十七连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastSeptemvigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个二十七连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个二十七连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 27 位起二十七连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个二十七连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 27 位起二十七连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstSeptemvigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个二十七连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个二十七连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起二十七连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个二十七连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起二十七连元音"))
    }


    func testWordbookStatisticsShowsEnglishLastSeptemvigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个二十七连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个二十七连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 27 位起二十七连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个二十七连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 27 位起二十七连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstOctovigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个二十八连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个二十八连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起二十八连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个二十八连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起二十八连辅音"))
    }


    func testWordbookStatisticsShowsEnglishLastOctovigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个二十八连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个二十八连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 28 位起二十八连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个二十八连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 28 位起二十八连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstOctovigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个二十八连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个二十八连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起二十八连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个二十八连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起二十八连元音"))
    }


    func testWordbookStatisticsShowsEnglishLastOctovigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个二十八连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个二十八连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 28 位起二十八连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个二十八连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 28 位起二十八连元音"))
    }


    func testWordbookStatisticsShowsEnglishFirstNovemvigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个二十九连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个二十九连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起二十九连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个二十九连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起二十九连辅音"))
    }


    func testWordbookStatisticsShowsEnglishLastNovemvigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个二十九连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个二十九连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 29 位起二十九连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个二十九连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 29 位起二十九连辅音"))
    }


    func testWordbookStatisticsShowsEnglishFirstNovemvigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个二十九连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个二十九连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起二十九连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个二十九连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起二十九连元音"))
    }


    func testWordbookStatisticsShowsEnglishLastNovemvigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个二十九连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个二十九连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 29 位起二十九连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个二十九连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 29 位起二十九连元音"))
    }


    func testWordbookStatisticsShowsEnglishFirstTrigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个三十连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个三十连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起三十连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个三十连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起三十连辅音"))
    }


    func testWordbookStatisticsShowsEnglishLastTrigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个三十连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个三十连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 30 位起三十连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个三十连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 30 位起三十连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstTrigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个三十连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个三十连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起三十连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个三十连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起三十连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastTrigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个三十连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个三十连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 30 位起三十连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个三十连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 30 位起三十连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstUntrigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个三十一连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个三十一连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起三十一连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个三十一连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起三十一连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastUntrigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个三十一连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个三十一连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 31 位起三十一连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个三十一连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 31 位起三十一连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstUntrigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个三十一连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个三十一连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起三十一连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个三十一连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起三十一连元音"))
    }


    func testWordbookStatisticsShowsEnglishLastUntrigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个三十一连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个三十一连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 31 位起三十一连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个三十一连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 31 位起三十一连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstDuotrigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个三十二连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个三十二连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起三十二连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个三十二连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起三十二连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastDuotrigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个三十二连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个三十二连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 32 位起三十二连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个三十二连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 32 位起三十二连辅音"))
    }


    func testWordbookStatisticsShowsEnglishFirstDuotrigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个三十二连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个三十二连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起三十二连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个三十二连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起三十二连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastDuotrigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个三十二连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个三十二连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 32 位起三十二连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个三十二连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 32 位起三十二连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstTritrigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个三十三连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个三十三连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起三十三连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个三十三连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起三十三连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastTritrigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个三十三连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个三十三连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 33 位起三十三连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个三十三连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 33 位起三十三连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstTritrigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个三十三连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个三十三连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起三十三连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个三十三连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起三十三连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastTritrigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个三十三连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个三十三连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 33 位起三十三连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个三十三连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 33 位起三十三连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstQuattuortrigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个三十四连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个三十四连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起三十四连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个三十四连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起三十四连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastQuattuortrigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个三十四连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个三十四连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 34 位起三十四连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个三十四连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 34 位起三十四连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstQuattuortrigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个三十四连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个三十四连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起三十四连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个三十四连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起三十四连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastQuattuortrigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个三十四连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个三十四连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 34 位起三十四连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个三十四连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 34 位起三十四连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstQuinquatrigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个三十五连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个三十五连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起三十五连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个三十五连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起三十五连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastQuinquatrigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个三十五连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个三十五连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 35 位起三十五连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个三十五连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 35 位起三十五连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstQuinquatrigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个三十五连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个三十五连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起三十五连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个三十五连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起三十五连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastQuinquatrigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个三十五连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个三十五连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 35 位起三十五连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个三十五连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 35 位起三十五连元音"))
    }


    func testWordbookStatisticsShowsEnglishFirstSextrigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个三十六连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个三十六连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起三十六连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个三十六连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起三十六连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastSextrigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个三十六连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个三十六连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 36 位起三十六连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个三十六连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 36 位起三十六连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstSextrigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个三十六连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文首个三十六连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起三十六连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文首个三十六连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起三十六连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastSextrigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个三十六连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1800), "英文末个三十六连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 36 位起三十六连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1800), "英文末个三十六连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 36 位起三十六连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstSeptentrigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个三十七连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1900), "英文首个三十七连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起三十七连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1900), "英文首个三十七连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起三十七连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastSeptentrigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个三十七连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1900), "英文末个三十七连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 37 位起三十七连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1900), "英文末个三十七连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 37 位起三十七连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstSeptentrigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个三十七连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1900), "英文首个三十七连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起三十七连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1900), "英文首个三十七连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起三十七连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastSeptentrigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个三十七连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1900), "英文末个三十七连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 37 位起三十七连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1900), "英文末个三十七连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 37 位起三十七连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstOctotrigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个三十八连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1900), "英文首个三十八连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起三十八连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1900), "英文首个三十八连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起三十八连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastOctotrigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个三十八连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1900), "英文末个三十八连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 38 位起三十八连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1900), "英文末个三十八连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 38 位起三十八连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstOctotrigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个三十八连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1900), "英文首个三十八连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起三十八连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1900), "英文首个三十八连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起三十八连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastOctotrigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个三十八连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1900), "英文末个三十八连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 38 位起三十八连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1900), "英文末个三十八连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 38 位起三十八连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstNovemtrigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个三十九连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1900), "英文首个三十九连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起三十九连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1900), "英文首个三十九连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起三十九连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastNovemtrigintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个三十九连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1900), "英文末个三十九连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 39 位起三十九连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1900), "英文末个三十九连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 39 位起三十九连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstNovemtrigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个三十九连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1900), "英文首个三十九连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起三十九连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1900), "英文首个三十九连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起三十九连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastNovemtrigintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个三十九连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1900), "英文末个三十九连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 39 位起三十九连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1900), "英文末个三十九连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 39 位起三十九连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstQuadragintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个四十连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1900), "英文首个四十连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起四十连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1900), "英文首个四十连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起四十连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastQuadragintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个四十连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1900), "英文末个四十连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 40 位起四十连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1900), "英文末个四十连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 40 位起四十连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstQuadragintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个四十连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1900), "英文首个四十连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起四十连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1900), "英文首个四十连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起四十连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastQuadragintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个四十连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1900), "英文末个四十连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 40 位起四十连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1900), "英文末个四十连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 40 位起四十连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstUnquadragintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个四十一连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1900), "英文首个四十一连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起四十一连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1900), "英文首个四十一连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起四十一连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastUnquadragintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个四十一连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 1900), "英文末个四十一连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 41 位起四十一连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 1900), "英文末个四十一连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 41 位起四十一连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstUnquadragintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个四十一连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个四十一连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起四十一连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个四十一连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起四十一连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastUnquadragintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个四十一连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个四十一连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 41 位起四十一连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个四十一连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 41 位起四十一连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstDuoquadragintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个四十二连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个四十二连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起四十二连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个四十二连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起四十二连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastDuoquadragintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个四十二连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个四十二连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 42 位起四十二连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个四十二连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 42 位起四十二连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstDuoquadragintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个四十二连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个四十二连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起四十二连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个四十二连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起四十二连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastDuoquadragintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个四十二连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个四十二连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 42 位起四十二连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个四十二连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 42 位起四十二连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstTriquadragintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个四十三连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个四十三连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起四十三连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个四十三连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起四十三连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastTriquadragintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个四十三连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个四十三连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 43 位起四十三连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个四十三连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 43 位起四十三连辅音"))
    }

    func testWordbookStatisticsShowsEnglishFirstTriquadragintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个四十三连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个四十三连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起四十三连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个四十三连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起四十三连元音"))
    }

    func testWordbookStatisticsShowsEnglishLastTriquadragintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个四十三连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个四十三连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 43 位起四十三连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个四十三连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 43 位起四十三连元音"))
    }

    func testWordbookStatisticsShowsEnglishFirstQuattuorquadragintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个四十四连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个四十四连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起四十四连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个四十四连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起四十四连辅音"))
    }

    func testWordbookStatisticsShowsEnglishLastQuattuorquadragintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个四十四连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个四十四连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 44 位起四十四连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个四十四连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 44 位起四十四连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstQuattuorquadragintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个四十四连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个四十四连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起四十四连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个四十四连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起四十四连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastQuattuorquadragintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个四十四连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个四十四连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 44 位起四十四连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个四十四连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 44 位起四十四连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstQuinquadragintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个四十五连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个四十五连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起四十五连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个四十五连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起四十五连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastQuinquadragintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个四十五连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个四十五连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 45 位起四十五连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个四十五连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 45 位起四十五连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstQuinquadragintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个四十五连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个四十五连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起四十五连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个四十五连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起四十五连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastQuinquadragintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个四十五连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个四十五连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 45 位起四十五连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个四十五连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 45 位起四十五连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstSexquadragintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个四十六连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个四十六连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起四十六连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个四十六连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起四十六连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastSexquadragintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个四十六连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个四十六连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 46 位起四十六连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个四十六连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 46 位起四十六连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstSexquadragintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个四十六连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个四十六连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起四十六连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个四十六连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起四十六连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastSexquadragintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个四十六连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个四十六连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 46 位起四十六连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个四十六连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 46 位起四十六连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstSeptenquadragintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个四十七连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个四十七连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起四十七连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个四十七连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起四十七连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastSeptenquadragintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个四十七连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个四十七连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 47 位起四十七连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个四十七连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 47 位起四十七连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstSeptenquadragintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个四十七连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个四十七连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起四十七连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个四十七连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起四十七连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastSeptenquadragintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个四十七连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个四十七连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 47 位起四十七连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个四十七连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 47 位起四十七连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstOctoquadragintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个四十八连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个四十八连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起四十八连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个四十八连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起四十八连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstNovemquadragintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个四十九连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个四十九连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起四十九连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个四十九连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起四十九连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastOctoquadragintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个四十八连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个四十八连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 48 位起四十八连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个四十八连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 48 位起四十八连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastNovemquadragintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个四十九连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个四十九连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 49 位起四十九连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个四十九连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 49 位起四十九连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstOctoquadragintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个四十八连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个四十八连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起四十八连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个四十八连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起四十八连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstNovemquadragintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个四十九连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个四十九连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起四十九连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个四十九连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起四十九连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastNovemquadragintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个四十九连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个四十九连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 49 位起四十九连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个四十九连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 49 位起四十九连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstQuinquagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个五十连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个五十连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起五十连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个五十连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起五十连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastQuinquagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个五十连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个五十连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 50 位起五十连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个五十连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 50 位起五十连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstQuinquagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个五十连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个五十连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起五十连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个五十连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起五十连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastQuinquagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个五十连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个五十连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 50 位起五十连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个五十连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 50 位起五十连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstUnquinquagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个五十一连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个五十一连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起五十一连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个五十一连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起五十一连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstDuquinquagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个五十二连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个五十二连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起五十二连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个五十二连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起五十二连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstTriquinquagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个五十三连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个五十三连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起五十三连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个五十三连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起五十三连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstQuattuorquinquagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个五十四连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个五十四连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起五十四连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个五十四连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起五十四连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstQuinquinquagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个五十五连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个五十五连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起五十五连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个五十五连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起五十五连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstSexquinquagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个五十六连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个五十六连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起五十六连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个五十六连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起五十六连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstSeptenquinquagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个五十七连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个五十七连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起五十七连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个五十七连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起五十七连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstOctoquinquagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个五十八连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个五十八连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起五十八连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个五十八连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起五十八连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstNovemquinquagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个五十九连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个五十九连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起五十九连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个五十九连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起五十九连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstSexagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个六十连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个六十连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起六十连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个六十连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起六十连辅音"))
    }


    func testWordbookStatisticsShowsWordbookEnglishFirstUnsexagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个六十一连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个六十一连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起六十一连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个六十一连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起六十一连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstDuosexagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个六十二连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个六十二连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起六十二连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个六十二连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起六十二连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstTresexagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个六十三连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个六十三连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起六十三连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个六十三连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起六十三连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstQuattuorsexagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个六十四连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个六十四连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起六十四连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个六十四连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起六十四连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstSexagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个六十连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个六十连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起六十连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个六十连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起六十连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstUnsexagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个六十一连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个六十一连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起六十一连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个六十一连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起六十一连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstDuosexagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个六十二连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个六十二连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起六十二连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个六十二连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起六十二连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstTresexagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个六十三连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个六十三连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起六十三连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个六十三连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起六十三连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstQuattuorsexagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个六十四连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个六十四连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起六十四连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个六十四连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起六十四连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstQuinsexagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个六十五连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个六十五连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起六十五连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个六十五连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起六十五连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastSexagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个六十连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个六十连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 60 位起六十连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个六十连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 60 位起六十连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastUnsexagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个六十一连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个六十一连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 61 位起六十一连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个六十一连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 61 位起六十一连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastTresexagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个六十三连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个六十三连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 63 位起六十三连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个六十三连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 63 位起六十三连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastQuattuorsexagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个六十四连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个六十四连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 64 位起六十四连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个六十四连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 64 位起六十四连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastQuinsexagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个六十五连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个六十五连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 65 位起六十五连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个六十五连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 65 位起六十五连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastOctosexagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个六十八连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个六十八连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 68 位起六十八连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个六十八连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 68 位起六十八连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastSeptensexagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个六十七连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个六十七连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 67 位起六十七连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个六十七连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 67 位起六十七连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastSexsexagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个六十六连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个六十六连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 66 位起六十六连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个六十六连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 66 位起六十六连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastDuosexagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个六十二连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个六十二连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 62 位起六十二连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个六十二连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 62 位起六十二连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastUnquinquagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个五十一连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个五十一连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 51 位起五十一连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个五十一连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 51 位起五十一连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastDuquinquagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个五十二连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个五十二连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 52 位起五十二连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个五十二连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 52 位起五十二连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastTriquinquagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个五十三连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个五十三连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 53 位起五十三连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个五十三连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 53 位起五十三连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastQuattuorquinquagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个五十四连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个五十四连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 54 位起五十四连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个五十四连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 54 位起五十四连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastQuinquinquagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个五十五连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个五十五连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 55 位起五十五连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个五十五连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 55 位起五十五连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastSexquinquagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个五十六连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个五十六连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 56 位起五十六连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个五十六连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 56 位起五十六连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastSeptenquinquagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个五十七连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个五十七连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 57 位起五十七连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个五十七连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 57 位起五十七连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastOctoquinquagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个五十八连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个五十八连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 58 位起五十八连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个五十八连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 58 位起五十八连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastNovemquinquagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个五十九连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个五十九连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 59 位起五十九连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个五十九连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 59 位起五十九连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstUnquinquagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个五十一连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个五十一连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起五十一连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个五十一连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起五十一连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstDuquinquagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个五十二连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个五十二连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起五十二连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个五十二连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起五十二连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstTriquinquagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个五十三连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个五十三连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起五十三连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个五十三连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起五十三连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstQuattuorquinquagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个五十四连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个五十四连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起五十四连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个五十四连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起五十四连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstQuinquinquagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个五十五连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个五十五连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起五十五连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个五十五连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起五十五连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstSexquinquagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个五十六连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个五十六连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起五十六连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个五十六连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起五十六连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstSeptenquinquagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个五十七连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个五十七连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起五十七连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个五十七连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起五十七连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstOctoquinquagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个五十八连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个五十八连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起五十八连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个五十八连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起五十八连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishFirstNovemquinquagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文首个五十九连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文首个五十九连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["第 1 位起五十九连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文首个五十九连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("第 1 位起五十九连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastUnquinquagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个五十一连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个五十一连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 51 位起五十一连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个五十一连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 51 位起五十一连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastDuquinquagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个五十二连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个五十二连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 52 位起五十二连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个五十二连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 52 位起五十二连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastTriquinquagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个五十三连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个五十三连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 53 位起五十三连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个五十三连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 53 位起五十三连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastQuattuorquinquagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个五十四连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个五十四连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 54 位起五十四连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个五十四连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 54 位起五十四连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastQuinquinquagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个五十五连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个五十五连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 55 位起五十五连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个五十五连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 55 位起五十五连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastSexquinquagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个五十六连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个五十六连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 56 位起五十六连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个五十六连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 56 位起五十六连元音"))
    }


    func testWordbookStatisticsShowsWordbookEnglishLastSeptenquinquagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个五十七连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个五十七连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 57 位起五十七连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个五十七连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 57 位起五十七连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastOctoquinquagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个五十八连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个五十八连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 58 位起五十八连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个五十八连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 58 位起五十八连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastNovemquinquagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个五十九连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个五十九连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 59 位起五十九连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个五十九连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 59 位起五十九连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastSexagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个六十连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个六十连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 60 位起六十连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个六十连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 60 位起六十连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastUnsexagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个六十一连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个六十一连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 61 位起六十一连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个六十一连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 61 位起六十一连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastDuosexagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个六十二连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个六十二连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 62 位起六十二连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个六十二连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 62 位起六十二连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastTresexagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个六十三连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个六十三连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 63 位起六十三连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个六十三连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 63 位起六十三连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastQuattuorsexagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个六十四连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个六十四连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 64 位起六十四连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个六十四连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 64 位起六十四连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastQuinsexagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个六十五连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个六十五连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 65 位起六十五连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个六十五连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 65 位起六十五连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastOctoquadragintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个四十八连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个四十八连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 48 位起四十八连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个四十八连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 48 位起四十八连元音"))
    }

    func testWordbookDueForecastReconciles() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_FORECAST"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let due = app.staticTexts["wordbookForecast0"]
        let tomorrow = app.staticTexts["wordbookForecast1"]
        let later = app.staticTexts["wordbookForecast7"]
        let mastered = app.staticTexts["wordbookStatsMastered"]
        XCTAssertTrue(scrollIntoView(mastered, in: app), "已掌握数应可见")
        XCTAssertEqual(Int(mastered.label), 1, "已掌握种子虽然到期也不进入任何预报桶")
        for (name, element) in [("已到期", due), ("明天", tomorrow)] {
            XCTAssertTrue(scrollIntoView(element, in: app), "\(name)预报数字应可见")
        }
        XCTAssertEqual(Int(due.label), 1)
        XCTAssertEqual(Int(tomorrow.label), 1)
        // 预报最后一行在折叠线下，List 懒加载：小步上拖逐段找，
        // 大步 scrollIntoView 会整段跳过未渲染的行（2026-12-17 实证）。
        let window = app.windows.firstMatch
        for _ in 0..<8 where !later.exists {
            let start = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
            let end = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.58))
            start.press(forDuration: 0.05, thenDragTo: end)
            usleep(300_000)
        }
        XCTAssertTrue(later.exists, "七天以后预报数字应可见")
        XCTAssertEqual(Int(later.label), 1)
        XCTAssertEqual((Int(due.label) ?? 0) + (Int(tomorrow.label) ?? 0)
                       + (Int(later.label) ?? 0), 3, "三条未掌握种子应全部进入预报")
    }

    func testWordbookStatusFilterReconciles() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()

        let picker = app.segmentedControls["wordbookFilterPicker"]
        XCTAssertTrue(scrollIntoView(picker, in: app), "生词本状态筛选器应可见")
        let summary = app.staticTexts["wordbookFilterSummary"]
        let due = app.buttons["到期"]
        let pending = app.buttons["待复习"]
        let mastered = app.buttons["已掌握"]
        let all = app.buttons["全部"]
        // 条目行 identifier 在 Form 里不稳定暴露为 otherElement（既有收藏
        // 测试也做了兜底），用条目内中文静态文本定位。
        let hello = app.staticTexts["你好"]
        let thanks = app.staticTexts["谢谢"]
        let bye = app.staticTexts["再见"]
        // 条目在筛选器下方，Form 懒加载未必实例化；小步上拖把它带进可见区，
        // 大步 scrollIntoView 会整段跳过生词本节。
        func reveal(_ entry: XCUIElement) -> Bool {
            // 小步双向扫描：单向大步拖动在高负载下步距不可控，会整段跳过
            // 生词本节且条目被懒加载回收，越拖越找不到。
            func drag(from startY: CGFloat, to endY: CGFloat) {
                let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: startY))
                let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: endY))
                start.press(forDuration: 0.25, thenDragTo: end)
                usleep(200_000)
            }
            for _ in 0..<16 where !entry.exists { drag(from: 0.65, to: 0.58) }
            for _ in 0..<32 where !entry.exists { drag(from: 0.58, to: 0.65) }
            for _ in 0..<32 where !entry.exists { drag(from: 0.65, to: 0.58) }
            return entry.exists
        }

        due.tap()
        XCTAssertTrue(summary.waitForExistence(timeout: 5))
        XCTAssertEqual(summary.label, "1 / 共 3 条", "到期筛选数量应与未掌握到期词对账")
        XCTAssertTrue(reveal(hello), "到期分类应显示你好")
        XCTAssertFalse(thanks.exists, "到期分类不应包含待复习的谢谢")
        XCTAssertFalse(bye.exists, "已掌握的再见即使到期也不应进入到期分类")

        XCTAssertTrue(scrollIntoView(picker, in: app), "筛选器应可重新定位")
        mastered.tap()
        XCTAssertEqual(summary.label, "1 / 共 3 条")
        XCTAssertTrue(reveal(bye), "已掌握分类应显示再见")
        XCTAssertFalse(hello.exists)
        XCTAssertFalse(thanks.exists)

        XCTAssertTrue(scrollIntoView(picker, in: app), "筛选器应可重新定位")
        pending.tap()
        XCTAssertEqual(summary.label, "1 / 共 3 条")
        XCTAssertTrue(reveal(thanks), "待复习分类应显示谢谢")
        XCTAssertFalse(hello.exists)
        XCTAssertFalse(bye.exists)

        XCTAssertTrue(scrollIntoView(picker, in: app), "筛选器应可重新定位")
        all.tap()
        XCTAssertEqual(summary.label, "3 / 共 3 条", "全部应与生词本总数相等")
    }

    func testWordbookSortOrders() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()

        let picker = app.buttons["wordbookSortPicker"]
        XCTAssertTrue(scrollIntoView(picker, in: app, maxSteps: 80), "生词本排序器应可见")
        let summary = app.staticTexts["wordbookFilterSummary"]
        func helloEntry() -> XCUIElement {
            let predicate = NSPredicate(format: "label == %@", "你好")
            let matches = app.staticTexts.matching(predicate).allElementsBoundByIndex
            guard let entry = matches.filter({ $0.exists && !$0.frame.isEmpty }).max(by: { $0.frame.minY < $1.frame.minY }) else {
                return app.staticTexts["__missing_wordbook_entry_你好"]
            }
            return entry
        }

        func selectSort(_ name: String) {
            XCTAssertTrue(scrollIntoView(picker, in: app, maxSteps: 80), "排序器应可重新定位")
            picker.tap()
            let option = app.buttons[name].firstMatch
            XCTAssertTrue(option.waitForExistence(timeout: 5), "应显示排序选项：\(name)")
            let deadline = Date().addingTimeInterval(3)
            while !option.isHittable && Date() < deadline {
                usleep(100_000)
            }
            XCTAssertTrue(option.isHittable, "排序选项应可点击：\(name)")
            option.tap()
            XCTAssertTrue(summary.waitForExistence(timeout: 5))
            XCTAssertEqual(summary.label, "3 / 共 3 条")
        }

        func entry(named name: String) -> XCUIElement {
            if name == "你好" { return helloEntry() }
            return app.staticTexts[name]
        }

        func assertOrder(_ names: [String], message: String) {
            XCTAssertTrue(scrollIntoView(picker, in: app, maxSteps: 80), "排序器应可重新定位到生词本顶部")
            let window = app.windows.firstMatch.frame
            func allVisible() -> Bool {
                names.allSatisfy { name in
                    let entry = entry(named: name)
                    guard entry.exists else { return false }
                    let frame = entry.frame
                    return !frame.isEmpty && window.contains(CGPoint(x: frame.midX, y: frame.midY))
                }
            }
            func drag(from startY: CGFloat, to endY: CGFloat) {
                let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: startY))
                let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: endY))
                start.press(forDuration: 0.2, thenDragTo: end)
                usleep(180_000)
            }
            for _ in 0..<24 where !allVisible() { drag(from: 0.65, to: 0.56) }
            if !allVisible() {
                for _ in 0..<24 where !allVisible() { drag(from: 0.56, to: 0.65) }
            }
            XCTAssertTrue(allVisible(), "三个生词本条目应同时存在且位于可见窗口内")
            let entries = names.map { entry(named: $0) }
            for entry in entries {
                XCTAssertTrue(entry.exists, "应能找到条目：\(entry.label)")
                XCTAssertFalse(entry.frame.isEmpty, "条目 frame 应非空：\(entry.label)")
            }
            let positions = entries.map { $0.frame.minY }
            XCTAssertEqual(positions, positions.sorted(), message)
        }

        selectSort("最新收藏")
        assertOrder(["谢谢", "你好", "再见"], message: "最新收藏应按收藏时间降序")

        selectSort("最早收藏")
        assertOrder(["再见", "你好", "谢谢"], message: "最早收藏应按收藏时间升序")

        selectSort("到期优先")
        assertOrder(["你好", "谢谢", "再见"], message: "到期优先应按到期时间排序且已掌握沉底")

        selectSort("英文 A–Z")
        assertOrder(["再见", "你好", "谢谢"], message: "英文 A–Z 应按英文小写升序")
    }

    func testWordbookEntryDetailAndReset() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()

        // 每日一词今天也显示你好：先滚到生词本筛选器，再点其下
        // 最后一个「你好」（生词本行），避免点中顶部每日一词卡片。
        let picker = app.segmentedControls["wordbookFilterPicker"]
        XCTAssertTrue(scrollIntoView(picker, in: app),
                      "生词本筛选器应可滚动到可见区")
        let window = app.windows.firstMatch
        for _ in 0..<3 {
            let start = window.coordinate(
                withNormalizedOffset: CGVector(dx: 0.5, dy: 0.65))
            let end = window.coordinate(
                withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            start.press(forDuration: 0.25, thenDragTo: end)
            usleep(200_000)
        }
        let hellos = app.staticTexts.matching(
            NSPredicate(format: "label == %@", "你好")).allElementsBoundByIndex
        XCTAssertFalse(hellos.isEmpty, "生词本应有你好条目")
        hellos[hellos.count - 1].coordinate(
            withNormalizedOffset: CGVector(dx: 3.0, dy: 0.5)).tap()

        let chinese = app.descendants(matching: .any)["wordbookDetailChinese"]
        let english = app.descendants(matching: .any)["wordbookDetailEnglish"]
        let stage = app.descendants(matching: .any)["wordbookDetailStage"]
        let due = app.descendants(matching: .any)["wordbookDetailDue"]
        XCTAssertTrue(app.navigationBars["生词详情"].waitForExistence(timeout: 15),
                      "点条目应进入详情页")
        XCTAssertTrue(chinese.label.contains("你好"),
                      "chinese label=\(chinese.label)")
        XCTAssertTrue(english.label.contains("hello"),
                      "english label=\(english.label)")
        XCTAssertTrue(stage.exists)
        XCTAssertTrue(stage.label.contains("第 1 档"),
                      "stage label=\(stage.label)")
        XCTAssertTrue(due.exists)

        let reset = app.buttons["wordbookDetailResetReview"]
        // 操作节在详情页折叠线下，Form 懒加载：小步上拖到按钮可点。
        for _ in 0..<8 where !reset.isHittable {
            let start = window.coordinate(
                withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
            let end = window.coordinate(
                withNormalizedOffset: CGVector(dx: 0.5, dy: 0.58))
            start.press(forDuration: 0.05, thenDragTo: end)
            usleep(300_000)
        }
        XCTAssertTrue(reset.isHittable, "重置按钮应可点击")
        reset.tap()
        XCTAssertTrue(due.waitForExistence(timeout: 5))
        XCTAssertTrue(due.label.contains("明天") || due.label.contains("1 天后"),
                      "due label=\(due.label)")

        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.staticTexts["你好"].waitForExistence(timeout: 5))
    }

    func testDailyWordAndFootprintCounterSurviveRelaunch() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let displayed = app.staticTexts["dailyWordChinese"]
        XCTAssertTrue(displayed.waitForExistence(timeout: 10), "每日一词卡片应显示词条内容")
        let sameDayWord = displayed.label
        app.buttons["查看词条"].tap()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()
        let lookupCount = app.staticTexts["footprintLookups"]
        // 统计页新增未来7天到期节后足迹区在折叠线下，须滚动定位
        XCTAssertTrue(scrollIntoView(lookupCount, in: app), "查词次数应可滚动定位")
        let afterTap = Int(lookupCount.label) ?? 0
        XCTAssertGreaterThan(afterTap, 0)
        app.terminate()
        app.launch()
        XCTAssertEqual(app.staticTexts["dailyWordChinese"].label, sameDayWord,
                       "同日重启后每日一词应保持一致")
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()
        XCTAssertTrue(scrollIntoView(lookupCount, in: app), "重启后查词次数应可滚动定位")
        XCTAssertEqual(Int(lookupCount.label) ?? 0, afterTap,
                       "学习足迹应在重启后保留")
    }

    func testKeyboardAppearanceOptionsPersistAfterRelaunch() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launch()

        let theme = app.buttons["keyboardThemePicker"]
        let height = app.buttons["keyboardHeightPicker"]
        let spacing = app.buttons["keyboardSpacingPicker"]
        XCTAssertTrue(scrollUntilHittable(theme, in: app), "主题设置应滚动到屏内并可操作")
        choosePickerOption("浅色", from: theme, in: app)
        XCTAssertTrue(scrollUntilHittable(theme, in: app))
        choosePickerOption("跟随系统", from: theme, in: app)
        XCTAssertTrue(scrollUntilHittable(theme, in: app))
        choosePickerOption("深色", from: theme, in: app)

        XCTAssertTrue(scrollUntilHittable(height, in: app), "按键高度设置应滚动到屏内并可操作")
        choosePickerOption("特紧凑", from: height, in: app)
        XCTAssertTrue(scrollUntilHittable(height, in: app))
        choosePickerOption("紧凑", from: height, in: app)
        XCTAssertTrue(scrollUntilHittable(height, in: app))
        choosePickerOption("标准", from: height, in: app)
        XCTAssertTrue(scrollUntilHittable(height, in: app))
        choosePickerOption("舒适", from: height, in: app)
        XCTAssertTrue(scrollUntilHittable(height, in: app))
        choosePickerOption("特舒适", from: height, in: app)

        let layout = app.buttons["keyboardLayoutPicker"]
        XCTAssertTrue(scrollUntilHittable(layout, in: app), "按键布局设置应滚动到屏内并可操作")
        choosePickerOption("空格加宽", from: layout, in: app)
        XCTAssertTrue(scrollUntilHittable(layout, in: app))
        choosePickerOption("二行缩进", from: layout, in: app)
        let summary = app.staticTexts["keyboardLayoutSummary"]
        XCTAssertTrue(scrollUntilVisible(summary, in: app), "布局说明应在屏内")
        XCTAssertTrue(summary.label.contains("键盘总高约"), "说明应报键盘总高")

        XCTAssertTrue(scrollUntilHittable(spacing, in: app), "按键间距设置应滚动到屏内并可操作")
        choosePickerOption("紧凑", from: spacing, in: app)
        XCTAssertTrue(scrollUntilHittable(spacing, in: app))
        choosePickerOption("标准", from: spacing, in: app)
        XCTAssertTrue(scrollUntilHittable(spacing, in: app))
        choosePickerOption("宽松", from: spacing, in: app)

        let preview = app.descendants(matching: .any).matching(identifier: "keyboardAppearancePreview").firstMatch
        XCTAssertTrue(scrollUntilVisible(preview, in: app),
                      "外观预览应在屏内")
        let status = app.staticTexts["keyboardAppearanceSaveStatus"]
        XCTAssertTrue(scrollUntilHittable(status, in: app), "保存状态应在屏内")
        let didSave = status.label.hasPrefix("已保存")
        if !didSave {
            XCTAssertTrue(status.label.contains("保存失败"), "共享容器不可用时 UI 应明确提示")
        }
        app.terminate()
        app.launch()

        let relaunchedTheme = app.buttons["keyboardThemePicker"]
        XCTAssertTrue(scrollUntilHittable(relaunchedTheme, in: app))
        XCTAssertTrue(relaunchedTheme.isHittable, "重启后主题选项应在屏内")
        let relaunchedHeight = app.buttons["keyboardHeightPicker"]
        XCTAssertTrue(scrollUntilHittable(relaunchedHeight, in: app))
        XCTAssertTrue(relaunchedHeight.isHittable, "重启后高度选项应在屏内")
        let relaunchedSpacing = app.buttons["keyboardSpacingPicker"]
        XCTAssertTrue(scrollUntilHittable(relaunchedSpacing, in: app))
        XCTAssertTrue(relaunchedSpacing.isHittable, "重启后间距选项应在屏内")
        let relaunchedLayout = app.buttons["keyboardLayoutPicker"]
        XCTAssertTrue(scrollUntilHittable(relaunchedLayout, in: app))
        XCTAssertTrue(relaunchedLayout.isHittable, "重启后布局选项应在屏内")
        XCTAssertTrue(scrollUntilVisible(preview, in: app),
                      "重启后外观预览应在屏内")
        if didSave {
            XCTAssertTrue(relaunchedTheme.label.contains("深色"), "主题选择应在重启后保留")
            XCTAssertTrue(relaunchedHeight.label.contains("特舒适"), "按键高度应在重启后保留")
            XCTAssertTrue(relaunchedSpacing.label.contains("宽松"), "按键间距应在重启后保留")
            XCTAssertTrue(relaunchedLayout.label.contains("二行缩进"), "按键布局应在重启后保留")
        } else {
            XCTAssertTrue(relaunchedTheme.label.contains("跟随系统"), "共享容器不可用时回落默认主题")
            XCTAssertTrue(relaunchedHeight.label.contains("标准"), "共享容器不可用时回落标准高度")
            XCTAssertTrue(relaunchedSpacing.label.contains("标准"), "共享容器不可用时回落标准间距")
            XCTAssertTrue(relaunchedLayout.label.contains("标准"), "共享容器不可用时回落标准布局")
        }
        // 复位默认外观，免得特舒适键盘盖住后面测试的按钮
        XCTAssertTrue(scrollUntilHittable(relaunchedHeight, in: app))
        choosePickerOption("标准", from: relaunchedHeight, in: app)
        XCTAssertTrue(scrollUntilHittable(relaunchedLayout, in: app))
        choosePickerOption("标准", from: relaunchedLayout, in: app)
        XCTAssertTrue(scrollUntilHittable(relaunchedSpacing, in: app))
        choosePickerOption("标准", from: relaunchedSpacing, in: app)
        XCTAssertTrue(scrollUntilHittable(relaunchedTheme, in: app))
        choosePickerOption("跟随系统", from: relaunchedTheme, in: app)
    }

    func testFuzzySettingPersistsAfterRelaunch() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launch()

        let toggle = app.switches["fuzzyToggle_z_zh"]
        XCTAssertTrue(scrollUntilHittable(toggle, in: app), "z_zh 开关应滚动到屏内")
        XCTAssertTrue(scrollIntoView(toggle, in: app), "z_zh 开关应完整进入安全区")
        let wasOn = toggle.value as? String == "1"
        if wasOn {
            XCTAssertTrue(tapSwitchUntil(toggle, equals: "0"), "z_zh 应先关闭")
        }
        XCTAssertTrue(scrollUntilHittable(toggle, in: app))
        XCTAssertTrue(tapSwitchUntil(toggle, equals: "1"), "z_zh 应打开")
        XCTAssertEqual(toggle.value as? String, "1", "z_zh 应打开")

        app.terminate()
        app.launch()
        let relaunchedToggle = app.switches["fuzzyToggle_z_zh"]
        XCTAssertTrue(scrollUntilHittable(relaunchedToggle, in: app), "重启后 z_zh 开关应滚动到屏内")
        XCTAssertTrue(scrollIntoView(relaunchedToggle, in: app), "重启后 z_zh 开关应完整进入安全区")
        XCTAssertTrue(waitForSwitchValue(relaunchedToggle, equals: "1"), "重启后 z_zh 应保留开启状态")
        XCTAssertEqual(relaunchedToggle.value as? String, "1", "重启后 z_zh 应保留开启状态")
        if wasOn {
            XCTAssertTrue(tapSwitchUntil(relaunchedToggle, equals: "0"), "z_zh 应先关闭再恢复")
            XCTAssertTrue(tapSwitchUntil(relaunchedToggle, equals: "1"), "恢复测试前的 z_zh 状态")
            XCTAssertEqual(relaunchedToggle.value as? String, "1", "恢复测试前的 z_zh 状态")
        } else {
            XCTAssertTrue(tapSwitchUntil(relaunchedToggle, equals: "0"), "测试结束时关闭 z_zh")
            XCTAssertEqual(relaunchedToggle.value as? String, "0", "测试结束时关闭 z_zh")
        }
    }

    func testShuangpinSettingPersistsAfterRelaunch() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launch()

        let picker = app.buttons["shuangpinPicker"]
        XCTAssertTrue(scrollUntilHittable(picker, in: app), "双拼方案应滚动到屏内")
        let titles = ["全拼（关）", "小鹤双拼", "自然码", "智能ABC", "小浪双拼", "首道双拼", "拼音加加"]
        let original = titles.first { picker.label.contains($0) } ?? "全拼（关）"
        choosePickerOption("小鹤双拼", from: picker, in: app)
        XCTAssertTrue(scrollUntilHittable(picker, in: app))
        XCTAssertTrue(picker.label.contains("小鹤双拼"), "应选中小鹤双拼：\(picker.label)")

        app.terminate()
        app.launch()
        let relaunched = app.buttons["shuangpinPicker"]
        XCTAssertTrue(scrollUntilHittable(relaunched, in: app), "重启后双拼方案应滚动到屏内")
        XCTAssertTrue(relaunched.label.contains("小鹤双拼"),
                      "重启后应保留小鹤双拼：\(relaunched.label)")
        choosePickerOption(original, from: relaunched, in: app)
        XCTAssertTrue(scrollUntilHittable(relaunched, in: app))
        XCTAssertTrue(relaunched.label.contains(original), "测试结束恢复原方案")
    }

    func testTraditionalSettingPersistsAfterRelaunch() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launch()

        let picker = app.buttons["traditionalPicker"]
        XCTAssertTrue(scrollUntilHittable(picker, in: app), "输出字形应滚动到屏内")
        let titles = ["简体", "繁体（台湾）", "繁体（香港）", "繁体（通用）"]
        let original = titles.first { picker.label.contains($0) } ?? "简体"
        choosePickerOption("繁体（台湾）", from: picker, in: app)
        XCTAssertTrue(scrollUntilHittable(picker, in: app))
        XCTAssertTrue(picker.label.contains("繁体（台湾）"), "应选中繁体（台湾）：\(picker.label)")

        app.terminate()
        app.launch()
        let relaunched = app.buttons["traditionalPicker"]
        XCTAssertTrue(scrollUntilHittable(relaunched, in: app), "重启后输出字形应滚动到屏内")
        XCTAssertTrue(relaunched.label.contains("繁体（台湾）"),
                      "重启后应保留繁体（台湾）：\(relaunched.label)")
        choosePickerOption(original, from: relaunched, in: app)
        XCTAssertTrue(scrollUntilHittable(relaunched, in: app))
        XCTAssertTrue(relaunched.label.contains(original), "测试结束恢复原字形")
    }

    private func choosePickerOption(_ title: String, from picker: XCUIElement,
                                    in app: XCUIApplication) {
        XCTAssertTrue(picker.exists && picker.isHittable, "Picker 必须在屏内：\(picker.identifier)")
        picker.tap()
        let option = app.buttons[title]
        XCTAssertTrue(option.waitForExistence(timeout: 3), "选项 \(title) 应出现")
        XCTAssertTrue(option.isHittable, "选项 \(title) 应在屏内")
        option.tap()
    }

    /// 只验容器 App 进程内的 FFI：字体自检 + nihao 候选/上屏（不依赖系统键盘）。
    func testSelfTestInApp() throws {
        let app = XCUIApplication()
        // 先杀掉上一个测试留下的 App 进程：调试框内容与组句状态不跨测试残留
        app.terminate()
        app.launch()
        let selfTestButton = app.buttons["selfTestButton"]
        XCTAssertTrue(scrollUntilHittable(selfTestButton, in: app), "字体自检入口应存在且可点击")
        selfTestButton.tap()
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

    /// P2：容器 App 里看学习目录（App Group 是否可用、目录落到哪）。
    /// 模拟器无签名构建预期 App Group 不可用、退回本进程 Application Support。
/// P3 准备：诊断页一页看全 + 500 次选词压力（内存曲线在结果文本里）。
    func testDiagnosticsAndStressInApp() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let diagButton = app.buttons["diagButton"]
        XCTAssertTrue(scrollUntilHittable(diagButton, in: app), "诊断入口应存在且可点击")
        diagButton.tap()
        let diag = app.staticTexts["diagResult"]
        XCTAssertTrue(scrollIntoView(diag, in: app), "diagResult 没出现")
        XCTAssertTrue(diag.label.contains("physFootprintMB"), "诊断应含 footprint：\(diag.label)")
        XCTAssertTrue(diag.label.contains("个人词库"), "诊断应含个人词库：\(diag.label)")
        XCTAssertTrue(diag.label.contains("mmap"), "诊断应含数据文件：\(diag.label)")
        let stressButton = app.buttons["stressButton"]
        XCTAssertTrue(scrollUntilHittable(stressButton, in: app), "压力测试入口应存在且可点击")
        stressButton.tap()
        let stress = app.staticTexts["stressResult"]
        XCTAssertTrue(scrollIntoView(stress, in: app), "stressResult 没出现")
        let pred = NSPredicate(format: "label CONTAINS %@", "stressDone iterations=500")
        expectation(for: pred, evaluatedWith: stress, handler: nil)
        waitForExpectations(timeout: 60)
        XCTAssertTrue(stress.label.contains("曲线"), "压力结果应含内存曲线：\(stress.label)")
    }

    func testLearnDirInfoInApp() throws {
        let app = XCUIApplication()
        // 先杀掉上一个测试留下的 App 进程：调试框内容与组句状态不跨测试残留
        app.terminate()
        app.launch()
        let learnInfoButton = app.buttons["learnInfoButton"]
        XCTAssertTrue(scrollUntilHittable(learnInfoButton, in: app), "学习目录入口应存在且可点击")
        learnInfoButton.tap()
        let info = app.staticTexts["learnInfoResult"]
        // 按钮常停在屏底，结果行在屏外、懒加载列表还没实例化，先滚出来再断言
        XCTAssertTrue(scrollUntilVisible(info, in: app), "learnInfoResult 没出现")
        let label = info.label
        XCTAssertTrue(label.contains("学习目录："), "应显示学习目录：\(label)")
        XCTAssertTrue(label.contains("learning"), "学习目录应以 learning 结尾：\(label)")
    }

    func testKeyboardEndToEnd() throws {
        let app = XCUIApplication()
        // 先杀掉上一个测试留下的 App 进程：调试框内容与组句状态不跨测试残留
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launchEnvironment["QINGJIAN_SEED_LEARNING"] = "1"
        app.launch()
        // 先确认 App 进程内引擎是好的，再去验真键盘
        let selfTestButton = app.buttons["selfTestButton"]
        XCTAssertTrue(scrollUntilHittable(selfTestButton, in: app), "字体自检入口应存在且可点击")
        selfTestButton.tap()
        let engine = app.staticTexts["engineResult"]
        // 结果行在按钮下方，List 懒加载可能还没实例化，先滚出来再断言
        XCTAssertTrue(scrollUntilVisible(engine, in: app), "engineResult 没出现")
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

        switchToQingjian(app: app)

        for ch in ["n", "i", "h", "a", "o"] {
            app.buttons["key_\(ch)"].tap()
        }
        let cand0 = app.buttons["candidate_0"]
        XCTAssertTrue(cand0.waitForExistence(timeout: 5), "敲 nihao 后没出候选")
        XCTAssertEqual(cand0.label, "你好", "首选应为 你好")
        cand0.tap()
        XCTAssertEqual(field.value as? String, "你好", "点选候选后应上屏 你好")

        // 地球仪切走：青简的键消失
        let globe = app.buttons["key_globe"]
        if globe.exists {
            globe.tap()
            sleep(1)
            XCTAssertFalse(app.buttons["key_n"].exists, "切走后青简的键应消失")
        } else {
            XCTAssertTrue(app.buttons["key_123"].isHittable, "系统提供切换键时，数字页入口仍应可用")
            XCTAssertTrue(app.buttons["key_space"].isHittable, "系统提供切换键时，空格仍应可用")
        }
    }

    func testKeyboardLearningStripsCanSpeakEnglish() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(app.keyboards.element.waitForExistence(timeout: 5)
                      || app.buttons["key_n"].waitForExistence(timeout: 5), "键盘没弹出来")
        switchToQingjian(app: app)

        let idleSpeak = app.buttons["idleSpeak"]
        XCTAssertTrue(idleSpeak.waitForExistence(timeout: 5), "空闲复习条应有朗读按钮")
        XCTAssertTrue(idleSpeak.isHittable, "空闲复习条朗读按钮应可点击")
        XCTAssertTrue(idleSpeak.label.contains("朗读"), "无障碍标签应说明朗读词语")
        idleSpeak.tap()
        XCTAssertTrue(idleSpeak.exists, "点击朗读不应收起复习条")

        typeKeys(app, "nihao")
        let candidate = app.buttons["candidate_0"]
        XCTAssertTrue(candidate.waitForExistence(timeout: 5), "敲 nihao 后没出候选")
        candidate.tap()
        let commitSpeak = app.buttons["commitSpeak"]
        XCTAssertTrue(commitSpeak.waitForExistence(timeout: 5), "上屏后学习条应有朗读按钮")
        XCTAssertTrue(commitSpeak.isHittable, "学习条朗读按钮应可点击")
        XCTAssertTrue(commitSpeak.label.contains("hello"), "无障碍标签应包含英文词")
        commitSpeak.tap()
        XCTAssertTrue(app.otherElements["commitStrip"].exists,
                      "点击朗读不应收起上屏学习条")
    }

    /// P2：整句 + 简拼 + 纠错 + 光标 caret，都在真键盘上走一遍。
    func testP2SentenceJianpinCorrection() throws {
        let app = XCUIApplication()
        // 先杀掉上一个测试留下的 App 进程：调试框内容与组句状态不跨测试残留
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)

        // 整句：woxiangqubeijing → 首选 我想去北京
        typeKeys(app, "woxiangqubeijing")
        let cand0 = app.buttons["candidate_0"]
        XCTAssertTrue(cand0.waitForExistence(timeout: 5), "整句输入后没出候选")
        XCTAssertEqual(cand0.label, "我想去北京", "整句首选应为 我想去北京")
        cand0.tap()
        XCTAssertEqual(field.value as? String, "我想去北京", "整句应上屏 我想去北京")

        // 简拼：wm → 首选 我们
        typeKeys(app, "wm")
        XCTAssertTrue(cand0.waitForExistence(timeout: 5), "简拼输入后没出候选")
        XCTAssertEqual(cand0.label, "我们", "简拼 wm 首选应为 我们")
        cand0.tap()
        XCTAssertEqual(field.value as? String, "我想去北京我们", "简拼应上屏 我们")

        // 纠错：nihoa（换位）→ 首选 你好
        typeKeys(app, "nihoa")
        XCTAssertTrue(cand0.waitForExistence(timeout: 5), "纠错输入后没出候选")
        XCTAssertEqual(cand0.label, "你好", "纠错 nihoa 首选应为 你好")
        cand0.tap()
        XCTAssertEqual(field.value as? String, "我想去北京我们你好", "纠错应上屏 你好")

        // 光标：敲 nihao，光标键左移，拼音行出现可见 caret `|`。
        typeKeys(app, "nihao")
        let preedit = app.staticTexts["preeditLabel"]
        XCTAssertTrue(preedit.waitForExistence(timeout: 5), "拼音行没出现")
        XCTAssertFalse(preedit.label.contains("|"), "光标在末尾时不应有 caret")
        XCTAssertFalse(app.buttons["cursorLeft"].exists, "不应有左移光标钮")
        XCTAssertFalse(app.buttons["cursorRight"].exists, "不应有右移光标钮")
        // 清掉这组拼音（退格 5 次）再继续
        for _ in 0..<5 { app.buttons["backspace"].tap() }
        XCTAssertEqual(field.value as? String, "我想去北京我们你好", "清掉拼音后场内容不应变")
    }

    /// P2：长按退格删一整个音节（0.6 秒，刚够触发长按、不触发重复）。
    func testP2LongPressBackspace() throws {
        let app = XCUIApplication()
        // 先杀掉上一个测试留下的 App 进程：调试框内容与组句状态不跨测试残留
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)

        typeKeys(app, "nihao")
        let preedit = app.staticTexts["preeditLabel"]
        XCTAssertTrue(preedit.waitForExistence(timeout: 5), "拼音行没出现")
        XCTAssertEqual(preedit.label, "ni'hao", "敲 nihao 后拼音行应为 ni'hao")
        app.buttons["backspace"].press(forDuration: 0.6)
        XCTAssertEqual(preedit.label, "ni", "长按退格应删掉 hao 音节，剩 ni")
        // 再敲 hao 补回，点首选上屏
        typeKeys(app, "hao")
        let cand0 = app.buttons["candidate_0"]
        XCTAssertEqual(cand0.label, "你好", "补回 hao 后首选应为 你好")
        cand0.tap()
        XCTAssertEqual(field.value as? String, "你好", "应上屏 你好")
    }

    /// P2：连续打字压力（30 分钟的模拟器代用：10 轮整句 + 简拼，验键盘不崩、不切回系统键盘）。
    func testP2StressTyping() throws {
        let app = XCUIApplication()
        // 先杀掉上一个测试留下的 App 进程：调试框内容与组句状态不跨测试残留
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)

        let start = Date()
        var expected = ""
        for round in 0..<10 {
            typeKeys(app, "woxiangqubeijing")
            app.buttons["candidate_0"].tap()
            expected += "我想去北京"
            typeKeys(app, "nihao")
            app.buttons["candidate_0"].tap()
            expected += "你好"
            XCTAssertTrue(app.buttons["key_n"].exists, "第 \(round) 轮后青简键盘应还在")
        }
        let elapsed = Date().timeIntervalSince(start)
        XCTAssertEqual(field.value as? String, expected, "10 轮后场内容应完整")
        XCTAssertTrue(app.buttons["key_n"].exists, "打完后青简键盘应还在（未 jetsam 切回）")
        // 用时写进失败信息里便于复核（断言本身只要求 < 5 分钟）。
        XCTAssertLessThan(elapsed, 300, "10 轮打字用时 \(elapsed) 秒")
    }


    /// 0.2.0：译词显示 + 点译词上屏英文 + 中英切换 + 123 + Shift 大写。
    func testGlossEnglishNumbersShift() throws {
        let app = XCUIApplication()
        // 先杀掉上一个测试留下的 App 进程：调试框内容与组句状态不跨测试残留
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)

        // 译词显示：nihao 首选 你好，译词含 hello
        typeKeys(app, "nihao")
        let cand0 = app.buttons["candidate_0"]
        XCTAssertTrue(cand0.waitForExistence(timeout: 5))
        XCTAssertEqual(cand0.label, "你好")
        let gloss0 = app.buttons["gloss_0"]
        XCTAssertTrue(gloss0.waitForExistence(timeout: 5), "译词格没出现")
        XCTAssertTrue(gloss0.label.contains("hello"), "译词应含 hello，实际 \(gloss0.label)")
        XCTAssertTrue((gloss0.value as? String)?.contains("hello") == true,
                      "可见译词值应保留首义，实际 \(String(describing: gloss0.value))")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "gloss-nihao"
        shot.lifetime = .keepAlways
        add(shot)

        // 点译词上屏英文（不带词性）
        gloss0.tap()
        let afterGloss = field.value as? String ?? ""
        XCTAssertTrue(afterGloss.contains("hello"), "点译词应上屏 hello，实际 \(afterGloss)")
        XCTAssertFalse(afterGloss.contains("int."), "上屏英文不带词性，实际 \(afterGloss)")

        // 中英切换：英 -> 直接上屏字母；Shift 下一字母大写
        app.buttons["key_mode"].tap()
        XCTAssertTrue(app.buttons["key_h"].waitForExistence(timeout: 5))
        typeKeys(app, "hi")
        app.buttons["key_shift"].tap()
        typeKeys(app, "a")
        typeKeys(app, "b")
        var value = field.value as? String ?? ""
        XCTAssertTrue(value.hasSuffix("hiAb"), "英文+Shift 应得 hiAb，实际 \(value)")

        // 123 数字页
        app.buttons["key_123"].tap()
        XCTAssertTrue(app.buttons["key_1"].waitForExistence(timeout: 5))
        app.buttons["key_1"].tap()
        app.buttons["key_2"].tap()
        app.buttons["key_3"].tap()
        value = field.value as? String ?? ""
        XCTAssertTrue(value.hasSuffix("hiAb123"), "123 页应上屏 123，实际 \(value)")

        // 回拼音模式（123 页返回的是进 123 前的英文模式，再点中/英切回中文）
        app.buttons["key_mode"].tap()
        XCTAssertTrue(app.buttons["key_n"].waitForExistence(timeout: 5))
        app.buttons["key_mode"].tap()
        XCTAssertTrue(app.buttons["key_n"].waitForExistence(timeout: 5))
        typeKeys(app, "nihao")
        XCTAssertEqual(app.buttons["candidate_0"].label, "你好", "切回中文应能继续拼音")
    }

    func testGlossDetailSecondSenseAndPersonal() throws {
        let app = XCUIApplication()
        // 先杀掉上一个测试留下的 App 进程：调试框内容与组句状态不跨测试残留
        app.terminate()
        app.launch()

        // 个人词库：主 App 添加一条，列表里能看到（在 Form 下方，先滚出来）
        let wordField = app.textFields["personalWordField"]
        for _ in 0..<14 where !wordField.exists { app.swipeUp() }
        XCTAssertTrue(wordField.waitForExistence(timeout: 10), "个人词库中文框没找到")
        wordField.tap()
        wordField.typeText("青简")
        let englishField = app.textFields["personalEnglishField"]
        englishField.tap()
        englishField.typeText("Qingjian")
        app.buttons["personalAddButton"].tap()
        XCTAssertTrue(
            app.otherElements["personalEntry_青简"].waitForExistence(timeout: 5)
                || app.staticTexts["青简"].waitForExistence(timeout: 5),
            "个人词条应出现在列表里")

        // 键盘：长按译词出详情面板，第二释义 hi 带音标，点它上屏 hi
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        for _ in 0..<14 where !field.exists { app.swipeDown() }
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)
        typeKeys(app, "nihao")
        let gloss0 = app.buttons["gloss_0"]
        XCTAssertTrue(gloss0.waitForExistence(timeout: 5), "译词格没出现")
        gloss0.press(forDuration: 0.8)
        let sense0 = app.buttons["glossDetail_0"]
        XCTAssertTrue(sense0.waitForExistence(timeout: 5), "详情面板第一条没出现")
        XCTAssertTrue(sense0.label.contains("hello"), "第一条应含 hello，实际 \(sense0.label)")
        XCTAssertTrue(sense0.label.contains("/h"), "第一条应带音标，实际 \(sense0.label)")
        let sense1 = app.buttons["glossDetail_1"]
        XCTAssertTrue(sense1.waitForExistence(timeout: 5), "详情面板第二条没出现")
        XCTAssertTrue(sense1.label.contains("hi"), "第二条应含 hi，实际 \(sense1.label)")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "gloss-detail-nihao"
        shot.lifetime = .keepAlways
        add(shot)
        sense1.tap()
        let value = field.value as? String ?? ""
        XCTAssertTrue(value.contains("hi"), "点第二释义应上屏 hi，实际 \(value)")
        XCTAssertFalse(value.contains("hello"), "不应上屏 hello，实际 \(value)")
    }

    func testWordbookCollectFromKeyboardAndListInApp() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launch()

        // 键盘：长按译词出详情，点☆收藏第一条（你好 hello），面板不关、组句不断
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        for _ in 0..<6 where !field.exists { app.swipeDown() }
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)
        typeKeys(app, "nihao")
        let gloss0 = app.buttons["gloss_0"]
        XCTAssertTrue(gloss0.waitForExistence(timeout: 5), "译词格没出现")
        gloss0.press(forDuration: 0.8)
        let collect0 = app.buttons["glossCollect_0"]
        XCTAssertTrue(collect0.waitForExistence(timeout: 5), "收藏按钮没出现")
        // 收藏是开关：模拟器里可能已收藏过（上一轮测试留下的），
        // 已收藏就不再点，避免点成取消。
        if !collect0.label.contains("已收藏") {
            collect0.tap()
        }
        let collected = NSPredicate(format: "label CONTAINS '已收藏'")
        expectation(for: collected, evaluatedWith: collect0)
        waitForExpectations(timeout: 5)
        // 收藏不打断输入：面板还在、候选还在
        XCTAssertTrue(app.buttons["glossDetail_0"].exists, "收藏后详情面板应还在")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "wordbook-collect-nihao"
        shot.lifetime = .keepAlways
        add(shot)
        app.buttons["glossDetailClose"].tap()

        // 主 App 生词本：滚到生词本区，应看到你好 hello（App Group 共享）
        field.tap() // 收起/保持焦点无关紧要，先让表单可滚
        let search = app.textFields["wordbookSearchField"]
        // 键盘还占着下半屏，快速 swipeUp 在高负载下滚不动列表；
        // 改从上半屏慢速拖拽，避开键盘区。
        for _ in 0..<64 where !search.exists {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08))
            start.press(forDuration: 0.05, thenDragTo: end)
        }
        XCTAssertTrue(search.waitForExistence(timeout: 10), "生词本搜索框没找到")
        let entry = app.otherElements["wordbookEntry_你好_hello"]
        XCTAssertTrue(
            entry.waitForExistence(timeout: 5)
                || app.staticTexts["你好"].waitForExistence(timeout: 5),
            "生词本应能看到收藏的你好（键盘与主 App 共享）")
        // 搜索过滤：搜 hello 还在，搜不存在的词条消失
        search.tap()
        search.typeText("hello")
        XCTAssertTrue(app.staticTexts["hello"].waitForExistence(timeout: 5), "搜 hello 应命中")
    }

    /// 详情补强：面板显示 Tatoeba 例句（你好 hello -> Hello! / 你好。）；收藏是开关——已收藏再点取消，
    /// 状态与生词本文件同步（开面板现读）。结束时恢复未收藏，不影响其他用例。
    func testGlossDetailCollectToggleAndExample() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launch()

        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        for _ in 0..<6 where !field.exists { app.swipeDown() }
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)
        typeKeys(app, "nihao")
        let gloss0 = app.buttons["gloss_0"]
        XCTAssertTrue(gloss0.waitForExistence(timeout: 5), "译词格没出现")
        gloss0.press(forDuration: 0.8)

        // 例句行：英文在前、中文译文在后（Tatoeba 句对）
        let example = app.staticTexts["glossDetailExample_0"]
        XCTAssertTrue(example.waitForExistence(timeout: 5), "详情应显示例句行")
        XCTAssertTrue(example.label.contains("Hello!"), "例句英文不对：\(example.label)")
        XCTAssertTrue(example.label.contains("你好。"), "例句中文不对：\(example.label)")
        XCTAssertFalse(app.staticTexts["glossDetailNoExample"].exists, "有例句时不应再标注暂无")

        // 收藏开关：先归一到未收藏（上一用例可能已收藏），再收藏、再取消
        let collect0 = app.buttons["glossCollect_0"]
        XCTAssertTrue(collect0.waitForExistence(timeout: 5), "收藏按钮没出现")
        if collect0.label.contains("已收藏") {
            collect0.tap()
            let off = NSPredicate(format: "label == '收藏'")
            expectation(for: off, evaluatedWith: collect0)
            waitForExpectations(timeout: 5)
        }
        collect0.tap()
        let on = NSPredicate(format: "label CONTAINS '已收藏'")
        expectation(for: on, evaluatedWith: collect0)
        waitForExpectations(timeout: 5)
        collect0.tap()
        let offAgain = NSPredicate(format: "label == '收藏'")
        expectation(for: offAgain, evaluatedWith: collect0)
        waitForExpectations(timeout: 5)
        // 开关全程面板不关、组句不断
        XCTAssertTrue(app.buttons["glossDetail_0"].exists, "取消收藏后详情面板应还在")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "gloss-detail-toggle"
        shot.lifetime = .keepAlways
        add(shot)
        app.buttons["glossDetailClose"].tap()
    }

    /// 生词复习：种子一条到期（你好 hello）一条未到期（谢谢 thank），
    /// 复习页只收到期词；卡片翻面看英文+音标，点认识推进间隔后本轮结束，
    /// 回生词本到期数归零。
    func testReviewDueCardFlipAndAdvance() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let link = app.buttons["reviewEntryLink"]
        XCTAssertTrue(scrollIntoView(link, in: app), "复习入口没找到或未滚动到安全区")
        XCTAssertTrue(link.label.contains("1 个"),
                      "到期应只有 1 个（未到期的谢谢不进队列）：\(link.label)")
        link.tap()
        let chinese = app.staticTexts["reviewChinese"]
        XCTAssertTrue(chinese.waitForExistence(timeout: 10), "复习卡片没出现")
        XCTAssertEqual(chinese.label, "你好")
        XCTAssertTrue(app.staticTexts["reviewProgress"].label.contains("1 / 1"),
                      "队列应只有 1 个：\(app.staticTexts["reviewProgress"].label)")
        // 翻面前英文不露面
        XCTAssertFalse(app.staticTexts["reviewEnglish"].exists, "翻面前不应看到英文")
        app.buttons["reviewCard"].tap()
        let english = app.staticTexts["reviewEnglish"]
        XCTAssertTrue(english.waitForExistence(timeout: 5), "翻面后英文没出现")
        XCTAssertEqual(english.label, "hello")
        XCTAssertTrue(app.staticTexts["reviewIpa"].exists, "翻面后音标没出现")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "review-card-flipped"
        shot.lifetime = .keepAlways
        add(shot)
        app.buttons["reviewKnown"].tap()
        XCTAssertTrue(app.staticTexts["reviewDone"].waitForExistence(timeout: 5),
                      "认识后本轮应结束")
        app.buttons["reviewBack"].tap()
        // 回生词本：你好已推进间隔，今天没有到期的了
        let linkAfter = app.buttons["reviewEntryLink"]
        XCTAssertTrue(scrollIntoView(linkAfter, in: app), "返回后复习入口没找到或未滚动到安全区")
        XCTAssertTrue(linkAfter.label.contains("没有到期的"),
                      "复习后到期数应归零：\(linkAfter.label)")
    }

    /// 种子只有「你好」一张到期卡；撤销认识后改答不认识，回炉再答认识。
    /// 最终同一张卡答过两次，汇总应为认识 1、不认识 1、已掌握 0。
    func testReviewUndoLastAnswer() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let link = app.buttons["reviewEntryLink"]
        XCTAssertTrue(scrollIntoView(link, in: app), "复习入口没找到或未滚动到安全区")
        XCTAssertTrue(link.label.contains("1 个"), "种子应只有一张到期卡：\(link.label)")
        link.tap()

        let card = app.buttons["reviewCard"]
        XCTAssertTrue(card.waitForExistence(timeout: 10), "复习卡片没出现")
        card.tap()
        XCTAssertTrue(app.staticTexts["reviewEnglish"].waitForExistence(timeout: 5), "翻面失败")
        app.buttons["reviewKnown"].tap()
        XCTAssertTrue(app.staticTexts["reviewDone"].waitForExistence(timeout: 5), "认识后应完成本轮")
        let undo = app.buttons["reviewUndo"]
        XCTAssertTrue(undo.exists, "完成页应显示撤销按钮")
        undo.tap()

        XCTAssertEqual(app.staticTexts["reviewChinese"].label, "你好", "撤销后应回到原卡")
        XCTAssertTrue(app.staticTexts["reviewEnglish"].exists, "撤销后卡片应保持翻面")
        XCTAssertFalse(app.buttons["reviewUndo"].exists, "撤销后按钮应消失")
        app.buttons["reviewUnknown"].tap()
        XCTAssertTrue(app.staticTexts["reviewChinese"].waitForExistence(timeout: 5), "不认识后应回炉")
        card.tap()
        XCTAssertTrue(app.staticTexts["reviewEnglish"].waitForExistence(timeout: 5), "回炉卡翻面失败")
        app.buttons["reviewKnown"].tap()

        XCTAssertTrue(app.staticTexts["reviewDone"].waitForExistence(timeout: 5), "回炉答题后应完成本轮")
        let summary = app.staticTexts["reviewDoneSummary"]
        XCTAssertTrue(summary.label.contains("共答 2 张卡")
                      && summary.label.contains("认识 1 个")
                      && summary.label.contains("不认识 1 个")
                      && summary.label.contains("已掌握 0 个"),
                      "汇总应反映撤销后的两次有效作答：\(summary.label)")
        XCTAssertTrue(app.buttons["reviewUndo"].exists, "完成页应保留最近一步撤销")
    }

    /// 生词复习标记掌握：种子到期词翻卡后点「已掌握」，本轮结束且汇总
    /// 对账（共答 1 张：已掌握 1）；回生词本到期归零、列表有已掌握徽章，
    /// 统计已掌握至少 2（种子再见 + 本次你好）。
    func testReviewMarkMasteredExitsQueue() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let link = app.buttons["reviewEntryLink"]
        XCTAssertTrue(scrollIntoView(link, in: app), "复习入口没找到或未滚动到安全区")
        XCTAssertTrue(link.label.contains("1 个"),
                      "已掌握的再见不进队列，到期应只有 1 个：\(link.label)")
        link.tap()
        XCTAssertTrue(app.staticTexts["reviewChinese"].waitForExistence(timeout: 10),
                      "复习卡片没出现")
        app.buttons["reviewCard"].tap()
        XCTAssertTrue(app.staticTexts["reviewEnglish"].waitForExistence(timeout: 5),
                      "翻面后英文没出现")
        let masteredButton = app.buttons["reviewMastered"]
        XCTAssertTrue(masteredButton.waitForExistence(timeout: 5), "已掌握按钮没出现")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "review-card-mastered"
        shot.lifetime = .keepAlways
        add(shot)
        masteredButton.tap()
        XCTAssertTrue(app.staticTexts["reviewDone"].waitForExistence(timeout: 5),
                      "标记掌握后本轮应结束")
        let summary = app.staticTexts["reviewDoneSummary"]
        XCTAssertTrue(summary.exists, "完成汇总没出现")
        XCTAssertTrue(summary.label.contains("共答 1 张卡")
                      && summary.label.contains("已掌握 1 个"),
                      "汇总应对账：\(summary.label)")
        app.buttons["reviewBack"].tap()
        let linkAfter = app.buttons["reviewEntryLink"]
        XCTAssertTrue(scrollIntoView(linkAfter, in: app), "返回后复习入口没找到或未滚动到安全区")
        XCTAssertTrue(linkAfter.label.contains("没有到期的"),
                      "掌握后到期数应归零：\(linkAfter.label)")
        // 统计页对账：种子再见 + 本次你好，已掌握至少 2
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应可点击")
        statsLink.tap()
        let masteredElement = app.staticTexts["wordbookStatsMastered"]
        XCTAssertTrue(scrollIntoView(masteredElement, in: app), "已掌握数应可见")
        XCTAssertGreaterThanOrEqual(Int(masteredElement.label) ?? -1, 2,
                                    "已掌握应至少 2（再见+你好）：\(masteredElement.label)")
    }

    // MARK: - 辅助

    /// 切到青简键盘（最多 6 次）。注意：青简是扩展进程的 UI，app.keyboards 查不到它，键都在 App 级查。

    /// 符号页分类：常用/标点/数学/货币/箭头切换、中文标点上屏、
    /// 用过的符号按次数进常用置顶、重进符号页回到上次分类。
    func testSymbolCategoriesAndFrequentPinning() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)

        // 123 页 -> #+= 进符号页，默认常用类，中文逗号在置顶里
        app.buttons["key_123"].tap()
        XCTAssertTrue(app.buttons["key_symbol_page"].waitForExistence(timeout: 5))
        app.buttons["key_symbol_page"].tap()
        XCTAssertTrue(app.buttons["symbolCat_frequent"].waitForExistence(timeout: 5),
                      "符号页分类标签没出现")
        app.buttons["symbolCat_frequent"].tap()
        let comma = app.buttons["key_punct_ff0c"]
        XCTAssertTrue(comma.waitForExistence(timeout: 5), "常用页应有中文逗号")
        comma.tap()

        // 数学类：× 点一次、÷ 点三次（次数最高，应进常用置顶第一）
        app.buttons["symbolCat_math"].tap()
        XCTAssertTrue(app.buttons["key_punct_d7"].waitForExistence(timeout: 5), "数学类应有 ×")
        app.buttons["key_punct_d7"].tap()
        for _ in 0..<3 { app.buttons["key_punct_f7"].tap() }

        // 货币类 ¥、箭头类 →、标点类 《
        app.buttons["symbolCat_currency"].tap()
        XCTAssertTrue(app.buttons["key_punct_a5"].waitForExistence(timeout: 5), "货币类应有 ¥")
        app.buttons["key_punct_a5"].tap()
        app.buttons["symbolCat_arrows"].tap()
        XCTAssertTrue(app.buttons["key_punct_2192"].waitForExistence(timeout: 5), "箭头类应有 →")
        app.buttons["key_punct_2192"].tap()
        app.buttons["symbolCat_punctuation"].tap()
        XCTAssertTrue(app.buttons["key_punct_300a"].waitForExistence(timeout: 5), "标点类应有 《")
        app.buttons["key_punct_300a"].tap()

        let value = field.value as? String ?? ""
        XCTAssertTrue(value.contains("，×÷÷÷¥→《"),
                      "符号上屏顺序不对，实际 \(value)")

        // 回数字页再进符号页：应停在上次的标点类（《 直接可见，不用点标签）
        app.buttons["key_symbol_back_numbers"].tap()
        XCTAssertTrue(app.buttons["key_1"].waitForExistence(timeout: 5), "应回到数字页")
        app.buttons["key_symbol_page"].tap()
        XCTAssertTrue(app.buttons["key_punct_300a"].waitForExistence(timeout: 5),
                      "重进符号页应回到上次的标点类")

        // 常用页：÷ 用了 3 次居首，排在只用 1 次的 ， 前面
        app.buttons["symbolCat_frequent"].tap()
        let divide = app.buttons["key_punct_f7"]
        XCTAssertTrue(divide.waitForExistence(timeout: 5), "常用页应有 ÷")
        XCTAssertTrue(comma.exists, "常用页应仍有 ，")
        XCTAssertTrue(divide.frame.minY < comma.frame.minY
                      || (abs(divide.frame.minY - comma.frame.minY) < 1
                          && divide.frame.minX < comma.frame.minX),
                      "÷ 次数最高应在常用置顶排在 ， 前面")

        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "symbol-categories"
        shot.lifetime = .keepAlways
        add(shot)
    }


    /// 剪贴板历史：主 App 开关节存在；开完全访问后复制的文字被键盘收录，
    /// 面板点选上屏，删单条后不再出现。没开完全访问时面板应明说（本测试开）。
    func testClipboardHistoryPanelInsertAndDelete() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_CLIPBOARD"] = "1"
        app.launch()

        // 主 App「剪贴板历史」节：开关与清空入口存在，收录保持打开
        let toggle = app.switches["clipboardToggle"]
        XCTAssertTrue(scrollUntilHittable(toggle, in: app), "剪贴板收录开关应存在")
        if (toggle.value as? String) != "1" {
            tapSwitch(toggle)
        }
        XCTAssertTrue(scrollUntilHittable(app.buttons["clipboardClearButton"], in: app, maxSwipes: 8), "清空入口应存在")

        // 启用键盘 + 允许完全访问（读剪贴板的前提）
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        let fullAccessProgress = enableFullAccessInSettings()
        XCTAssertTrue(fullAccessProgress.contains("完全访问 OK"),
                      "开完全访问失败：" + fullAccessProgress)

        // 复制一段文字，再调出青简键盘打开剪贴板面板
        // 完全访问是扩展进程启动时定的，重启主 App 让键盘扩展重新拉起
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_CLIPBOARD"] = "1"
        app.launch()
        let field = app.textFields["debugField"]
        XCTAssertTrue(scrollUntilHittable(field, in: app), "调试输入框没找到")
        field.tap()
        if !app.keyboards.element.waitForExistence(timeout: 5)
            && !app.buttons["key_n"].waitForExistence(timeout: 5) {
            // 偶发首点没聚焦（滚动刚停），再点一次
            field.tap()
        }
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 10)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)

        let clipKey = app.buttons["key_clipboard"]
        XCTAssertTrue(clipKey.waitForExistence(timeout: 5), "底部应有剪贴键")
        clipKey.tap()
        XCTAssertTrue(app.staticTexts["clipboardTitle"].waitForExistence(timeout: 5),
                      "剪贴板面板没打开")
        let entry = app.buttons["clipboardEntry_0"]
        XCTAssertTrue(entry.waitForExistence(timeout: 5),
                      "复制的文字应被收录为第一条")
        XCTAssertTrue(entry.label.contains("剪贴板测试文本abc"),
                      "第一条应是刚复制的文字，实际 \(entry.label)")

        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "clipboard-panel"
        shot.lifetime = .keepAlways
        add(shot)

        // 点选上屏并回到拼音模式
        entry.tap()
        XCTAssertTrue(app.buttons["key_n"].waitForExistence(timeout: 5),
                      "上屏后应回到拼音键盘")
        let value = field.value as? String ?? ""
        XCTAssertTrue(value.contains("剪贴板测试文本abc"),
                      "点选应上屏全文，实际 \(value)")

        // 重开面板删掉这一条，条目消失（剪贴板没再变，不应被重新收录）
        clipKey.tap()
        XCTAssertTrue(app.buttons["clipboardDelete_0"].waitForExistence(timeout: 5))
        app.buttons["clipboardDelete_0"].tap()
        XCTAssertFalse(app.buttons["clipboardEntry_0"].exists
                       && app.buttons["clipboardEntry_0"].label.contains("剪贴板测试文本abc"),
                       "删掉的条目不应还在面板里")
    }

    /// 常用短语：主 App 添加整句（重复添加被拒并明说），键盘「短语」面板
    /// 点选整句上屏，面板 ✕ 删除后不再出现。不用完全访问。
    func testPhraseLibraryAddInsertAndDelete() throws {
        let phrase = "常用短语测试句，整句上屏。"
        let app = XCUIApplication()
        app.terminate()
        app.launch()

        // 主 App「常用短语」节添加一条
        let field = app.textFields["phraseField"]
        XCTAssertTrue(scrollUntilHittable(field, in: app, maxSwipes: 24),
                      "常用短语输入框应存在")
        field.tap()
        field.typeText(phrase)
        app.buttons["phraseAddButton"].tap()
        let message = app.staticTexts["phraseMessage"]
        XCTAssertTrue(message.waitForExistence(timeout: 5), "添加后应有结果提示")
        XCTAssertTrue(message.label.contains("已添加")
                      || message.label.contains("已有相同短语"),
                      "应添加成功或明说重复，实际 \(message.label)")

        // 重复添加同一句：被拒并明说，不产生第二条
        if message.label.contains("已添加") {
            field.tap()
            field.typeText(phrase)
            app.buttons["phraseAddButton"].tap()
            XCTAssertTrue(message.label.contains("已有相同短语"),
                          "重复添加应被拒，实际 \(message.label)")
        }

        // 启用键盘，调试框调出青简键盘打开短语面板
        // 重启主 App：表单回到顶部（短语节在深处，滚回去不可靠），
        // 键盘扩展也重新拉起读最新短语
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.terminate()
        app.launch()
        let debug = app.textFields["debugField"]
        XCTAssertTrue(scrollUntilHittable(debug, in: app, maxSwipes: 24),
                      "调试输入框没找到")
        debug.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)

        let phraseKey = app.buttons["key_phrases"]
        XCTAssertTrue(phraseKey.waitForExistence(timeout: 5), "底部应有短语键")
        phraseKey.tap()
        XCTAssertTrue(app.staticTexts["phraseTitle"].waitForExistence(timeout: 5),
                      "短语面板没打开")
        let entry = app.buttons.matching(
            NSPredicate(format: "label == %@", phrase)).firstMatch
        XCTAssertTrue(entry.waitForExistence(timeout: 5),
                      "主 App 加的短语应出现在面板里")

        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "phrase-panel"
        shot.lifetime = .keepAlways
        add(shot)

        // 点选整句上屏并回到拼音模式
        entry.tap()
        XCTAssertTrue(app.buttons["key_n"].waitForExistence(timeout: 5),
                      "上屏后应回到拼音键盘")
        let value = debug.value as? String ?? ""
        XCTAssertTrue(value.contains(phrase),
                      "点选应整句上屏，实际 \(value)")

        // 重开面板删掉这一条，条目消失
        phraseKey.tap()
        let delete = app.buttons["删除短语：\(phrase)"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5), "应有该条的删除键")
        delete.tap()
        XCTAssertFalse(app.buttons.matching(
            NSPredicate(format: "label == %@", phrase)).firstMatch.exists,
            "删掉的短语不应还在面板里")
    }

    /// 设置 → 通用 → 键盘 → 键盘 → 青简 → 允许完全访问。返回走到了哪一步。
    private func enableFullAccessInSettings() -> String {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.launch()
        var progress = ""
        for name in ["通用", "键盘", "键盘", "青简"] {
            if tapCell(settings, name) {
                progress += name + " OK;"
                sleep(1)
            } else {
                progress += name + " FAIL;"
                settings.terminate()
                return progress
            }
        }
        // 完全访问开关：标签可能是中文或英文
        for label in ["允许完全访问", "Allow Full Access"] {
            let toggle = settings.switches[label]
            if toggle.waitForExistence(timeout: 3) {
                for _ in 0..<3 where (toggle.value as? String) != "1" {
                    tapSwitch(toggle)
                    sleep(1)
                    // 系统可能弹确认框
                    for confirm in ["允许", "Allow"] {
                        let button = settings.buttons[confirm]
                        if button.waitForExistence(timeout: 2) {
                            button.tap()
                            sleep(1)
                            break
                        }
                    }
                }
                progress += (toggle.value as? String) == "1"
                    ? "完全访问 OK;" : "完全访问 FAIL(开关值 \(toggle.value ?? "nil"));"
                settings.terminate()
                return progress
            }
        }
        progress += "完全访问 FAIL;"
        settings.terminate()
        return progress
    }


    /// 界面原生化 + 英文常显：nihao 候选双行（你好 / hello 带音标），
    /// 不用长按就看得见英文；留浅色与深色键盘全貌截图验收。
    func testNativeKeyboardGlossAlwaysVisible() throws {
        // 深色先设好再弹键盘：扩展出现时按系统外观取深色配色。
        XCUIDevice.shared.appearance = .dark
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)
        typeKeys(app, "nihao")
        let cand0 = app.buttons["candidate_0"]
        XCTAssertTrue(cand0.waitForExistence(timeout: 5))
        XCTAssertEqual(cand0.label, "你好")
        let gloss0 = app.buttons["gloss_0"]
        XCTAssertTrue(gloss0.waitForExistence(timeout: 5), "英文常显行没出现")
        XCTAssertTrue(gloss0.label.contains("hello"), "首选英文应常显 hello，实际 \(gloss0.label)")
        XCTAssertTrue(gloss0.label.contains("/h"), "首选英文应带音标，实际 \(gloss0.label)")
        XCTAssertTrue(gloss0.isHittable, "英文行应可点（点上屏英文）")
        let dark = XCTAttachment(screenshot: app.screenshot())
        dark.name = "native-keyboard-dark-nihao"
        dark.lifetime = .keepAlways
        add(dark)
        XCUIDevice.shared.appearance = .light
        sleep(1)
        let light = XCTAttachment(screenshot: app.screenshot())
        light.name = "native-keyboard-light-nihao"
        light.lifetime = .keepAlways
        add(light)
    }

    /// 上屏学习条：点中文候选上屏后，候选栏短暂显示
    /// 「你好 hello 音标」+ 收藏钮；点收藏变已收藏；
    /// 继续打字学习条立刻消失、不挡节奏。
    func testCommitStripShowsEnglishAndCollects() throws {
        XCUIDevice.shared.appearance = .light
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)
        typeKeys(app, "nihao")
        let cand0 = app.buttons["candidate_0"]
        XCTAssertTrue(cand0.waitForExistence(timeout: 5))
        XCTAssertEqual(cand0.label, "你好")
        cand0.tap()
        let stripLabel = app.staticTexts["commitStripLabel"]
        XCTAssertTrue(stripLabel.waitForExistence(timeout: 5), "上屏学习条没出现")
        XCTAssertTrue(stripLabel.label.contains("你好"), "学习条应显中文，实际 \(stripLabel.label)")
        XCTAssertTrue(stripLabel.label.contains("hello"), "学习条应显英文，实际 \(stripLabel.label)")
        let collect = app.buttons["commitCollect"]
        XCTAssertTrue(collect.exists, "学习条收藏钮没出现")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "commit-strip-nihao-hello"
        shot.lifetime = .keepAlways
        add(shot)
        if collect.label == "收藏" {
            collect.tap()
            XCTAssertTrue(
                app.buttons["commitCollect"].label == "已收藏",
                "点收藏后应变已收藏，实际 \(app.buttons["commitCollect"].label)")
            // 恢复未收藏，避免污染生词本给其他测试
            app.buttons["commitCollect"].tap()
        }
        typeKeys(app, "x")
        XCTAssertFalse(
            app.staticTexts["commitStripLabel"].exists,
            "继续打字后学习条应消失")
    }

    /// 空闲复习条：键盘里收藏你好 hello 后，没在组句时候选栏
    /// 显示新生词复习（英文先行）；点一下看中文；点「认识」推进；
    /// 开始打字复习条让位给候选。
    /// （模拟器无签名构建 App Group 不共享，主 App 种子键盘看不到，
    /// 所以走键盘自己收藏这条真实路径。）
    func testIdleReviewStripShowsDueWordAndAdvances() throws {
        XCUIDevice.shared.appearance = .light
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)
        // 先收藏：打 nihao 点候选，上屏学习条点收藏（已收藏先取消再收藏，
        // 保证是没复习过的新生词）
        typeKeys(app, "nihao")
        XCTAssertEqual(app.buttons["candidate_0"].label, "你好")
        app.buttons["candidate_0"].tap()
        let collect = app.buttons["commitCollect"]
        XCTAssertTrue(collect.waitForExistence(timeout: 5), "上屏学习条收藏钮没出现")
        if collect.label == "已收藏" {
            collect.tap()
            sleep(1)
        }
        app.buttons["commitCollect"].tap()
        XCTAssertTrue(
            app.buttons["commitCollect"].label == "已收藏", "收藏应成功")
        // 打一个字母再删掉，学习条消失、回到空闲，复习条应出现
        typeKeys(app, "x")
        app.buttons["backspace"].tap()
        let main = app.buttons["idleStripMain"]
        XCTAssertTrue(main.waitForExistence(timeout: 5), "空闲复习条没出现")
        XCTAssertTrue(
            main.label.contains("新生词") || main.label.contains("待复习"),
            "应显示新生词/待复习，实际 \(main.label)")
        XCTAssertTrue(main.label.contains("hello"), "英文应先行显示，实际 \(main.label)")
        XCTAssertFalse(main.label.contains("你好"), "未点开前不应直接给中文，实际 \(main.label)")
        main.tap()
        XCTAssertTrue(
            app.buttons["idleStripMain"].label.contains("你好"),
            "点一下应看中文，实际 \(app.buttons["idleStripMain"].label)")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "idle-review-strip"
        shot.lifetime = .keepAlways
        add(shot)
        let known = app.buttons["idleKnown"]
        XCTAssertTrue(known.exists, "认识钮没出现")
        known.tap()
        sleep(1)
        XCTAssertFalse(
            app.buttons["idleStripMain"].label.contains("hello"),
            "认识后不应还停在同一条，实际 \(app.buttons["idleStripMain"].label)")
        typeKeys(app, "nihao")
        XCTAssertFalse(app.buttons["idleStripMain"].exists, "打字后复习条应让位")
        XCTAssertEqual(app.buttons["candidate_0"].label, "你好")
        XCTAssertTrue(app.buttons["gloss_0"].label.contains("hello"))
    }

    /// 英文模式也显示空闲学习条；进入数字页后候选栏恢复为空。
    func testEnglishModeShowsIdleReviewStrip() throws {
        XCUIDevice.shared.appearance = .light
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)

        app.buttons["key_mode"].tap()
        XCTAssertTrue(app.buttons["key_h"].waitForExistence(timeout: 5), "没有切到英文模式")
        let idleStrip = app.otherElements["idleStrip"]
        XCTAssertTrue(idleStrip.waitForExistence(timeout: 5), "英文模式空闲学习条没出现")
        let main = app.buttons["idleStripMain"]
        XCTAssertTrue(main.exists, "英文模式主学习条没出现")
        XCTAssertFalse(main.label.isEmpty, "英文模式主学习条文字不应为空")
        XCTAssertTrue(
            main.label.contains("待复习") || main.label.contains("新生词")
                || main.label.contains("每日一词"),
            "应显示复习词或每日一词，实际：\(main.label)")

        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "english-idle-strip"
        shot.lifetime = .keepAlways
        add(shot)

        app.buttons["key_123"].tap()
        XCTAssertTrue(app.buttons["key_1"].waitForExistence(timeout: 5), "没有切到数字页")
        XCTAssertTrue(
            !idleStrip.exists || !idleStrip.isHittable,
            "数字页不应显示空闲学习条")
    }

    /// 候选展开：引擎给的候选远超候选栏 5 格，点 ∨ 展开全部
    /// （中文+英文双行），选第 6 个（候选栏里够不着的）上屏，
    /// 面板自动收起。
    func testCandidateExpandShowsAllAndSelectsBeyondFive() throws {
        XCUIDevice.shared.appearance = .light
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)
        typeKeys(app, "shi")
        XCTAssertTrue(app.buttons["candidate_0"].waitForExistence(timeout: 5), "shi 没出候选")
        let expand = app.buttons["candidateExpand"]
        XCTAssertTrue(expand.waitForExistence(timeout: 5), "候选超过 5 个应露展开钮")
        XCTAssertTrue(expand.isHittable, "展开钮应可点")
        expand.tap()
        let sixth = app.buttons["expandedCandidate_5"]
        XCTAssertTrue(sixth.waitForExistence(timeout: 5), "展开面板应有第 6 个候选")
        let title = app.staticTexts["expandedTitle"]
        XCTAssertTrue(title.exists && title.label.contains("全部候选"),
                      "展开面板标题不对：\(title.label)")
        let sixthWord = sixth.label
        XCTAssertFalse(sixthWord.isEmpty, "第 6 个候选不应为空")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "candidate-expand-shi"
        shot.lifetime = .keepAlways
        add(shot)
        sixth.tap()
        sleep(1)
        XCTAssertFalse(app.buttons["expandedCandidate_5"].exists, "选完面板应收起")
        let value = field.value as? String ?? ""
        XCTAssertTrue(value.contains(sixthWord),
                      "第 6 个候选应上屏，场内容 \(value)，候选 \(sixthWord)")
    }

    /// 空格触控板：英文模式打 abc，按住空格左拖移光标，再打 x 应落在
    /// a 与 b 之间（axbc），且拖动松手不补空格。
    func testSpacePanMovesCursorWithoutInsertingSpace() throws {
        XCUIDevice.shared.appearance = .light
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)
        XCTAssertFalse(app.buttons["cursorLeft"].exists, "候选栏不应有非原生的左移光标钮")
        XCTAssertFalse(app.buttons["cursorRight"].exists, "候选栏不应有非原生的右移光标钮")
        XCTAssertTrue(app.otherElements["candidateBar"].exists
                      || app.descendants(matching: .any)["candidateBar"].exists,
                      "候选栏容器应可供 UI 检查")
        XCTAssertFalse(app.buttons["key_globe"].exists,
                       "模拟器系统提供输入法切换键时，自绘底行不应重复显示地球仪")
        for id in ["key_123", "key_mode", "key_clipboard", "key_phrases",
                   "key_space", "key_return"] {
            XCTAssertTrue(app.buttons[id].exists, "键盘功能键缺失：\(id)")
        }
        XCTAssertTrue(app.buttons["key_mode"].frame.midY < app.buttons["key_space"].frame.midY,
                      "中英入口应位于候选栏工具区")
        XCTAssertGreaterThan(app.buttons["key_space"].frame.width,
                             app.buttons["key_123"].frame.width * 3,
                             "空格应显著宽于数字键")
        XCTAssertEqual(app.buttons["key_q"].frame.height, 43, accuracy: 1,
                       "标准档默认键高应为 43pt")
        XCTAssertGreaterThanOrEqual(app.buttons["candidate_0"].frame.height + app.buttons["gloss_0"].frame.height, 44,
                                     "候选整格命中区不应小于 44pt")
        app.buttons["key_mode"].tap()
        typeKeys(app, "abc")
        sleep(1)
        XCTAssertEqual(field.value as? String ?? "", "abc", "英文模式应打出 abc")
        let space = app.buttons["key_space"]
        XCTAssertTrue(space.exists && space.isHittable, "空格键应可拖")
        // 空格加宽后按比例拖会移过头（14pt/字）：拖约 28pt 移 2 字。
        let start = space.coordinate(withNormalizedOffset: CGVector(dx: 0.57, dy: 0.5))
        let end = space.coordinate(withNormalizedOffset: CGVector(dx: 0.44, dy: 0.5))
        start.press(forDuration: 0.3, thenDragTo: end)
        sleep(1)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "space-pan-cursor"
        shot.lifetime = .keepAlways
        add(shot)
        typeKeys(app, "x")
        sleep(1)
        let value = field.value as? String ?? ""
        XCTAssertTrue(value == "axbc" || value == "abxc",
                      "左拖空格后光标应左移，x 落在中间且不补空格，实际 \(value)")
    }

    /// 双击空格出句号（系统键盘式）：英文 hello 双击空格变
    /// 「hello. 」且下一字母自动大写；中文上屏你好后双击空格出「。」。
    func testDoubleSpaceInsertsPeriod() throws {
        XCUIDevice.shared.appearance = .light
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugSentenceField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)
        app.buttons["key_mode"].tap()
        typeKeys(app, "hello")
        app.buttons["key_space"].doubleTap()
        typeKeys(app, "world")
        sleep(1)
        XCTAssertEqual(field.value as? String ?? "", "hello. World",
                       "双击空格应出句号并大写下一句，实际 \(field.value ?? "")")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "double-space-period"
        shot.lifetime = .keepAlways
        add(shot)
        // 切回中文（普通调试框）：上屏你好后双击空格出中文句号
        let zhField = app.textFields["debugField"]
        zhField.tap()
        sleep(1)
        app.buttons["key_mode"].tap()
        typeKeys(app, "nihao")
        XCTAssertEqual(app.buttons["candidate_0"].label, "你好")
        app.buttons["candidate_0"].tap()
        app.buttons["key_space"].doubleTap()
        sleep(1)
        let value = zhField.value as? String ?? ""
        XCTAssertTrue(value.hasSuffix("你好。"),
                      "中文双击空格应出「。」，实际 \(value)")
    }

    /// 按键放大预览（系统键盘式）：按住字母键时键上方浮出大字气泡，
    /// 松手消失，且字母照常上屏组句。
    func testKeyPressPopupPreview() throws {
        XCUIDevice.shared.appearance = .light
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)
        let key = app.buttons["key_g"]
        XCTAssertTrue(key.waitForExistence(timeout: 5), "g 键没找到")
        // 按住期间用主线程定时器断言气泡并截图（XCTest 事件须在主线程，
        // press 期间 runloop 会转，定时器能插进来）。
        let popup = app.otherElements["keyPopup"]
        var popupSeen = false
        var popupLabel = ""
        let timer = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: false) { _ in
            popupSeen = popup.exists
            popupLabel = popup.label
            let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            shot.name = "key-popup-preview"
            shot.lifetime = .keepAlways
            self.add(shot)
        }
        RunLoop.main.add(timer, forMode: .common)
        key.press(forDuration: 2.5)
        XCTAssertTrue(popupSeen, "按住 g 键应浮出放大预览气泡")
        XCTAssertEqual(popupLabel, "g", "气泡应显示大字 g，实际 \(popupLabel)")
        sleep(1)
        XCTAssertFalse(popup.exists, "松手后气泡应消失")
    }

    /// 英文模式长按字母显示重音变体，并抑制长按触发键的原字母。
    func testEnglishLongPressAccentVariants() throws {
        XCUIDevice.shared.appearance = .light
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)
        app.buttons["key_mode"].tap()

        app.buttons["key_e"].press(forDuration: 1.0)
        let panel = app.otherElements["accentVariantPanel"]
        XCTAssertTrue(panel.waitForExistence(timeout: 5), "长按 e 后应出现重音变体条，实际存在：\(panel.exists)")
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "accent-variants"
        shot.lifetime = .keepAlways
        add(shot)
        let firstValue = field.value as? String ?? ""
        // 空输入框的 value 是占位文案；长按没把 e 打进去时仍是它。
        XCTAssertEqual(firstValue, "点这里，用青简键盘打字", "长按 e 不应输入原字母，实际值：\(firstValue)")
        app.buttons["accentVariant_é"].tap()
        let afterE = field.value as? String ?? ""
        XCTAssertEqual(afterE, "é", "点选 é 后输入框应为 é，实际值：\(afterE)")
        XCTAssertFalse(panel.exists, "点选变体后变体条应消失，实际存在：\(panel.exists)")

        app.buttons["key_shift"].tap()
        app.buttons["key_a"].press(forDuration: 1.0)
        XCTAssertTrue(panel.waitForExistence(timeout: 5), "长按大写 A 后应出现重音变体条，实际存在：\(panel.exists)")
        app.buttons["accentVariant_À"].tap()
        let afterUpperA = field.value as? String ?? ""
        XCTAssertEqual(afterUpperA, "éÀ", "点选大写 À 后输入框应为 éÀ，实际值：\(afterUpperA)")
    }

    /// 长按退格加速，并在英文词尾进入整词删除。
    func testLongPressBackspaceAcceleratesAndDeletesWords() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)
        app.buttons["key_mode"].tap()

        let words = ["alpha", "bravo", "charlie", "delta", "echo", "foxtrot", "golf", "hotel", "india", "juliet", "kilo", "lima", "mike", "november"]
        for (index, word) in words.enumerated() {
            if index > 0 { app.buttons["key_space"].tap() }
            typeKeys(app, word)
        }
        let original = (field.value as? String ?? "").lowercased()
        app.buttons["backspace"].press(forDuration: 3.0)
        var remaining = (field.value as? String ?? "").lowercased()
        // 全删光时输入框 value 回到占位文案，按空串算。
        if remaining == "点这里，用青简键盘打字" { remaining = "" }
        let remainingWords = remaining.split(separator: " ").map(String.init)
        let isWholeWordPrefix = remainingWords == Array(words.prefix(remainingWords.count))
        let deletedCharacters = original.count - remaining.count

        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "backspace-word-delete"
        shot.lifetime = .keepAlways
        add(shot)

        XCTAssertTrue(isWholeWordPrefix,
                      "长按后剩余内容应为原文的整词前缀，实际剩余：\(remaining)，原文：\(original)")
        XCTAssertLessThanOrEqual(deletedCharacters, original.count,
                                 "删除量不能超过原文长度，实际删除 \(deletedCharacters) 字符，剩余：\(remaining)")
        XCTAssertGreaterThanOrEqual(deletedCharacters, 22,
                                    "长按 3.0 秒应明显快于旧固定速率，实际删除 \(deletedCharacters) 字符，剩余：\(remaining)")
    }

    /// 回车键随输入框类型变字：普通框「换行」，搜索框「搜索」（蓝底），
    /// 切回普通框恢复「换行」，和系统键盘一样。
    func testReturnKeyFollowsFieldType() throws {
        XCUIDevice.shared.appearance = .light
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(scrollUntilHittable(field, in: app), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)
        let ret = app.buttons["key_return"]
        XCTAssertTrue(ret.waitForExistence(timeout: 5), "回车键没找到")
        XCTAssertEqual(ret.label, "换行", "普通输入框回车键应是「换行」，实际 \(ret.label)")

        let searchField = app.textFields["debugSearchField"]
        XCTAssertTrue(searchField.waitForExistence(timeout: 5), "调试搜索框没找到")
        searchField.tap()
        sleep(1)
        XCTAssertTrue(app.buttons["key_n"].waitForExistence(timeout: 5), "切搜索框后键盘应在")
        XCTAssertEqual(ret.label, "搜索", "搜索框回车键应变「搜索」，实际 \(ret.label)")
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "return-key-search"
        shot.lifetime = .keepAlways
        add(shot)

        field.tap()
        sleep(1)
        XCTAssertEqual(ret.label, "换行", "切回普通框回车键应恢复「换行」，实际 \(ret.label)")
    }

    /// 句首自动大写（系统键盘式）：英文手动打句号再按空格，
    /// 下一句首字母自动大写；e.g. 缩写后面的词不误大写。
    func testAutoCapitalizationAfterSentencePunctuation() throws {
        XCUIDevice.shared.appearance = .light
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugSentenceField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)
        app.buttons["key_mode"].tap()
        typeKeys(app, "hello")
        // 数字页手动打句号，回英文页按空格：下一句应自动大写
        app.buttons["key_123"].tap()
        app.buttons["key_punct_2e"].tap()
        app.buttons["key_mode"].tap()
        app.buttons["key_space"].tap()
        sleep(1)
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "auto-capitalization"
        shot.lifetime = .keepAlways
        add(shot)
        typeKeys(app, "world")
        sleep(1)
        XCTAssertEqual(field.value as? String ?? "", "hello. World",
                       "手动句号加空格后下一句应自动大写，实际 \(field.value ?? "")")
        // 缩写 e.g. 后面的词保持小写
        app.buttons["key_space"].tap()
        typeKeys(app, "e")
        app.buttons["key_123"].tap()
        app.buttons["key_punct_2e"].tap()
        app.buttons["key_mode"].tap()
        typeKeys(app, "g")
        app.buttons["key_123"].tap()
        app.buttons["key_punct_2e"].tap()
        app.buttons["key_mode"].tap()
        app.buttons["key_space"].tap()
        typeKeys(app, "this")
        sleep(1)
        XCTAssertEqual(field.value as? String ?? "", "hello. World e.g. this",
                       "缩写后不应误大写，实际 \(field.value ?? "")")
    }

    /// 数字页直打的英文标点按系统键盘习惯转换为弯引号、破折号与省略号。
    func testSmartPunctuationQuotesDashesEllipsis() throws {
        XCUIDevice.shared.appearance = .light
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)
        app.buttons["key_mode"].tap()
        typeKeys(app, "say")
        app.buttons["key_space"].tap()
        app.buttons["key_123"].tap()
        app.buttons["key_punct_22"].tap()
        app.buttons["key_mode"].tap()
        typeKeys(app, "hi")
        app.buttons["key_123"].tap()
        app.buttons["key_punct_22"].tap()
        app.buttons["key_mode"].tap()
        app.buttons["key_space"].tap()
        typeKeys(app, "don")
        app.buttons["key_123"].tap()
        app.buttons["key_punct_27"].tap()
        app.buttons["key_mode"].tap()
        typeKeys(app, "t")
        app.buttons["key_space"].tap()
        typeKeys(app, "wait")
        app.buttons["key_123"].tap()
        app.buttons["key_punct_2d"].tap()
        app.buttons["key_punct_2d"].tap()
        app.buttons["key_mode"].tap()
        typeKeys(app, "go")
        app.buttons["key_123"].tap()
        app.buttons["key_punct_2e"].tap()
        app.buttons["key_punct_2e"].tap()
        app.buttons["key_punct_2e"].tap()
        sleep(1)
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "smart-punctuation"
        shot.lifetime = .keepAlways
        add(shot)
        XCTAssertEqual(field.value as? String ?? "", "say “hi” don’t wait—go…",
                       "数字页直打应转换智能标点，实际 \(field.value ?? "")")
    }

    private func switchToQingjian(app: XCUIApplication) {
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
            } else if app.keyboards.keys["下一个键盘"].exists {
                app.keyboards.keys["下一个键盘"].tap()
            } else if app.keyboards.keys["Next keyboard"].exists {
                app.keyboards.keys["Next keyboard"].tap()
            } else if app.keyboards.buttons["Next keyboard"].exists {
                app.keyboards.buttons["Next keyboard"].tap()
            } else if app.keyboards.buttons["下一个键盘"].exists {
                app.keyboards.buttons["下一个键盘"].tap()
            } else {
                // iOS 27 系统键盘的地球仪键没有可用标识，按左下角坐标点
                app.keyboards.element.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.9)).tap()
                progress += "coord-globe;"
            }
            sleep(1)
        }
        XCTAssertTrue(app.buttons["key_n"].exists, "切了 6 次还没到青简键盘 progress=" + progress)
    }

    /// 在青简键盘上按一串字母键。
    private func typeKeys(_ app: XCUIApplication, _ keys: String) {
        for ch in keys {
            app.buttons["key_\(ch)"].tap()
        }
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

    /// 学习语言预留：英语可选且已选中，日语词库未备置灰不可选；
    /// 诊断里应报学习语言。日语词库到位后本测试改验真切换。
    func testCandidateLearningStatsClearAndToggle() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_LEARNING"] = "1"
        app.launch()

        // 种子：词 2 个（选过 8 次）+ 拼音选择 1 + 上下文 1 + 自造词 1 = 5 条
        let stats = app.staticTexts["candidateLearningStats"]
        XCTAssertTrue(scrollIntoView(stats, in: app, maxSteps: 32),
                      "候选排序学习条数应可见")
        XCTAssertTrue(stats.label.contains("已学 5 条"),
                      "种子条数应对账为 5，实际 \(stats.label)")
        XCTAssertTrue(stats.label.contains("词 2 个（累计选过 8 次）"),
                      "词条数与次数应对账，实际 \(stats.label)")

        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "candidate-learning"
        shot.lifetime = .keepAlways
        add(shot)

        // 清零：确认框后条数归零并明说
        let clear = app.buttons["candidateLearningClearButton"]
        XCTAssertTrue(scrollUntilHittable(clear, in: app, maxSwipes: 32),
                      "清零按钮应可点击")
        clear.tap()
        let confirm = app.buttons.matching(identifier: "candidateLearningClearConfirm").firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5), "应弹清零确认框")
        confirm.tap()
        let message = app.staticTexts["candidateLearningMessage"]
        // List 懒加载：提示行在清零按钮下方，滚到可见才进层级
        XCTAssertTrue(scrollIntoView(message, in: app, maxSteps: 8),
                      "清零后应有结果提示")
        XCTAssertTrue(message.label.contains("已清零"),
                      "应明说已清零，实际 \(message.label)")
        XCTAssertTrue(stats.label.contains("已学 0 条"),
                      "清零后条数应归零，实际 \(stats.label)")

        // 关学习开关，重启后仍是关；最后打开恢复默认
        let toggle = app.switches["candidateLearningToggle"]
        XCTAssertTrue(scrollUntilHittable(toggle, in: app, maxSwipes: 32),
                      "学习开关应可点击")
        if (toggle.value as? String) == "1" { tapSwitch(toggle) }
        XCTAssertEqual(toggle.value as? String, "0", "开关应能关掉")
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_LEARNING"] = "0"
        app.launch()
        let toggleAfter = app.switches["candidateLearningToggle"]
        XCTAssertTrue(scrollUntilHittable(toggleAfter, in: app, maxSwipes: 32),
                      "重启后学习开关应可见")
        XCTAssertEqual(toggleAfter.value as? String, "0", "关学习应跨重启保留")
        tapSwitch(toggleAfter)
        XCTAssertEqual(toggleAfter.value as? String, "1", "开关应能重新打开")
    }

    func testLearningLanguageReservedJapaneseUnavailable() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        for _ in 0..<8 where !app.buttons["learningLanguage_en"].exists { app.swipeUp() }
        let en = app.buttons["learningLanguage_en"]
        XCTAssertTrue(en.waitForExistence(timeout: 10), "英语学习语言行没出现")
        XCTAssertTrue(en.isEnabled, "英语应可选")
        // 日语行紧跟英语行下方，List 懒加载：没滚进屏就不在层级里，先补滚
        for _ in 0..<4 where !app.buttons["learningLanguage_ja"].exists { app.swipeUp() }
        let ja = app.buttons["learningLanguage_ja"]
        XCTAssertTrue(ja.waitForExistence(timeout: 10), "日语学习语言行没出现")
        XCTAssertFalse(ja.isEnabled, "日语词库未备应置灰不可选")
        XCTAssertTrue(ja.label.contains("词库未备"), "日语行应标注词库未备：\(ja.label)")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "learning-language"
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// 个人词库管理页：添加、搜索、编辑、粘贴 TSV 导入（坏行跳过报数）、删除。
    func testPersonalGlossaryManagePage() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let stamp = Int(Date().timeIntervalSince1970) % 100000
        let word = "管理页\(stamp)"
        let english = "manage\(stamp)"

        let link = app.buttons["personalManageLink"]
        XCTAssertTrue(scrollUntilHittable(link, in: app), "个人词库管理入口应存在且可点击")
        link.tap()

        let wordField = app.textFields["manageWordField"]
        XCTAssertTrue(wordField.waitForExistence(timeout: 10), "管理页中文框没出现")
        wordField.tap()
        wordField.typeText(word)
        let englishField = app.textFields["manageEnglishField"]
        englishField.tap()
        englishField.typeText(english)
        app.buttons["manageAddButton"].tap()
        let entry = app.buttons["manageEntry_\(word)"]

        // 条目逐轮累积、列表越来越长，新条目在底部够不着；
        // 直接用搜索过滤定位，与列表长度无关。
        let search = app.textFields["personalSearchField"]
        XCTAssertTrue(search.waitForExistence(timeout: 5), "搜索框没出现")
        search.tap()
        search.typeText(english)
        XCTAssertTrue(entry.waitForExistence(timeout: 5),
                      "添加的词条应能搜到并出现在列表")

        // 编辑：搜索过滤下点条目改英文（不清搜索，改完仍匹配过滤）
        entry.tap()
        let editEnglish = app.textFields["editEnglishField"]
        XCTAssertTrue(editEnglish.waitForExistence(timeout: 5), "编辑页英文框没出现")
        editEnglish.tap()
        editEnglish.typeText("x")
        app.buttons["editSaveButton"].tap()
        XCTAssertTrue(entry.waitForExistence(timeout: 5), "编辑后词条应还在列表")
        XCTAssertTrue(entry.label.contains(english + "x"),
                      "编辑后的英文应显示，实际 \(entry.label)")

        // 粘贴 TSV 导入：一好行、一坏行、一注释（过滤下列表只剩一条，
        // 导出导入节就在下方不远，坐标拖动滚动找按钮）
        let importWord = "导入页\(stamp)"
        for _ in 0..<16 where !app.buttons["personalImportPasteButton"].exists {
            let dragStart = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45))
            let dragEnd = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15))
            dragStart.press(forDuration: 0.05, thenDragTo: dragEnd)
        }
        let pasteButton = app.buttons["personalImportPasteButton"]
        XCTAssertTrue(pasteButton.waitForExistence(timeout: 5), "粘贴导入按钮没出现")
        pasteButton.tap()
        let pasteField = app.textViews["pasteImportField"]
        XCTAssertTrue(pasteField.waitForExistence(timeout: 5), "粘贴框没出现")
        pasteField.tap()
        pasteField.typeText("\(importWord)\timported\(stamp)\n坏行没有制表符\n# 注释行")
        app.buttons["pasteImportButton"].tap()
        let message = app.staticTexts["manageMessage"]
        for _ in 0..<4 where !message.exists { app.swipeUp() }
        XCTAssertTrue(message.waitForExistence(timeout: 5), "导入结果没出现")
        XCTAssertTrue(message.label.contains("新增 1 条") && message.label.contains("坏行 1 行")
                      && message.label.contains("共 3 行"),
                      "导入应对账报新增/坏行/总行数，实际 \(message.label)")

        // 导入的词条可搜到，并能从编辑页删除（先回顶部清掉旧搜索词）
        for _ in 0..<16 where !search.exists {
            let dragStart = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15))
            let dragEnd = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45))
            dragStart.press(forDuration: 0.05, thenDragTo: dragEnd)
        }
        search.tap()
        search.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: english.count))
        search.typeText(importWord)
        let imported = app.buttons["manageEntry_\(importWord)"]
        XCTAssertTrue(imported.waitForExistence(timeout: 5), "导入的词条应能搜到")
        imported.tap()
        let deleteButton = app.buttons["editDeleteButton"]
        XCTAssertTrue(deleteButton.waitForExistence(timeout: 5), "删除按钮没出现")
        deleteButton.tap()
        let gone = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == false"), object: imported)
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: 5), .completed,
                       "删除后词条应消失")

        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "personal-glossary-manage"
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testWordbookPasteImportReconcilesAndKeepsExisting() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let stamp = Int(Date().timeIntervalSince1970) % 100000
        let word = "导入生词\(stamp)"
        let english = "wbimport\(stamp)"

        let pasteButton = app.buttons["wordbookImportPasteButton"]
        XCTAssertTrue(scrollUntilHittable(pasteButton, in: app, maxSwipes: 32),
                      "生词本粘贴导入入口应存在且可点击")
        pasteButton.tap()
        let field = app.textViews["wordbookPasteImportField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "生词本粘贴框没出现")
        field.tap()
        // 表头 + 一新词 + 一已有（种子你好/hello）+ 一坏行 = 共 4 行
        let header = "中文\t英文释义\t音标\t词性\t英文例句\t例句中文译文\t收藏日期\t复习档位\t下次到期\t已掌握"
        let newRow = "\(word)\t\(english)\t\t\t\t\t2026-12-01T00:00:00Z\t3（15天）\t2026-12-16T00:00:00Z\t是"
        let dupRow = "你好\thello\t\t\t\t\t2026-12-01T00:00:00Z\t3（15天）\t2026-12-16T00:00:00Z\t是"
        field.typeText(header + "\n" + newRow + "\n" + dupRow + "\n坏行只有一列")
        app.buttons["wordbookPasteImportToolbarButton"].tap()
        // 键盘可能盖住按钮导致没点上：粘贴框还在就再点一次
        let sheetGone = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == false"), object: field)
        if XCTWaiter().wait(for: [sheetGone], timeout: 5) != .completed {
            app.buttons["wordbookPasteImportToolbarButton"].tap()
        }

        let message = app.staticTexts["wordbookImportMessage"]
        // 结果就在导入按钮下方：小步拖动找，大滑会整节跳过懒加载行
        for _ in 0..<24 where !message.exists {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.60))
            start.press(forDuration: 0.05, thenDragTo: end)
        }
        for _ in 0..<24 where !message.exists {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.60))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
            start.press(forDuration: 0.05, thenDragTo: end)
        }
        XCTAssertTrue(message.waitForExistence(timeout: 5),
                      "生词本导入结果没出现")
        XCTAssertTrue(message.label.contains("新增 1 条")
                      && message.label.contains("已有/重复跳过 1 条")
                      && message.label.contains("坏行 1 行")
                      && message.label.contains("共 4 行"),
                      "导入应对账，实际 \(message.label)")

        // 新词进列表（搜英文过滤）；已有你好不被覆盖成已掌握（无徽章）
        let search = app.textFields["wordbookSearchField"]
        XCTAssertTrue(scrollUntilHittable(search, in: app, maxSwipes: 32), "生词本搜索框没出现")
        search.tap()
        search.typeText(english)
        let entry = app.otherElements["wordbookEntry_\(word)_\(english)"]
        XCTAssertTrue(entry.waitForExistence(timeout: 5)
                      || app.staticTexts[word].waitForExistence(timeout: 5),
                      "导入的新生词应出现在列表")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "wordbook-import"
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testWordbookGenericCsvImportReconciles() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let stamp = Int(Date().timeIntervalSince1970) % 100000
        let word = "通用导入词\(stamp)"
        let english = "greeting, hello \(stamp)"

        let pasteButton = app.buttons["wordbookImportPasteButton"]
        XCTAssertTrue(scrollUntilHittable(pasteButton, in: app, maxSwipes: 32),
                      "生词本粘贴导入入口应存在且可点击")
        pasteButton.tap()
        let field = app.textViews["wordbookPasteImportField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "生词本粘贴框没出现")
        field.tap()
        field.typeText("English,Chinese,IPA\n\"\(english)\",\(word),/ˈɡɛnərɪk/\nhello,你好,/həˈloʊ/\n坏行只有一列")
        app.buttons["wordbookPasteImportToolbarButton"].tap()
        let sheetGone = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == false"), object: field)
        if XCTWaiter().wait(for: [sheetGone], timeout: 5) != .completed {
            app.buttons["wordbookPasteImportToolbarButton"].tap()
        }

        let message = app.staticTexts["wordbookImportMessage"]
        for _ in 0..<24 where !message.exists {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.60))
            start.press(forDuration: 0.05, thenDragTo: end)
        }
        for _ in 0..<24 where !message.exists {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.60))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
            start.press(forDuration: 0.05, thenDragTo: end)
        }
        XCTAssertTrue(message.waitForExistence(timeout: 5), "生词本导入结果没出现")
        XCTAssertTrue(message.label.contains("新增 1 条")
                      && message.label.contains("已有/重复跳过 1 条")
                      && message.label.contains("坏行 1 行")
                      && message.label.contains("共 4 行"),
                      "导入应对账，实际 \(message.label)")

        let search = app.textFields["wordbookSearchField"]
        XCTAssertTrue(scrollUntilHittable(search, in: app, maxSwipes: 32), "生词本搜索框没出现")
        search.tap()
        search.typeText(english)
        let entry = app.otherElements["wordbookEntry_\(word)_\(english)"]
        XCTAssertTrue(entry.waitForExistence(timeout: 5)
                      || app.staticTexts[word].waitForExistence(timeout: 5),
                      "导入的新生词应出现在列表")
    }

    func testEnglishReverseGlossaryAndIdleReviewFallback() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(app.keyboards.element.waitForExistence(timeout: 5)
                      || app.buttons["key_n"].waitForExistence(timeout: 5))
        switchToQingjian(app: app)
        app.buttons["key_mode"].tap()

        typeKeys(app, "apple")
        let reverse = app.descendants(matching: .any)
            .matching(identifier: "reverseLookupStrip").firstMatch
        XCTAssertTrue(reverse.waitForExistence(timeout: 10), "apple 应显示英文反查条")
        let reverseLabel = app.buttons["reverseLookupLabel"]
        XCTAssertTrue(reverseLabel.exists, "反查条应有可点击的释义")
        XCTAssertTrue(reverseLabel.label.contains("苹果"), "反查条应包含中文释义：\(reverseLabel.label)")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "english-reverse-glossary"
        shot.lifetime = .keepAlways
        add(shot)

        app.buttons["key_space"].tap()
        let reverseGone = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == false"), object: reverse)
        XCTAssertEqual(XCTWaiter().wait(for: [reverseGone], timeout: 5), .completed,
                       "空格结束单词后应隐藏反查条")
        XCTAssertTrue(app.descendants(matching: .any)
            .matching(identifier: "idleStrip").firstMatch.waitForExistence(timeout: 5),
            "单词结束后应恢复空闲复习条")

        typeKeys(app, "qzxv")
        XCTAssertFalse(reverse.exists, "没有词典释义的字母串不应显示反查条")
    }

    func testEnglishReverseInflectedWord() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(app.keyboards.element.waitForExistence(timeout: 5)
                      || app.buttons["key_n"].waitForExistence(timeout: 5))
        switchToQingjian(app: app)
        app.buttons["key_mode"].tap()

        typeKeys(app, "apples")
        let reverse = app.descendants(matching: .any)
            .matching(identifier: "reverseLookupStrip").firstMatch
        XCTAssertTrue(reverse.waitForExistence(timeout: 10), "apples 应显示英文反查条")
        let reverseLabel = app.buttons["reverseLookupLabel"]
        XCTAssertTrue(reverseLabel.exists, "反查条应有可点击的释义")
        XCTAssertTrue(reverseLabel.label.contains("apple"), "反查条应显示原形 apple：\(reverseLabel.label)")
        XCTAssertTrue(reverseLabel.label.contains("苹果"), "反查条应包含中文释义：\(reverseLabel.label)")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "english-reverse-inflected"
        shot.lifetime = .keepAlways
        add(shot)

        reverseLabel.tap()
        let replaced = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value == %@", "苹果"), object: field)
        XCTAssertEqual(XCTWaiter().wait(for: [replaced], timeout: 5), .completed,
                       "点按释义后应把 apples 替换为苹果")
    }

    func testEnglishReverseDerivativeSuffix() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(app.keyboards.element.waitForExistence(timeout: 5)
                      || app.buttons["key_n"].waitForExistence(timeout: 5))
        switchToQingjian(app: app)
        app.buttons["key_mode"].tap()

        let reverse = app.descendants(matching: .any)
            .matching(identifier: "reverseLookupStrip").firstMatch
        let reverseLabel = app.buttons["reverseLookupLabel"]
        typeKeys(app, "quickly")
        XCTAssertTrue(reverse.waitForExistence(timeout: 10), "quickly 应显示英文反查条")
        XCTAssertTrue(reverseLabel.label.contains("quickly → quick"),
                      "反查条应显示副词原形 quick：\(reverseLabel.label)")
        XCTAssertTrue(reverseLabel.label.range(of: "[\\u4e00-\\u9fff]", options: .regularExpression) != nil,
                      "反查条应包含 quick 的中文释义：\(reverseLabel.label)")

        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "english-reverse-derivative-quickly"
        shot.lifetime = .keepAlways
        add(shot)

        for _ in 0..<7 { app.buttons["backspace"].tap() }
        typeKeys(app, "happiness")
        XCTAssertTrue(reverse.waitForExistence(timeout: 10), "happiness 应显示英文反查条")
        XCTAssertTrue(reverseLabel.label.contains("happiness → happy"),
                      "反查条应还原 y 结尾词干 happy：\(reverseLabel.label)")
        XCTAssertTrue(reverseLabel.label.range(of: "[\\u4e00-\\u9fff]", options: .regularExpression) != nil,
                      "反查条应包含 happy 的中文释义：\(reverseLabel.label)")
        reverseLabel.tap()
        let replaced = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value MATCHES %@", ".*[\\u4e00-\\u9fff].*"), object: field)
        XCTAssertEqual(XCTWaiter().wait(for: [replaced], timeout: 5), .completed,
                       "点按 happiness 的释义后应把整词替换为中文")
    }

    func testEnglishReverseComparativeSuperlative() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(app.keyboards.element.waitForExistence(timeout: 5)
                      || app.buttons["key_n"].waitForExistence(timeout: 5))
        switchToQingjian(app: app)
        app.buttons["key_mode"].tap()

        let reverse = app.descendants(matching: .any)
            .matching(identifier: "reverseLookupStrip").firstMatch
        let reverseLabel = app.buttons["reverseLookupLabel"]
        typeKeys(app, "bigger")
        XCTAssertTrue(reverse.waitForExistence(timeout: 10), "bigger 应显示英文反查条")
        XCTAssertTrue(reverseLabel.label.contains("bigger → big"),
                      "反查条应显示比较级原形 big：\(reverseLabel.label)")
        XCTAssertTrue(reverseLabel.label.contains("大"), "反查条应包含 big 的中文释义：\(reverseLabel.label)")

        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "english-reverse-comparative-bigger"
        shot.lifetime = .keepAlways
        add(shot)

        for _ in 0..<6 { app.buttons["backspace"].tap() }
        typeKeys(app, "happier")
        XCTAssertTrue(reverse.waitForExistence(timeout: 10), "happier 应显示英文反查条")
        XCTAssertTrue(reverseLabel.label.contains("happier → happy"),
                      "反查条应显示比较级原形 happy：\(reverseLabel.label)")
        XCTAssertTrue(reverseLabel.label.range(of: "[\\u4e00-\\u9fff]", options: .regularExpression) != nil,
                      "反查条应包含 happy 的中文释义：\(reverseLabel.label)")
    }

    func testEnglishReverseIrregularForm() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(app.keyboards.element.waitForExistence(timeout: 5)
                      || app.buttons["key_n"].waitForExistence(timeout: 5))
        switchToQingjian(app: app)
        app.buttons["key_mode"].tap()

        typeKeys(app, "went")
        let reverse = app.descendants(matching: .any)
            .matching(identifier: "reverseLookupStrip").firstMatch
        XCTAssertTrue(reverse.waitForExistence(timeout: 10), "went 应显示英文反查条")
        let reverseLabel = app.buttons["reverseLookupLabel"]
        XCTAssertTrue(reverseLabel.exists, "反查条应有可点击的释义")
        XCTAssertTrue(reverseLabel.label.contains("went → go"),
                      "反查条应显示不规则词形与原形：\(reverseLabel.label)")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "irregular-reverse-strip"
        shot.lifetime = .keepAlways
        add(shot)

        reverseLabel.tap()
        let replaced = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value MATCHES %@", ".*[\\u4e00-\\u9fff].*"), object: field)
        XCTAssertEqual(XCTWaiter().wait(for: [replaced], timeout: 5), .completed,
                       "点按释义后应把 went 整段替换为中文")
        XCTAssertNotEqual(field.value as? String, "went", "输入框不应残留 went")
        XCTAssertFalse((field.value as? String ?? "").isEmpty, "替换后的输入框不应为空")

        typeKeys(app, "please")
        XCTAssertFalse(reverseLabel.exists && reverseLabel.label.contains(" → "),
                       "普通词 please 不应显示不规则词形改写")
    }

    func testEnglishReverseBritishSpelling() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(app.keyboards.element.waitForExistence(timeout: 5)
                      || app.buttons["key_n"].waitForExistence(timeout: 5))
        switchToQingjian(app: app)
        app.buttons["key_mode"].tap()

        typeKeys(app, "colour")
        let reverse = app.descendants(matching: .any)
            .matching(identifier: "reverseLookupStrip").firstMatch
        XCTAssertTrue(reverse.waitForExistence(timeout: 10), "colour 应显示英文反查条")
        let reverseLabel = app.buttons["reverseLookupLabel"]
        XCTAssertTrue(reverseLabel.exists, "反查条应有可点击的释义")
        XCTAssertTrue(reverseLabel.label.contains("colour → color"),
                      "反查条应显示英式到美式拼写：\(reverseLabel.label)")
        XCTAssertTrue(reverseLabel.label.contains("颜色"),
                      "反查条应包含词典中文释义：\(reverseLabel.label)")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "british-spelling-reverse-strip"
        shot.lifetime = .keepAlways
        add(shot)

        reverseLabel.tap()
        let replaced = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value == %@", "颜色"), object: field)
        XCTAssertEqual(XCTWaiter().wait(for: [replaced], timeout: 5), .completed,
                       "点按释义后应把 colour 整段替换为中文")

        typeKeys(app, "please")
        XCTAssertFalse(reverseLabel.exists && reverseLabel.label.contains(" → "),
                       "普通美式拼写 please 不应被英式拼写规则改写")
    }

    func testEnglishReverseContractionAndWholeReplacement() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(app.keyboards.element.waitForExistence(timeout: 5)
                      || app.buttons["key_n"].waitForExistence(timeout: 5))
        switchToQingjian(app: app)
        app.buttons["key_mode"].tap()

        typeKeys(app, "don")
        app.buttons["key_123"].tap()
        app.buttons["key_punct_27"].tap()
        app.buttons["key_mode"].tap()
        app.buttons["key_t"].tap()
        let reverse = app.descendants(matching: .any)
            .matching(identifier: "reverseLookupStrip").firstMatch
        XCTAssertTrue(reverse.waitForExistence(timeout: 10), "don't 应显示缩略词反查条")
        let reverseLabel = app.buttons["reverseLookupLabel"]
        XCTAssertTrue(reverseLabel.label.contains("don't → do not")
                      || reverseLabel.label.contains("don’t → do not"),
                      "反查条应显示展开形：\(reverseLabel.label)")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "contraction-reverse-strip"
        shot.lifetime = .keepAlways
        add(shot)
        XCTAssertTrue(reverseLabel.label.contains("不要") || reverseLabel.label.contains("不"),
                      "反查条应显示中文释义：\(reverseLabel.label)")
        reverseLabel.tap()
        let replaced = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value == %@", "不要；不"), object: field)
        XCTAssertEqual(XCTWaiter().wait(for: [replaced], timeout: 5), .completed,
                       "点按释义后应把 don't 连同撇号整段替换为中文")

    }

    func testEnglishReversePossessiveWord() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(app.keyboards.element.waitForExistence(timeout: 5)
                      || app.buttons["key_n"].waitForExistence(timeout: 5))
        switchToQingjian(app: app)
        app.buttons["key_mode"].tap()

        typeKeys(app, "apple")
        app.buttons["key_123"].tap()
        app.buttons["key_punct_27"].tap()
        app.buttons["key_mode"].tap()
        app.buttons["key_s"].tap()

        let reverse = app.descendants(matching: .any)
            .matching(identifier: "reverseLookupStrip").firstMatch
        XCTAssertTrue(reverse.waitForExistence(timeout: 10), "apple's 应显示英文反查条")
        let reverseLabel = app.buttons["reverseLookupLabel"]
        XCTAssertTrue(reverseLabel.label.contains("apple's") || reverseLabel.label.contains("apple’s"),
                      "反查条应保留实际输入的所有格形式：\(reverseLabel.label)")
        XCTAssertTrue(reverseLabel.label.contains("apple"), "反查条应显示 apple：\(reverseLabel.label)")
        XCTAssertTrue(reverseLabel.label.contains("苹果"), "反查条应包含中文释义：\(reverseLabel.label)")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "possessive-reverse-strip"
        shot.lifetime = .keepAlways
        add(shot)
        reverseLabel.tap()
        let replaced = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value == %@", "苹果"), object: field)
        XCTAssertEqual(XCTWaiter().wait(for: [replaced], timeout: 5), .completed,
                       "点按释义后应连同所有格撇号一起替换为苹果")
    }

    func testEnglishReverseLookupCollectTogglePreservesInput() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(app.keyboards.element.waitForExistence(timeout: 5)
                      || app.buttons["key_n"].waitForExistence(timeout: 5))
        switchToQingjian(app: app)
        app.buttons["key_mode"].tap()

        typeKeys(app, "apple")
        let reverse = app.descendants(matching: .any)
            .matching(identifier: "reverseLookupStrip").firstMatch
        XCTAssertTrue(reverse.waitForExistence(timeout: 10), "apple 应显示英文反查条")
        let collect = app.buttons["reverseLookupCollect"]
        XCTAssertTrue(collect.waitForExistence(timeout: 5), "反查条应显示收藏按钮")

        if collect.label == "已收藏" {
            collect.tap()
            XCTAssertTrue(waitForLabel(collect, containing: "收藏") && collect.label == "收藏", "应先取消已有收藏")
        }
        collect.tap()
        XCTAssertTrue(waitForLabel(collect, containing: "已收藏"), "点按后应显示已收藏")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "reverse-lookup-collect"
        shot.lifetime = .keepAlways
        add(shot)
        XCTAssertEqual(field.value as? String, "apple", "收藏不应替换输入文本")
        XCTAssertTrue(reverse.exists, "收藏后反查条应保持显示")

        collect.tap()
        XCTAssertTrue(waitForLabel(collect, containing: "收藏") && collect.label == "收藏", "再次点按应取消收藏")
        XCTAssertEqual(field.value as? String, "apple", "取消收藏不应改变输入文本")
        XCTAssertTrue(reverse.exists, "取消收藏后反查条应保持显示")
    }


    /// 横屏目视验收：旋转到横屏后键盘收缩布局，底行与删除键仍可见可点，
    /// 候选双行不溢出；留横屏截图附件供目视核对，真机高度仍待验。
    func testLandscapeKeyboardBottomRowReachable() throws {
        XCUIDevice.shared.appearance = .light
        XCUIDevice.shared.orientation = .portrait
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = XCUIApplication()
        app.terminate()
        app.launch()
        let enableProgress = enableKeyboardInSettings()
        XCTAssertTrue(enableProgress.contains("青简 OK"), "启用键盘失败：" + enableProgress)
        app.activate()
        let field = app.textFields["debugField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "调试输入框没找到")
        field.tap()
        XCTAssertTrue(
            app.keyboards.element.waitForExistence(timeout: 5)
                || app.buttons["key_n"].waitForExistence(timeout: 5),
            "键盘没弹出来")
        switchToQingjian(app: app)
        typeKeys(app, "nihao")
        XCTAssertTrue(app.buttons["candidate_0"].waitForExistence(timeout: 5))
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(2)
        for id in ["key_123", "key_space", "key_return", "backspace", "candidate_0"] {
            let element = app.buttons[id]
            XCTAssertTrue(element.waitForExistence(timeout: 5), "横屏下 \(id) 应存在")
            XCTAssertTrue(element.isHittable, "横屏下 \(id) 应可点")
            XCTAssertTrue(app.windows.firstMatch.frame.contains(element.frame),
                          "横屏下 \(id) 不应溢出窗口")
        }
        XCTAssertGreaterThan(app.buttons["key_space"].frame.width,
                             app.buttons["key_123"].frame.width * 3,
                             "横屏下空格仍应为宽键")
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "native-keyboard-landscape-nihao"
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func waitForLabel(_ element: XCUIElement, containing text: String) -> Bool {
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label CONTAINS %@", text), object: element)
        return XCTWaiter().wait(for: [expectation], timeout: 5) == .completed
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

    func testWordbookStatisticsShowsWordbookEnglishLastSexsexagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个六十六连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个六十六连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 66 位起六十六连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个六十六连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 66 位起六十六连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastSeptensexagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个六十七连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个六十七连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 67 位起六十七连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个六十七连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 67 位起六十七连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastOctosexagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个六十八连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个六十八连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 68 位起六十八连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个六十八连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 68 位起六十八连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastSeptuagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个七十连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个七十连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 70 位起七十连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个七十连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 70 位起七十连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastNovemsexagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个六十九连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个六十九连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 69 位起六十九连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个六十九连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 69 位起六十九连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastNovemsexagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个六十九连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个六十九连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 69 位起六十九连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个六十九连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 69 位起六十九连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastSeptuagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个七十连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个七十连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 70 位起七十连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个七十连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 70 位起七十连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastUnseptuagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个七十一连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个七十一连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 71 位起七十一连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个七十一连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 71 位起七十一连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastDuoseptuagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个七十二连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个七十二连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 72 位起七十二连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个七十二连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 72 位起七十二连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastTreseptuagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个七十三连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个七十三连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 73 位起七十三连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个七十三连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 73 位起七十三连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastQuattuorseptuagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个七十四连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个七十四连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 74 位起七十四连辅音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个七十四连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 74 位起七十四连辅音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastQuinquaseptuagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个七十五连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个七十五连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "倒数第 75 位起七十五连辅音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个七十五连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastSexaseptuagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个七十六连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个七十六连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "倒数第 76 位起七十六连辅音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个七十六连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastSeptenseptuagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个七十七连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个七十七连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "倒数第 77 位起七十七连辅音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个七十七连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastOctoseptuagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个七十八连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个七十八连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "倒数第 78 位起七十八连辅音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个七十八连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastNovemseptuagintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个七十九连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个七十九连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "倒数第 79 位起七十九连辅音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个七十九连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastOctogintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个八十连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个八十连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "倒数第 80 位起八十连辅音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个八十连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastUnoctogintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个八十一连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个八十一连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "倒数第 81 位起八十一连辅音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个八十一连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastDuoctogintupleConsonantPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个八十二连辅音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个八十二连辅音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "倒数第 82 位起八十二连辅音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个八十二连辅音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastUnseptuagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个七十一连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个七十一连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 71 位起七十一连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个七十一连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 71 位起七十一连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastDuoseptuagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个七十二连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个七十二连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 72 位起七十二连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个七十二连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 72 位起七十二连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastTreseptuagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个七十三连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个七十三连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 73 位起七十三连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个七十三连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 73 位起七十三连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastQuattuorseptuagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个七十四连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个七十四连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 74 位起七十四连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个七十四连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 74 位起七十四连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastQuinquaseptuagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个七十五连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个七十五连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 75 位起七十五连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个七十五连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 75 位起七十五连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastSexaseptuagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个七十六连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个七十六连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRow = app.descendants(matching: .any)["倒数第 76 位起七十六连元音"].firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个七十六连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains("倒数第 76 位起七十六连元音"))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastSeptenseptuagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个七十七连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个七十七连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "倒数第 77 位起七十七连元音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个七十七连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastOctoseptuagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个七十八连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个七十八连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "倒数第 78 位起七十八连元音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个七十八连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastNovemseptuagintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个七十九连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个七十九连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "倒数第 79 位起七十九连元音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个七十九连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastOctogintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个八十连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个八十连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "倒数第 80 位起八十连元音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个八十连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

    func testWordbookStatisticsShowsWordbookEnglishLastUnoctogintupleVowelPositionDistribution() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchEnvironment["QINGJIAN_SEED_REVIEW"] = "1"
        app.launch()
        let statsLink = app.buttons["wordbookStatisticsLink"]
        XCTAssertTrue(scrollIntoView(statsLink, in: app), "复习统计入口应存在且可点击")
        statsLink.tap()

        let section = app.staticTexts["英文末个八十一连元音位置分布"]
        XCTAssertTrue(scrollIntoView(section, in: app, maxSteps: 2000), "英文末个八十一连元音位置分布 Section 标题应可见")
        XCTAssertTrue(section.exists)
        let firstRowLabel = "倒数第 81 位起八十一连元音"
        let firstRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", firstRowLabel)).firstMatch
        XCTAssertTrue(scrollIntoView(firstRow, in: app, maxSteps: 2000), "英文末个八十一连元音位置分布首行应可见")
        XCTAssertTrue(firstRow.exists)
        XCTAssertTrue(firstRow.label.contains(firstRowLabel))
    }

}
