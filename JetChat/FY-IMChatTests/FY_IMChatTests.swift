//
//  MK_LWalletTests.swift
//  FY-JetChatTests
//
//  Created by iOS.Jet on 2019/2/27.
//  Copyright © 2019 Jett.Jet. All rights reserved.
//

import XCTest
import RxSwift
@testable import JetChat

class FY_IMChatTests: XCTestCase {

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

    func testMessageRowLayoutIsStableAndRespondsToWidth() {
        FYMessageRowLayout.clearCache()
        let message = FYMessageItem()
        message.messageId = 42
        message.chatId = 10000
        message.msgType = 1
        message.sendType = 1
        message.message = String(repeating: "性能优化需要稳定且可验证的布局结果。", count: 12)

        let firstHeight = FYMessageRowLayout.rowHeight(for: message, availableWidth: 375)
        let cachedHeight = FYMessageRowLayout.rowHeight(for: message, availableWidth: 375)
        let wideHeight = FYMessageRowLayout.rowHeight(for: message, availableWidth: 900)

        XCTAssertEqual(firstHeight, cachedHeight, accuracy: 0.01)
        XCTAssertLessThanOrEqual(wideHeight, firstHeight)
    }

    func testMessageRowLayoutKeepsMediaAspectContract() {
        let message = FYMessageItem()
        message.messageId = 43
        message.msgType = 2
        message.sendType = 0
        message.image = "https://example.com/photo_1920x1080.jpg"

        let height = FYMessageRowLayout.rowHeight(for: message, availableWidth: 375)
        let mediaSize = FYMediaLayout.displaySize(
            imageURL: message.image,
            availableWidth: 375
        )

        XCTAssertEqual(height, FYMediaLayout.rowHeight(
            mediaHeight: mediaSize.height,
            sendType: message.sendType
        ), accuracy: 0.01)
    }

    func testMomentFeedLoaderLoadsBundlePage() async throws {
        let moments = try await FYMomentFeedLoader().load(resource: "moments1")
        XCTAssertFalse(moments.isEmpty)
    }

    func testMomentFeedLoaderRejectsMissingPage() async {
        do {
            _ = try await FYMomentFeedLoader().load(resource: "missing_moments")
            XCTFail("缺失资源应抛出明确错误")
        } catch let error as FYMomentFeedLoaderError {
            guard case .resourceNotFound = error else {
                return XCTFail("错误类型不符合预期")
            }
        } catch {
            XCTFail("错误类型不符合预期：\(error)")
        }
    }

    func testMomentDerivedLayoutInvalidatesAfterMutation() {
        let moment = FYMomentInfo()
        moment.limage = "one.jpg,two.jpg"
        XCTAssertEqual(moment.images, ["one.jpg", "two.jpg"])

        moment.limage = "three.jpg"
        XCTAssertEqual(moment.images, ["three.jpg"])

        moment.content = "短文本"
        let shortHeight = moment.textHeight
        moment.content = String(repeating: "长文本内容", count: 80)
        XCTAssertGreaterThan(moment.textHeight, shortHeight)

        let emptyCommentHeight = moment.contentHeight
        let comment = FYCommentInfo()
        comment.person = "测试用户"
        comment.comment = "新增评论"
        moment.comments.append(comment)
        XCTAssertGreaterThan(moment.contentHeight, emptyCommentHeight)
    }

    func testSessionListViewModelTransformEmitsInitialState() {
        let viewModel = FYSesstionListViewModel()
        let refreshSubject = PublishSubject<Void>()
        let input = FYSesstionListViewModel.Input(
            refreshTrigger: refreshSubject.asObservable(),
            readAllTrigger: .never(),
            deleteChatTrigger: .never(),
            clearBadgeTrigger: .never()
        )
        let output = viewModel.transform(input: input)
        var receivedBadge: String? = "sentinel"
        var isClearButtonVisible: Bool? = nil

        let badgeDisposable = output.unreadBadge.drive(onNext: { badge in
            receivedBadge = badge
        })
        let clearDisposable = output.isClearButtonVisible.drive(onNext: { visible in
            isClearButtonVisible = visible
        })

        XCTAssertNotEqual(receivedBadge, "sentinel")
        XCTAssertNotNil(isClearButtonVisible)

        badgeDisposable.dispose()
        clearDisposable.dispose()
    }

    func testContactsViewModelTransformEmitsInitialState() {
        let viewModel = FYContactsViewModel()
        let input = FYContactsViewModel.Input(
            refreshTrigger: .never(),
            addContactTrigger: .never(),
            deleteAllContactsTrigger: .never()
        )
        let output = viewModel.transform(input: input)
        var contactCount: Int? = nil

        let disposable = output.contacts.drive(onNext: { list in
            contactCount = list.count
        })

        XCTAssertNotNil(contactCount)
        disposable.dispose()
    }

    func testChatRoomListViewModelTransformEmitsInitialState() {
        let viewModel = FYChatRoomListViewModel()
        let input = FYChatRoomListViewModel.Input(
            refreshTrigger: .never(),
            addGroupTrigger: .never(),
            deleteAllGroupsTrigger: .never()
        )
        let output = viewModel.transform(input: input)
        var groupCount: Int? = nil

        let disposable = output.groups.drive(onNext: { list in
            groupCount = list.count
        })

        XCTAssertNotNil(groupCount)
        disposable.dispose()
    }
}
