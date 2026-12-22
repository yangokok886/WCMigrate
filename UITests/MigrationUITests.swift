import XCTest

final class MigrationUITests: XCTestCase {
    func testCertificateAndRenameSettings() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo"]; app.launch()
        XCTAssertTrue(app.buttons["tab-settings"].waitForExistence(timeout: 15)); app.buttons["tab-settings"].tap()
        let rename = app.switches["automaticConfigurationRename"]
        for _ in 0..<3 where !rename.isHittable { app.swipeUp() }
        XCTAssertTrue(rename.isHittable)
        let reminder = app.switches["certificateReminderToggle"]
        for _ in 0..<3 where !reminder.isHittable { app.swipeUp() }
        XCTAssertTrue(reminder.isHittable)
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "未包含描述文件")).firstMatch.exists)
        XCTAssertTrue(app.staticTexts["证书昵称"].exists)
        XCTAssertTrue(app.staticTexts["证书到期时间"].exists)
        XCTAssertFalse(app.staticTexts["描述文件"].exists)
        XCTAssertFalse(app.staticTexts["描述文件到期"].exists)
        shot("32-configuration-and-certificate-settings")
    }
    func testRenamePromptDoesNotBlockMigration() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo", "-ui-rename-demo", "-ui-rename-ask"]; app.launch()
        XCTAssertTrue(app.buttons["targetInstance"].waitForExistence(timeout: 15))
        app.scrollViews.firstMatch.swipeUp(); app.buttons["chooseDirectories"].tap()
        app.buttons["selectDirectory-Library"].tap()
        app.buttons["完成"].tap(); app.buttons["nextStep"].tap()
        app.buttons["检查并继续"].tap()
        XCTAssertTrue(app.staticTexts["覆盖前确认"].waitForExistence(timeout: 15))
        app.scrollViews.firstMatch.swipeUp()
        app.buttons["开始迁移"].tap(); app.buttons["确认开始迁移"].tap()
        let prompt = app.alerts["适配配置文件名"]
        XCTAssertTrue(prompt.waitForExistence(timeout: 10))
        // UIKit captures alert message text at presentation. Observe the completed receipt
        // separately from the host; don't expect an open native alert to refresh its text.
        let elapsed = expectation(description: "Keep prompt open while transfer proceeds")
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { elapsed.fulfill() }
        wait(for: [elapsed], timeout: 7)
        shot("33-rename-prompt-transfer-completed")
        prompt.buttons["确定改名"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "已适配配置文件名：1 项")).firstMatch.waitForExistence(timeout: 10))
        shot("34-configuration-renamed")
    }
    private func shot(_ name: String) {
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot); attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
        if name.hasPrefix("tour-") { try? screenshot.pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/wcmigrate-" + name + ".png")) }
    }
    func testMigrationOnlyFlowAndPreferences() throws {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo"]; app.launch()
        XCTAssertTrue(app.buttons["sourceInstance"].waitForExistence(timeout: 15))
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS %@", "测试目标"), object: app.buttons["targetInstance"])
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 10), .completed)
        XCTAssertEqual(app.tabBars.count, 1)
        XCTAssertEqual(app.tabBars.buttons.count, 4)
        XCTAssertFalse(app.staticTexts["备份中心"].exists)
        shot("01-home-light")
        app.scrollViews.firstMatch.swipeUp()
        app.buttons["chooseDirectories"].tap()
        app.buttons["selectDirectory-Documents"].tap()
        shot("02-directory-selection")
        app.buttons["完成"].tap()
        app.buttons["nextStep"].tap()
        XCTAssertTrue(app.buttons["检查并继续"].isEnabled)
        shot("03-mapping")
        app.buttons["检查并继续"].tap()
        XCTAssertTrue(app.staticTexts["覆盖前确认"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["按所选路径迁移"].exists)
        XCTAssertTrue(app.staticTexts["替换 · 开始后统计文件与空间"].exists)
        shot("04-preview")
        app.scrollViews.firstMatch.swipeUp()
        XCTAssertFalse(app.switches["两个应用均已退出"].exists)
        XCTAssertFalse(app.switches["确认执行所选操作"].exists)
        XCTAssertTrue(app.buttons["开始迁移"].isEnabled)
        app.buttons["开始迁移"].tap()
        XCTAssertTrue(app.alerts["执行所选文件操作？"].waitForExistence(timeout: 5))
        let alert = app.alerts["执行所选文件操作？"]
        XCTAssertTrue(alert.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "均已从后台退出")).firstMatch.exists)
        shot("20-centered-migration-confirmation")
        alert.buttons["取消"].tap()
        XCTAssertTrue(app.buttons["开始迁移"].isEnabled)
        XCTAssertFalse(app.staticTexts["stayOnOperationPage"].exists)
        app.buttons["开始迁移"].tap()
        alert.buttons["确认开始迁移"].tap()
        XCTAssertTrue(app.staticTexts["文件迁移完成"].waitForExistence(timeout: 20))
        shot("05-result")
        app.buttons["完成"].tap()
    }
    func testStagingConfirmationCanCancelMoveAndCopy() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo"]; app.launch()
        XCTAssertTrue(app.tabBars.buttons["数据暂存"].waitForExistence(timeout: 15))
        app.tabBars.buttons["数据暂存"].tap()
        app.buttons["createStaging"].tap()
        let start = app.buttons["检查并暂存"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        XCTAssertFalse(start.isEnabled)
        app.buttons["stagingSource"].tap()
        let fixture = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "测试来源")).firstMatch
        XCTAssertTrue(fixture.waitForExistence(timeout: 5))
        fixture.tap()
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        XCTAssertTrue(start.isEnabled)
        XCTAssertFalse(app.switches["来源应用已退出后台"].exists)
        XCTAssertFalse(app.switches["已了解暂存方式，并保留 WCMigrate"].exists)
        start.tap()
        let move = app.alerts["把所选数据移入暂存区？"]
        XCTAssertTrue(move.waitForExistence(timeout: 5))
        XCTAssertTrue(move.buttons["开始移动"].exists)
        XCTAssertTrue(move.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "已从后台退出")).firstMatch.exists)
        move.buttons["取消"].tap()
        let keep = app.switches["保留原应用数据"].firstMatch
        if !keep.isHittable { app.swipeUp() }
        keep.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        start.tap()
        let copy = app.alerts["复制所选数据到暂存区？"]
        XCTAssertTrue(copy.waitForExistence(timeout: 5))
        XCTAssertTrue(copy.buttons["开始复制"].exists)
        copy.buttons["取消"].tap()
        XCTAssertTrue(start.isEnabled)
        XCTAssertFalse(app.staticTexts["stayOnOperationPage"].exists)
    }
    func testCompactHome() {
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo"]; app.launch()
        XCTAssertTrue(app.buttons["sourceInstance"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["nextStep"].isHittable)
        XCTAssertEqual(app.tabBars.count, 1)
        XCTAssertEqual(app.tabBars.buttons.count, 4)
        shot("06-home-layout")
        app.scrollViews.firstMatch.swipeUp()
        XCTAssertTrue(app.buttons["nextStep"].isHittable)
        shot("07-home-scrolled")
    }
    func testMergeSingleRootFile() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo"]; app.launch()
        XCTAssertTrue(app.buttons["targetInstance"].waitForExistence(timeout: 15))
        app.segmentedControls["operationMode"].buttons["合并"].tap()
        app.scrollViews.firstMatch.swipeUp()
        app.buttons["chooseDirectories"].tap()
        XCTAssertTrue(app.buttons["selectDirectory-standalone.txt"].waitForExistence(timeout: 10))
        app.buttons["selectDirectory-standalone.txt"].tap()
        shot("08-file-selection")
        app.buttons["完成"].tap(); app.buttons["nextStep"].tap()
        XCTAssertTrue(app.buttons["检查并继续"].isEnabled); app.buttons["检查并继续"].tap()
        XCTAssertTrue(app.staticTexts["覆盖前确认"].waitForExistence(timeout: 10))
        app.scrollViews.firstMatch.swipeUp()
        app.buttons["开始迁移"].tap(); app.buttons["确认开始迁移"].tap()
        XCTAssertTrue(app.staticTexts["文件迁移完成"].waitForExistence(timeout: 20))
        shot("09-merge-result"); app.buttons["完成"].tap()
    }
    func testExchangeRootFile() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo"]; app.launch()
        XCTAssertTrue(app.buttons["targetInstance"].waitForExistence(timeout: 15))
        app.segmentedControls["operationMode"].buttons["转换"].tap()
        app.scrollViews.firstMatch.swipeUp(); app.buttons["chooseDirectories"].tap()
        app.buttons["selectDirectory-standalone.txt"].tap()
        app.buttons["完成"].tap(); app.buttons["nextStep"].tap()
        XCTAssertTrue(app.buttons["检查并继续"].isEnabled); app.buttons["检查并继续"].tap()
        XCTAssertTrue(app.staticTexts["覆盖前确认"].waitForExistence(timeout: 10))
        app.scrollViews.firstMatch.swipeUp()
        app.buttons["开始迁移"].tap(); app.buttons["确认开始迁移"].tap()
        XCTAssertTrue(app.staticTexts["文件迁移完成"].waitForExistence(timeout: 20))
        shot("10-exchange-result"); app.buttons["完成"].tap()
    }

    func testWholeApplicationRowAndNoWeChatHint() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo"]; app.launch()
        XCTAssertTrue(app.buttons["targetInstance"].waitForExistence(timeout: 15))
        app.buttons["targetInstance"].tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "application-")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "未确认 WeChat")).firstMatch.exists)
        shot("11-application-list")
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons["targetInstance"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.navigationBars["目标应用"].exists)
    }
    func testConfigurationImportZipAndApply() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo", "-ui-config-import"]; app.launch()
        XCTAssertTrue(app.buttons["sourceInstance"].waitForExistence(timeout: 15))
        app.scrollViews.firstMatch.swipeUp()
        app.buttons["tab-configurations"].tap()
        XCTAssertTrue(app.buttons["saveConfigurationChooseApp"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["更换备份保存位置"].exists)
        XCTAssertFalse(app.staticTexts["当前保存位置"].exists)
        let imported = app.staticTexts["UITestPlugin"].firstMatch
        if !imported.isHittable { app.swipeUp() }
        XCTAssertTrue(imported.waitForExistence(timeout: 15))
        shot("12-configuration-list")
        imported.tap()
        XCTAssertTrue(app.buttons["applySavedConfiguration"].waitForExistence(timeout: 5))
        app.buttons["applySavedConfiguration"].tap()
        app.buttons["configurationTarget"].tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "application-")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        shot("13-configuration-apply")
        app.buttons["合并配置"].tap(); app.buttons["确认合并配置"].tap()
        XCTAssertTrue(app.staticTexts["配置已合并到所选应用"].waitForExistence(timeout: 20))
        shot("14-configuration-result"); app.buttons["完成"].tap()
    }
    func testSettingsHasNoFixtureCreator() {
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo"]; app.launch()
        XCTAssertTrue(app.buttons["tab-settings"].waitForExistence(timeout: 15)); app.buttons["tab-settings"].tap()
        app.swipeUp(); XCTAssertFalse(app.buttons["创建可丢弃测试应用"].exists)
        XCTAssertFalse(app.staticTexts["配置副本位置"].exists)
        XCTAssertFalse(app.staticTexts["界面"].exists)
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "supportedSystems").firstMatch.exists)
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "没有已保存的系统应用")).firstMatch.waitForExistence(timeout: 5))
        app.swipeUp()
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "1.0.0")).firstMatch.exists)
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "telegramChannel").firstMatch.isHittable)
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "sourceRepository").firstMatch.isHittable)
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "Xuegao")).firstMatch.exists)
        shot("15-settings")
    }

    func testIconCacheReadOnlyDiagnostic() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo"]; app.launch()
        XCTAssertTrue(app.buttons["tab-settings"].waitForExistence(timeout: 15)); app.buttons["tab-settings"].tap()
        app.buttons["运行日志"].tap()
        let probe = app.buttons["检测图标缓存（只读）"]
        for _ in 0..<8 { if probe.isHittable { break }; app.swipeUp() }
        XCTAssertTrue(probe.isHittable); probe.tap()
        XCTAssertTrue(app.buttons["复制完整诊断"].waitForExistence(timeout: 15))
        XCTAssertTrue((app.textViews["diagnosticBody"].value as? String)?.contains("未实现私有缓存解析或Bundle ID映射") == true)
        XCTAssertTrue(app.staticTexts["图标缓存探测完成"].exists)
        XCTAssertFalse(app.staticTexts["操作未完成"].exists)
        shot("21-icon-cache-diagnostic"); app.buttons["关闭"].tap()
    }

    func testLogSearchFilterAndDetail() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo", "-ui-log-demo"]; app.launch()
        XCTAssertTrue(app.buttons["tab-settings"].waitForExistence(timeout: 15)); app.buttons["tab-settings"].tap()
        app.buttons["运行日志"].tap()
        XCTAssertTrue(app.textFields["logSearch"].waitForExistence(timeout: 5))
        shot("22-logs-overview")
        app.segmentedControls["logCategory"].buttons["异常"].tap()
        app.swipeUp()
        let entry = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "logEntry-")).firstMatch
        XCTAssertTrue(entry.waitForExistence(timeout: 5)); shot("24-logs-filtered"); entry.tap()
        XCTAssertTrue(app.buttons["复制这条记录"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "errno=1")).firstMatch.exists)
        shot("23-log-detail"); app.buttons["关闭"].tap()
        app.swipeDown()
        app.segmentedControls["logCategory"].buttons["全部"].tap()
        let search = app.textFields["logSearch"]; search.tap(); search.typeText("does-not-exist")
        app.swipeUp()
        XCTAssertTrue(app.staticTexts["没有匹配的记录"].waitForExistence(timeout: 5))
    }

    func testZFailedProgressClipboard() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo", "-ui-failed-progress"]; app.launch()
        let copy = app.buttons["复制诊断日志"]
        XCTAssertTrue(copy.waitForExistence(timeout: 15)); XCTAssertTrue(copy.isHittable)
        copy.tap()
        XCTAssertTrue(app.buttons["复制诊断日志"].label.contains("已复制完整诊断"))
        XCTAssertTrue(app.buttons["分享诊断日志"].isHittable)
        // Let the native button finish its title transition before recording visual evidence.
        Thread.sleep(forTimeInterval: 0.6)
        shot("25-failed-progress-copied")
    }

    func testManualPathAndRestoreDefault() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo"]; app.launch()
        XCTAssertTrue(app.buttons["sourceInstance"].waitForExistence(timeout: 15))
        app.scrollViews.firstMatch.swipeUp(); app.buttons["chooseDirectories"].tap()
        app.buttons["selectDirectory-Documents"].tap()
        app.buttons["完成"].tap(); app.buttons["nextStep"].tap()
        XCTAssertTrue(app.buttons["检查并继续"].isEnabled)
        XCTAssertFalse(app.buttons["samePath-Documents"].exists)
        app.buttons["manualPath-Documents"].tap()
        let field = app.alerts.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5)); field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: "Documents".count) + "tmp/custom")
        app.alerts.buttons["应用路径"].tap()
        XCTAssertTrue(app.buttons["samePath-Documents"].waitForExistence(timeout: 5))
        shot("16-custom-mapping"); app.buttons["samePath-Documents"].tap()
        XCTAssertFalse(app.buttons["samePath-Documents"].exists); shot("17-default-mapping")
    }
    func testManualConfigurationSaveWithoutHomeSelection() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo", "-ui-no-selection"]; app.launch()
        XCTAssertTrue(app.buttons["sourceInstance"].waitForExistence(timeout: 15))
        app.buttons["tab-configurations"].tap()
        app.buttons["saveConfigurationChooseApp"].tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "application-")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10)); row.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        XCTAssertTrue(app.staticTexts["插件配置已保存"].waitForExistence(timeout: 15))
        shot("18-manual-configuration-save"); app.buttons["完成"].tap()
    }

    func testDiagnosticCopyForInvalidMapping() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo"]; app.launch()
        XCTAssertTrue(app.buttons["sourceInstance"].waitForExistence(timeout: 15))
        app.scrollViews.firstMatch.swipeUp(); app.buttons["chooseDirectories"].tap()
        app.buttons["selectDirectory-Documents"].tap()
        app.buttons["完成"].tap(); app.buttons["nextStep"].tap()
        app.buttons["manualPath-Documents"].tap()
        let field = app.alerts.textFields.firstMatch; XCTAssertTrue(field.waitForExistence(timeout: 5)); field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: "Documents".count) + "../outside")
        app.alerts.buttons["应用路径"].tap(); app.buttons["检查并继续"].tap()
        XCTAssertTrue(app.buttons["复制完整诊断"].waitForExistence(timeout: 10))
        XCTAssertTrue((app.textViews["diagnosticBody"].value as? String)?.contains("../outside") == true)
        shot("19-diagnostic"); app.buttons["复制完整诊断"].tap(); app.buttons["关闭"].tap()
    }

    func testNativeConfigurationPickerImportsFiles() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo"]; app.launch()
        XCTAssertTrue(app.buttons["sourceInstance"].waitForExistence(timeout: 15))
        app.buttons["tab-configurations"].tap()
        for (file, name) in [("PickerBundle", "PickerBundle"), ("PickerPlugin", "PickerPlugin")] {
            app.buttons["importConfigurationFile"].tap()
            XCTAssertTrue(app.tabBars.buttons["浏览"].waitForExistence(timeout: 10))
            app.tabBars.buttons["浏览"].tap()
            let local = app.cells.matching(NSPredicate(format: "label CONTAINS %@", "我的iPhone")).firstMatch
            if local.waitForExistence(timeout: 1) { local.tap() }
            let folder = app.cells.matching(NSPredicate(format: "label BEGINSWITH %@", "WCMigrate-QA,")).firstMatch
            if folder.waitForExistence(timeout: 2) { folder.tap() }
            let item = app.cells.matching(NSPredicate(format: "label CONTAINS %@", file)).firstMatch
            XCTAssertTrue(item.waitForExistence(timeout: 10), app.debugDescription); XCTAssertTrue(item.isEnabled)
            shot("26-native-picker-" + file)
            item.tap()
            let success = app.alerts["操作信息"]
            XCTAssertTrue(success.waitForExistence(timeout: 20), app.debugDescription)
            XCTAssertTrue(success.staticTexts["配置已导入，可选择应用执行替换或合并。"].exists)
            success.buttons["知道了"].tap()
            XCTAssertTrue(app.staticTexts[name].firstMatch.waitForExistence(timeout: 5))
            shot("27-imported-" + file)
        }
    }
    func testLargeDiagnosticVisibleInBothScreens() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo", "-ui-long-diagnostic"]; app.launch()
        XCTAssertTrue(app.buttons["tab-settings"].waitForExistence(timeout: 15)); app.buttons["tab-settings"].tap()
        app.buttons["运行日志"].tap(); app.buttons["rawDiagnostics"].tap()
        app.buttons["查看原始授权与图标日志"].tap()
        let raw = app.textViews["rawDiagnosticBody"]
        XCTAssertTrue(raw.waitForExistence(timeout: 5)); XCTAssertTrue(raw.isHittable)
        XCTAssertTrue((raw.value as? String)?.contains("长日志测试 1") == true)
        app.buttons["rawDiagnosticBody-lastPage"].tap()
        XCTAssertTrue((raw.value as? String)?.contains("END-LONG-DIAGNOSTIC") == true)
        XCTAssertLessThanOrEqual(raw.frame.height, 361)
        shot("28-long-raw-diagnostic")
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["检测图标缓存（只读）"].tap()
        let body = app.textViews["diagnosticBody"]
        XCTAssertTrue(body.waitForExistence(timeout: 15)); XCTAssertTrue(body.isHittable)
        let value = body.value as? String ?? ""
        XCTAssertTrue(value.contains("图标缓存只读探测"))
        app.buttons["diagnosticBody-lastPage"].tap()
        XCTAssertTrue((body.value as? String)?.contains("END-LONG-DIAGNOSTIC") == true)
        XCTAssertLessThan(body.frame.height, 700)
        app.buttons["复制完整诊断"].tap()
        XCTAssertTrue(app.buttons["复制完整诊断"].label.contains("已复制完整诊断"))
        shot("29-long-diagnostic-visible")
    }

    func testOperationStayAwakeProgressAndPlistToggle() {
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo", "-ui-operation-progress"]; app.launch()
        XCTAssertTrue(app.staticTexts["stayOnOperationPage"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["35%"].exists)
        XCTAssertEqual(app.staticTexts["stayOnOperationPage"].value as? String, "屏幕常亮已开启")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "预计剩余")).firstMatch.exists)
        XCTAssertTrue(app.buttons["停止操作"].isHittable)
        shot("30-operation-progress")
        app.terminate(); app.launchArguments = ["-ui-demo"]; app.launch()
        XCTAssertTrue(app.buttons["sourceInstance"].waitForExistence(timeout: 15))
        app.buttons["tab-configurations"].tap()
        XCTAssertTrue(app.switches["backupPlistOnly"].waitForExistence(timeout: 5))
        app.switches["backupPlistOnly"].tap()
        shot("31-plist-only-toggle")
    }
    func testResumeInterruptedExchangeFromHistory() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo", "-ui-resume-demo"]; app.launch()
        XCTAssertTrue(app.buttons["tab-settings"].waitForExistence(timeout: 15)); app.buttons["tab-settings"].tap()
        app.buttons["迁移记录"].tap()
        let resume = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "resumeMigration-")).firstMatch
        XCTAssertTrue(resume.waitForExistence(timeout: 10)); shot("32-resume-history"); resume.tap()
        app.alerts.buttons["检查并继续"].tap()
        XCTAssertTrue(app.staticTexts["文件迁移完成"].waitForExistence(timeout: 15))
        shot("33-resume-result")
    }

    func testProductTourUsesRealControlsWithoutChangingData() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo", "-ui-no-selection", "-ui-onboarding"]; app.launch()
        XCTAssertTrue(app.staticTexts["tourTitle"].waitForExistence(timeout: 15))
        shot("tour-01-source")
        app.buttons["sourceInstance"].tap(); app.buttons["tourApplicationChoice"].tap()
        app.buttons["targetInstance"].tap(); app.buttons["tourApplicationChoice"].tap()
        app.segmentedControls.buttons["转换"].tap()
        app.buttons["chooseDirectories"].tap()
        app.buttons["selectDirectory-Documents"].tap(); app.buttons["selectDirectory-Library"].tap()
        XCTAssertEqual(app.staticTexts["tourTitle"].label, "点“完成”回去")
        app.buttons["完成"].tap(); app.buttons["nextStep"].tap()
        XCTAssertEqual(app.staticTexts["tourTitle"].label, "这里核对对应路径")
        shot("tour-02-mapping")
        app.buttons["检查并继续"].tap(); app.tabBars.buttons["插件配置"].tap()
        XCTAssertEqual(app.staticTexts["tourTitle"].label, "保存配置从这里开始")
        app.buttons["saveConfigurationChooseApp"].tap()
        XCTAssertEqual(app.staticTexts["tourTitle"].label, "别人给的配置从这里导入")
        app.buttons["importConfigurationFile"].tap()
        app.tabBars.buttons["数据暂存"].tap(); app.buttons["createStaging"].tap()
        app.buttons["stagingSource"].tap(); app.buttons["tourApplicationChoice"].tap()
        XCTAssertFalse(app.switches["来源应用已退出后台"].exists)
        XCTAssertFalse(app.switches["已了解暂存方式，并保留 WCMigrate"].exists)
        shot("tour-03-staging")
        XCTAssertEqual(app.staticTexts["tourTitle"].label, "最后才检查并暂存")
        app.buttons["检查并暂存"].tap()
        shot("tour-04-finished")
        app.buttons["finishTour"].tap()
        XCTAssertTrue(app.buttons["sourceInstance"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["sourceInstance"].label.contains("选择来源"))
        XCTAssertFalse(app.buttons["nextStep"].isEnabled)
        XCTAssertFalse(app.staticTexts["stayOnOperationPage"].exists)
    }
    func testProductTourNextButtonCompletesEveryStep() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo", "-ui-no-selection", "-ui-onboarding"]; app.launch()
        XCTAssertTrue(app.buttons["tourNext"].waitForExistence(timeout: 15))
        for step in 1...19 {
            XCTAssertTrue(app.buttons["tourNext"].waitForExistence(timeout: 5), "缺少下一步：第 \(step) 步")
            app.buttons["tourNext"].tap()
        }
        XCTAssertTrue(app.buttons["finishTour"].waitForExistence(timeout: 5))
        shot("tour-next-button-finish")
        app.buttons["finishTour"].tap()
        let reset = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS %@", "选择来源"), object: app.buttons["sourceInstance"])
        XCTAssertEqual(XCTWaiter.wait(for: [reset], timeout: 5), .completed)
        XCTAssertFalse(app.buttons["nextStep"].isEnabled)
        app.tabBars.buttons["设置"].tap(); app.buttons["replayOnboarding"].tap()
        app.buttons["tourNext"].tap()
        XCTAssertTrue(app.buttons["tourApplicationChoice"].waitForExistence(timeout: 5))
        app.buttons["skipOnboarding"].tap()
        XCTAssertTrue(app.buttons["sourceInstance"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["tourNext"].exists)
    }
    func testProductTourSkipReplayAndSeparatePages() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["-ui-demo", "-ui-no-selection", "-ui-onboarding"]; app.launch()
        XCTAssertTrue(app.buttons["skipOnboarding"].waitForExistence(timeout: 15)); app.buttons["skipOnboarding"].tap()
        XCTAssertFalse(app.buttons["createStaging"].exists)
        XCTAssertFalse(app.buttons["saveConfigurationChooseApp"].exists)
        app.tabBars.buttons["插件配置"].tap()
        XCTAssertTrue(app.buttons["saveConfigurationChooseApp"].exists)
        XCTAssertFalse(app.buttons["sourceInstance"].exists)
        app.tabBars.buttons["数据暂存"].tap(); app.buttons["createStaging"].tap()
        XCTAssertFalse(app.buttons["检查并暂存"].isEnabled)
        shot("tour-05-real-staging")
        app.tabBars.buttons["设置"].tap(); app.buttons["replayOnboarding"].tap()
        XCTAssertTrue(app.staticTexts["tourTitle"].waitForExistence(timeout: 5))
        app.buttons["skipOnboarding"].tap()
        XCTAssertTrue(app.buttons["sourceInstance"].exists)
    }

}
