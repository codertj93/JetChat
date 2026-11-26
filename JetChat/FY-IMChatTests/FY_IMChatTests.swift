//
//  MK_LWalletTests.swift
//  FY-JetChatTests
//
//  Created by iOS.Jet on 2019/2/27.
//  Copyright © 2019 Jett.Jet. All rights reserved.
//

import XCTest
@testable import JetChat

class FY_IMChatTests: XCTestCase {

    override func setUp() {
        // Put setup code here. This method is called before the invocation of each test method in the class.
    }

    override func tearDown() {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    func testLegacySampleImageUsesBundledFallback() {
        let image = FYDemoImageCatalog.localImage(
            for: "http://img2.woyaogexing.com/2022/04/28/demo!400x400.jpeg",
            style: .content
        )
        XCTAssertNotNil(image)
    }

    func testSceneLifecycleIsConfigured() {
        let manifest = Bundle.main.object(forInfoDictionaryKey: "UIApplicationSceneManifest")
            as? [String: Any]
        XCTAssertNotNil(manifest)

        let configurations = manifest?["UISceneConfigurations"] as? [String: Any]
        let applicationConfigurations = configurations?["UIWindowSceneSessionRoleApplication"]
            as? [[String: Any]]
        XCTAssertEqual(applicationConfigurations?.count, 1)
        XCTAssertNotNil(applicationConfigurations?.first?["UISceneDelegateClassName"])
    }

    func testWidgetDeepLinkSchemeIsConfigured() {
        let urlTypes = Bundle.main.object(forInfoDictionaryKey: "CFBundleURLTypes")
            as? [[String: Any]]
        let schemes = urlTypes?
            .compactMap { $0["CFBundleURLSchemes"] as? [String] }
            .flatMap { $0 }

        XCTAssertTrue(schemes?.contains("jetchat") == true)
    }

    func testMediaLayoutPreservesWideAspectRatio() {
        let size = FYMediaLayout.displaySize(
            imageURL: "https://example.com/video_1920x1080.mp4",
            availableWidth: 375
        )
        XCTAssertEqual(size.width / size.height, 16.0 / 9.0, accuracy: 0.02)
    }

    func testMediaLayoutCapsPortraitHeight() {
        let size = FYMediaLayout.displaySize(
            imageURL: "https://example.com/photo_900x1600.jpg",
            availableWidth: 375
        )
        XCTAssertLessThanOrEqual(size.height, 320)
        XCTAssertEqual(size.width / size.height, 9.0 / 16.0, accuracy: 0.02)
    }
}
