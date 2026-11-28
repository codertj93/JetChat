//
//  JetChatUITests.swift
//  JetChatUITests
//
//  Created by iOS.Jet on 2019/2/27.
//  Copyright © 2019 Jett. All rights reserved.
//

import XCTest

class JetChatUITests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launch()
    }

    override func tearDown() {
        app = nil
    }

    func testMainTabsAndMomentsLoadWithoutCrash() throws {
        try skipDuoMultiDisplayAutomationIfNeeded()
        let tabBar = app.tabBars.firstMatch
        XCTAssertTrue(tabBar.waitForExistence(timeout: 5))

        for title in ["群组", "好友", "我", "会话"] {
            let button = tabBar.buttons[title]
            XCTAssertTrue(button.waitForExistence(timeout: 2))
            button.tap()
        }

        tabBar.buttons["我"].tap()
        let momentsEntry = app.staticTexts["朋友圈"]
        XCTAssertTrue(momentsEntry.waitForExistence(timeout: 3))
        momentsEntry.tap()

        let collectionView = app.collectionViews.firstMatch
        XCTAssertTrue(collectionView.waitForExistence(timeout: 5))
        collectionView.swipeUp()
        collectionView.swipeUp()
        XCTAssertTrue(app.staticTexts["朋友圈"].exists)
    }

    func testSendingChatMessageDoesNotCrash() throws {
        try skipDuoMultiDisplayAutomationIfNeeded()
        let tabBar = app.tabBars.firstMatch
        XCTAssertTrue(tabBar.waitForExistence(timeout: 5))
        tabBar.buttons["好友"].tap()

        let firstContact = app.tables.cells.firstMatch
        if !firstContact.waitForExistence(timeout: 2) {
            let addButton = app.buttons["添加好友"]
            if addButton.waitForExistence(timeout: 2) {
                addButton.tap()
            }
        }
        guard firstContact.waitForExistence(timeout: 5) else {
            XCTFail("缺少可用的好友会话测试数据")
            return
        }
        firstContact.tap()

        let sendMsgButton = app.buttons["发消息"]
        if sendMsgButton.waitForExistence(timeout: 3) {
            sendMsgButton.tap()
        }

        let input = app.textViews.firstMatch
        XCTAssertTrue(input.waitForExistence(timeout: 5))
        input.tap()

        let message = "性能回归消息"
        input.typeText(message + "\n")
        XCTAssertTrue(app.staticTexts[message].waitForExistence(timeout: 5))
    }

    private func skipDuoMultiDisplayAutomationIfNeeded() throws {
        let model = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? ""
        if model.hasPrefix("iPhone19") {
            // Duo 模拟器的双屏辅助树不会把业务 App 暴露给当前 XCUITest 进程；
            // Duo 的启动和布局改由构建、截图及手工折叠态回归覆盖。
            throw XCTSkip("iPhone Duo 多屏模拟器不支持当前 XCUITest 辅助树")
        }
    }

}
