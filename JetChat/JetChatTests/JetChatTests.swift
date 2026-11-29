//
//  JetChatTests.swift
//  JetChatTests
//
//  Created by iOS.Jet on 2019/2/27.
//  Copyright © 2019 Jett. All rights reserved.
//

import XCTest
import RxSwift
import RxCocoa
@testable import JetChat

class JetChatTests: XCTestCase {

    func testLegacySampleImageUsesBundledFallback() {
        let image = DemoImageCatalog.localImage(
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
        let size = MediaLayout.displaySize(
            imageURL: "https://example.com/video_1920x1080.mp4",
            availableWidth: 375
        )
        XCTAssertEqual(size.width / size.height, 16.0 / 9.0, accuracy: 0.02)
    }

    func testMediaLayoutCapsPortraitHeight() {
        let size = MediaLayout.displaySize(
            imageURL: "https://example.com/photo_900x1600.jpg",
            availableWidth: 375
        )
        XCTAssertLessThanOrEqual(size.height, 320)
        XCTAssertEqual(size.width / size.height, 9.0 / 16.0, accuracy: 0.02)
    }

    func testMessageRowLayoutIsStableAndRespondsToWidth() {
        MessageRowLayout.clearCache()
        let message = MessageItem()
        message.messageId = 42
        message.chatId = 10000
        message.msgType = 1
        message.sendType = 1
        message.message = String(repeating: "性能优化需要稳定且可验证的布局结果。", count: 12)

        let firstHeight = MessageRowLayout.rowHeight(for: message, availableWidth: 375)
        let cachedHeight = MessageRowLayout.rowHeight(for: message, availableWidth: 375)
        let wideHeight = MessageRowLayout.rowHeight(for: message, availableWidth: 900)

        XCTAssertEqual(firstHeight, cachedHeight, accuracy: 0.01)
        XCTAssertLessThanOrEqual(wideHeight, firstHeight)
    }

    func testMessageRowLayoutKeepsMediaAspectContract() {
        let message = MessageItem()
        message.messageId = 43
        message.msgType = 2
        message.sendType = 0
        message.image = "https://example.com/photo_1920x1080.jpg"

        let height = MessageRowLayout.rowHeight(for: message, availableWidth: 375)
        let mediaSize = MediaLayout.displaySize(
            imageURL: message.image,
            availableWidth: 375
        )

        XCTAssertEqual(height, MediaLayout.rowHeight(
            mediaHeight: mediaSize.height,
            sendType: message.sendType
        ), accuracy: 0.01)
    }

    func testMomentFeedLoaderLoadsBundlePage() async throws {
        let moments = try await MomentFeedLoader().load(resource: "moments1")
        XCTAssertFalse(moments.isEmpty)
    }

    func testMomentFeedLoaderRejectsMissingPage() async {
        do {
            _ = try await MomentFeedLoader().load(resource: "missing_moments")
            XCTFail("缺失资源应抛出明确错误")
        } catch let error as MomentFeedLoaderError {
            guard case .resourceNotFound = error else {
                return XCTFail("错误类型不符合预期")
            }
        } catch {
            XCTFail("错误类型不符合预期：\(error)")
        }
    }

    func testMomentDerivedLayoutInvalidatesAfterMutation() {
        let moment = MomentInfo()
        moment.limage = "one.jpg,two.jpg"
        XCTAssertEqual(moment.images, ["one.jpg", "two.jpg"])

        moment.limage = "three.jpg"
        XCTAssertEqual(moment.images, ["three.jpg"])

        moment.content = "短文本"
        let shortHeight = moment.textHeight
        moment.content = String(repeating: "长文本内容", count: 80)
        XCTAssertGreaterThan(moment.textHeight, shortHeight)

        let emptyCommentHeight = moment.contentHeight
        let comment = CommentInfo()
        comment.person = "测试用户"
        comment.comment = "新增评论"
        moment.comments.append(comment)
        XCTAssertGreaterThan(moment.contentHeight, emptyCommentHeight)
    }

    func testSessionListViewModelTransformEmitsInitialState() {
        let viewModel = ConversationListViewModel()
        let refreshSubject = PublishSubject<Void>()
        let input = ConversationListViewModel.Input(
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
        let viewModel = ContactListViewModel()
        let input = ContactListViewModel.Input(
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
        let viewModel = GroupListViewModel()
        let input = GroupListViewModel.Input(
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

    func testMomentsViewModelTransformAndMutations() {
        let viewModel = MomentsViewModel()
        let refreshSubject = PublishSubject<Void>()
        let deleteSubject = PublishSubject<Int>()
        let likeSubject = PublishSubject<(momentId: Int, userName: String)>()
        let commentSubject = PublishSubject<(momentId: Int, comment: CommentInfo)>()

        let input = MomentsViewModel.Input(
            refreshTrigger: refreshSubject.asObservable(),
            loadMoreTrigger: .never(),
            deleteMomentTrigger: deleteSubject.asObservable(),
            likeTrigger: likeSubject.asObservable(),
            commentTrigger: commentSubject.asObservable()
        )
        let output = viewModel.transform(input: input)
        let disposeBag = DisposeBag()

        var latestMoments: [MomentInfo] = []
        let expectation = expectation(description: "加载朋友圈成功")
        var fulfilled = false

        output.moments
            .drive(onNext: { items in
                latestMoments = items
                if !items.isEmpty && !fulfilled {
                    fulfilled = true
                    expectation.fulfill()
                }
            })
            .disposed(by: disposeBag)

        refreshSubject.onNext(())
        waitForExpectations(timeout: 5.0)

        XCTAssertFalse(latestMoments.isEmpty)

        if let firstMoment = latestMoments.first {
            let targetId = firstMoment.id
            likeSubject.onNext((momentId: targetId, userName: "测试点赞人"))
            XCTAssertTrue(firstMoment.comments.contains { $0.person == "测试点赞人" && $0.comment == "👍" })

            let comment = CommentInfo()
            comment.person = "评论人"
            comment.comment = "单元测试评论"
            commentSubject.onNext((momentId: targetId, comment: comment))
            XCTAssertTrue(firstMoment.comments.contains { $0.person == "评论人" })

            deleteSubject.onNext(targetId)
            XCTAssertFalse(latestMoments.contains { $0.id == targetId })
        }
    }

    func testContactsInfoViewModelTransform() {
        let model = MessageChatModel()
        model.name = "张三"
        model.nickName = "三哥"
        model.uid = 12345
        model.chatType = 1
        let viewModel = ContactDetailViewModel()

        let chatModelSubject = BehaviorSubject<MessageChatModel?>(value: model)
        let messageTrigger = PublishSubject<Void>()
        let remarkTrigger = PublishSubject<Void>()
        let input = ContactDetailViewModel.Input(
            chatModel: chatModelSubject.asObservable(),
            sendMessageTrigger: messageTrigger.asObservable(),
            editRemarkTrigger: remarkTrigger.asObservable()
        )
        let output = viewModel.transform(input: input)
        let disposeBag = DisposeBag()

        var receivedChatModel: MessageChatModel?
        var receivedRemarkModel: MessageChatModel?
        var receivedInfoModel: MessageChatModel?
        var receivedMenuItems: [String] = []

        output.chatModel
            .drive(onNext: { info in
                receivedInfoModel = info
            })
            .disposed(by: disposeBag)

        output.menuItems
            .drive(onNext: { items in
                receivedMenuItems = items
            })
            .disposed(by: disposeBag)

        output.navigateToChat
            .emit(onNext: { chat in
                receivedChatModel = chat
            })
            .disposed(by: disposeBag)

        output.navigateToEditRemark
            .emit(onNext: { chat in
                receivedRemarkModel = chat
            })
            .disposed(by: disposeBag)

        XCTAssertEqual(receivedInfoModel?.uid, 12345)
        XCTAssertEqual(receivedMenuItems.count, 1)

        messageTrigger.onNext(())
        XCTAssertEqual(receivedChatModel?.uid, 12345)

        remarkTrigger.onNext(())
        XCTAssertEqual(receivedRemarkModel?.nickName, "三哥")
    }

    func testEditChatInfoViewModelValidationAndSave() {
        let model = MessageChatModel()
        model.name = "李四"
        model.nickName = "四弟"
        model.uid = 67890
        let viewModel = EditRemarkViewModel()

        let chatModelSubject = BehaviorSubject<MessageChatModel?>(value: model)
        let textInputSubject = BehaviorSubject<String>(value: "四弟")
        let saveTrigger = PublishSubject<Void>()
        let input = EditRemarkViewModel.Input(
            chatModel: chatModelSubject.asObservable(),
            textInput: textInputSubject.asObservable(),
            saveTrigger: saveTrigger.asObservable()
        )
        let output = viewModel.transform(input: input)
        let disposeBag = DisposeBag()

        var isSaveEnabled: Bool = false
        var saveSucceeded: Bool = false
        var initialText: String?

        output.initialText
            .drive(onNext: { text in
                initialText = text
            })
            .disposed(by: disposeBag)

        output.isSaveEnabled
            .drive(onNext: { enabled in
                isSaveEnabled = enabled
            })
            .disposed(by: disposeBag)

        let exp = expectation(description: "保存完成")
        output.saveSuccess
            .emit(onNext: {
                saveSucceeded = true
                exp.fulfill()
            })
            .disposed(by: disposeBag)

        XCTAssertEqual(initialText, "四弟")
        XCTAssertTrue(isSaveEnabled)

        // 空白文本时不可保存
        textInputSubject.onNext("   ")
        XCTAssertFalse(isSaveEnabled)

        // 合法备注
        textInputSubject.onNext("新备注")
        XCTAssertTrue(isSaveEnabled)

        saveTrigger.onNext(())
        waitForExpectations(timeout: 2.0)
        XCTAssertTrue(saveSucceeded)
    }

    func testMessageForwardViewModelTransform() {
        let viewModel = MessageForwardViewModel()
        let styleSubject = BehaviorSubject<ForwardStyle>(value: .friend)
        let selectSubject = PublishSubject<MessageChatModel>()
        let sendForwardSubject = PublishSubject<MessageItem?>()

        let input = MessageForwardViewModel.Input(
            forwardStyle: styleSubject.asObservable(),
            selectTarget: selectSubject.asObservable(),
            sendForwardTrigger: sendForwardSubject.asObservable()
        )
        let output = viewModel.transform(input: input)
        let disposeBag = DisposeBag()

        var loadedTargets: [MessageChatModel] = []
        var forwardSuccessTriggered = false
        var isSendButtonVisible = false

        output.targets
            .drive(onNext: { targets in
                loadedTargets = targets
            })
            .disposed(by: disposeBag)

        output.isSendButtonVisible
            .drive(onNext: { visible in
                isSendButtonVisible = visible
            })
            .disposed(by: disposeBag)

        output.forwardSuccess
            .emit(onNext: {
                forwardSuccessTriggered = true
            })
            .disposed(by: disposeBag)

        XCTAssertFalse(isSendButtonVisible)

        let target = MessageChatModel()
        target.uid = 8888
        selectSubject.onNext(target)
        XCTAssertTrue(isSendButtonVisible)

        let msg = MessageItem()
        msg.message = "测试转发"
        sendForwardSubject.onNext(msg)

        let exp = expectation(description: "转发完成")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            exp.fulfill()
        }
        waitForExpectations(timeout: 2.0)
        XCTAssertTrue(forwardSuccessTriggered)
    }

    func testMineViewModelTransformRoutes() {
        let viewModel = ProfileViewModel()
        let momentsTrigger = PublishSubject<Void>()
        let settingsTrigger = PublishSubject<Void>()
        let authorTrigger = PublishSubject<Void>()

        let input = ProfileViewModel.Input(
            selectMomentsTrigger: momentsTrigger.asObservable(),
            selectSettingsTrigger: settingsTrigger.asObservable(),
            selectAuthorTrigger: authorTrigger.asObservable()
        )
        let output = viewModel.transform(input: input)
        let disposeBag = DisposeBag()

        var navigatedMoments = false
        var navigatedSettings = false
        var authorURL: URL?

        output.navigateToMoments
            .emit(onNext: { navigatedMoments = true })
            .disposed(by: disposeBag)

        output.navigateToSettings
            .emit(onNext: { navigatedSettings = true })
            .disposed(by: disposeBag)

        output.openAuthorURL
            .emit(onNext: { url in authorURL = url })
            .disposed(by: disposeBag)

        momentsTrigger.onNext(())
        XCTAssertTrue(navigatedMoments)

        settingsTrigger.onNext(())
        XCTAssertTrue(navigatedSettings)

        authorTrigger.onNext(())
        XCTAssertEqual(authorURL?.absoluteString, "https://github.com/codertj93")
    }

    func testSettingViewModelTransform() {
        let viewModel = SettingsViewModel()
        let refreshTrigger = PublishSubject<Void>()
        let clearCacheTrigger = PublishSubject<Void>()

        let input = SettingsViewModel.Input(
            refreshTrigger: refreshTrigger.asObservable(),
            clearCacheTrigger: clearCacheTrigger.asObservable()
        )
        let output = viewModel.transform(input: input)
        let disposeBag = DisposeBag()

        var versionString: String?
        var clearCacheSuccess = false

        output.versionText
            .drive(onNext: { ver in
                versionString = ver
            })
            .disposed(by: disposeBag)

        output.clearCacheSuccess
            .emit(onNext: {
                clearCacheSuccess = true
            })
            .disposed(by: disposeBag)

        refreshTrigger.onNext(())

        let exp = expectation(description: "获取设置快照")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            exp.fulfill()
        }
        waitForExpectations(timeout: 2.0)
        XCTAssertNotNil(versionString)

        clearCacheTrigger.onNext(())
        let exp2 = expectation(description: "清除缓存完成")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            exp2.fulfill()
        }
        waitForExpectations(timeout: 2.0)
        XCTAssertTrue(clearCacheSuccess)
    }

    func testThemeSelectionViewModelTransform() {
        let viewModel = ThemeSelectionViewModel()
        let initialTrigger = PublishSubject<Void>()
        let selectModeTrigger = PublishSubject<AppThemeMode>()

        let input = ThemeSelectionViewModel.Input(
            initialTrigger: initialTrigger.asObservable(),
            selectModeTrigger: selectModeTrigger.asObservable()
        )
        let output = viewModel.transform(input: input)
        let disposeBag = DisposeBag()

        var currentMode: AppThemeMode?
        var modeChanged: AppThemeMode?

        output.currentMode
            .drive(onNext: { mode in
                currentMode = mode
            })
            .disposed(by: disposeBag)

        output.modeChanged
            .emit(onNext: { mode in
                modeChanged = mode
            })
            .disposed(by: disposeBag)

        initialTrigger.onNext(())
        XCTAssertNotNil(currentMode)

        selectModeTrigger.onNext(.dark)
        XCTAssertEqual(modeChanged, .dark)
        XCTAssertEqual(currentMode, .dark)

        // 还原回 system 模式
        selectModeTrigger.onNext(.system)
        XCTAssertEqual(currentMode, .system)
    }

    func testScanQRCodeViewModelTransform() {
        let viewModel = ScannerViewModel()
        let scannedCodeTrigger = PublishSubject<String>()

        let input = ScannerViewModel.Input(
            scannedCodeTrigger: scannedCodeTrigger.asObservable()
        )
        let output = viewModel.transform(input: input)
        let disposeBag = DisposeBag()

        var receivedResult: ScannerResult?

        output.scanResult
            .emit(onNext: { result in
                receivedResult = result
            })
            .disposed(by: disposeBag)

        scannedCodeTrigger.onNext("https://github.com/codertj93")
        XCTAssertEqual(receivedResult, .openURL(URL(string: "https://github.com/codertj93")!))

        scannedCodeTrigger.onNext("www.google.com")
        XCTAssertEqual(receivedResult, .openURL(URL(string: "https://www.google.com")!))

        scannedCodeTrigger.onNext("普通纯文本内容")
        XCTAssertEqual(receivedResult, .message("普通纯文本内容"))
    }

    // MARK: - Clean Architecture (App Layer) Tests

    func testCleanArchitectureRecordMappers() {
        let contact = Contact(id: 101, name: "王五", nickName: "小五", avatar: "avatar.png", chatType: 1)
        let chatModel = RecordMappers.mapToChatModel(from: contact)
        XCTAssertEqual(chatModel.uid, 101)
        XCTAssertEqual(chatModel.name, "王五")
        XCTAssertEqual(chatModel.nickName, "小五")

        let mappedContact = RecordMappers.mapToContact(from: chatModel)
        XCTAssertEqual(mappedContact.id, 101)
        XCTAssertEqual(mappedContact.displayName, "小五")

        let message = Message(id: 501, chatId: 101, content: "你好呀", type: .text, direction: .outgoing)
        let item = RecordMappers.mapToMessageItem(from: message)
        XCTAssertEqual(item.messageId, 501)
        XCTAssertEqual(item.chatId, 101)
        XCTAssertEqual(item.message, "你好呀")

        let mappedMessage = RecordMappers.mapToMessage(from: item)
        XCTAssertEqual(mappedMessage.id, 501)
        XCTAssertEqual(mappedMessage.content, "你好呀")

        let conversation = RecordMappers.mapToConversation(from: item)
        XCTAssertEqual(conversation.chatId, 101)
        XCTAssertEqual(conversation.subtitle, "你好呀")
    }

    func testCleanConversationListViewModel() {
        let viewModel = ConversationListViewModel()
        let input = ConversationListViewModel.Input(
            refreshTrigger: .never(),
            readAllTrigger: .never(),
            deleteChatTrigger: .never(),
            clearBadgeTrigger: .never()
        )
        let output = viewModel.transform(input: input)
        let disposeBag = DisposeBag()

        var receivedConversations: [Conversation]?
        output.conversations
            .drive(onNext: { list in
                receivedConversations = list
            })
            .disposed(by: disposeBag)

        XCTAssertNotNil(receivedConversations)
    }

    func testCleanContactListViewModel() {
        let viewModel = ContactListViewModel()
        let input = ContactListViewModel.Input(
            refreshTrigger: .never(),
            addContactTrigger: .never(),
            deleteAllContactsTrigger: .never()
        )
        let output = viewModel.transform(input: input)
        let disposeBag = DisposeBag()

        var receivedContacts: [Contact]?
        output.domainContacts
            .drive(onNext: { list in
                receivedContacts = list
            })
            .disposed(by: disposeBag)

        XCTAssertNotNil(receivedContacts)
    }

    func testCleanContactDetailViewModel() {
        let contact = Contact(id: 777, name: "测试好友", nickName: "好友昵称")
        let viewModel = ContactDetailViewModel(initialContact: contact)

        let msgTrigger = PublishSubject<Void>()
        let remarkTrigger = PublishSubject<Void>()
        let input = ContactDetailViewModel.Input(
            contactId: .never(),
            sendMessageTrigger: msgTrigger.asObservable(),
            editRemarkTrigger: remarkTrigger.asObservable()
        )
        let output = viewModel.transform(input: input)
        let disposeBag = DisposeBag()

        var currentContact: Contact?
        var chatNavigated = false
        var remarkNavigated = false

        output.contact
            .drive(onNext: { c in currentContact = c })
            .disposed(by: disposeBag)

        output.navigateToChat
            .emit(onNext: { _ in chatNavigated = true })
            .disposed(by: disposeBag)

        output.navigateToEditRemark
            .emit(onNext: { _ in remarkNavigated = true })
            .disposed(by: disposeBag)

        XCTAssertEqual(currentContact?.id, 777)

        msgTrigger.onNext(())
        XCTAssertTrue(chatNavigated)

        remarkTrigger.onNext(())
        XCTAssertTrue(remarkNavigated)
    }

    func testCleanChatViewModel() {
        let contact = Contact(id: 888, name: "聊天对象")
        let viewModel = ChatViewModel(targetContact: contact)

        let sendTextTrigger = PublishSubject<String>()
        let input = ChatViewModel.Input(
            refreshTrigger: .never(),
            sendTextTrigger: sendTextTrigger.asObservable(),
            sendImageTrigger: .never(),
            sendVideoTrigger: .never()
        )
        let output = viewModel.transform(input: input)
        let disposeBag = DisposeBag()

        var title: String?
        var messageSent = false

        output.targetTitle
            .drive(onNext: { t in title = t })
            .disposed(by: disposeBag)

        output.messageSent
            .emit(onNext: { messageSent = true })
            .disposed(by: disposeBag)

        XCTAssertEqual(title, "聊天对象")

        sendTextTrigger.onNext("架构升级测试消息")

        let exp = expectation(description: "消息已发送")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            exp.fulfill()
        }
        waitForExpectations(timeout: 2.0)
        XCTAssertTrue(messageSent)
    }

    func testCleanScannerViewModel() {
        let viewModel = ScannerViewModel()
        let scanTrigger = PublishSubject<String>()
        let input = ScannerViewModel.Input(scannedCodeTrigger: scanTrigger.asObservable())
        let output = viewModel.transform(input: input)
        let disposeBag = DisposeBag()

        var parsedResult: ScannerResult?

        output.scanResult
            .emit(onNext: { res in parsedResult = res })
            .disposed(by: disposeBag)

        scanTrigger.onNext("https://example.com")
        XCTAssertEqual(parsedResult, .openURL(URL(string: "https://example.com")!))

        scanTrigger.onNext("纯文本提示")
        XCTAssertEqual(parsedResult, .message("纯文本提示"))
    }

    func testCleanThemeSelectionViewModel() {
        let viewModel = ThemeSelectionViewModel()
        let selectTrigger = PublishSubject<AppThemeMode>()
        let input = ThemeSelectionViewModel.Input(
            initialTrigger: .just(()),
            selectModeTrigger: selectTrigger.asObservable()
        )
        let output = viewModel.transform(input: input)
        let disposeBag = DisposeBag()

        var currentMode: AppThemeMode?
        output.currentMode
            .drive(onNext: { mode in currentMode = mode })
            .disposed(by: disposeBag)

        XCTAssertNotNil(currentMode)

        var changedMode: AppThemeMode?
        output.modeChanged
            .emit(onNext: { mode in changedMode = mode })
            .disposed(by: disposeBag)

        selectTrigger.onNext(.dark)
        XCTAssertEqual(changedMode, .dark)
        

        // 复原为系统模式
        selectTrigger.onNext(.system)
        
    }

    func testCleanEditRemarkViewModel() {
        let contact = Contact(id: 999, name: "原始名称", nickName: "旧备注")
        let viewModel = EditRemarkViewModel(contact: contact)
        let remarkText = BehaviorSubject<String>(value: "新备注名")
        let saveTrigger = PublishSubject<Void>()

        let input = EditRemarkViewModel.Input(
            textInput: remarkText.asObservable(),
            saveTrigger: saveTrigger.asObservable()
        )
        let output = viewModel.transform(input: input)
        let disposeBag = DisposeBag()

        var isSaveEnabled: Bool?
        output.isSaveEnabled
            .drive(onNext: { enabled in isSaveEnabled = enabled })
            .disposed(by: disposeBag)

        XCTAssertEqual(isSaveEnabled, true)

        var saved = false
        output.saveSuccess
            .emit(onNext: { saved = true })
            .disposed(by: disposeBag)

        saveTrigger.onNext(())
        let exp = expectation(description: "保存备注")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            exp.fulfill()
        }
        waitForExpectations(timeout: 2.0)
        XCTAssertTrue(saved)
    }

    func testCleanSettingsViewModel() {
        let viewModel = SettingsViewModel()
        let input = SettingsViewModel.Input(
            refreshTrigger: .just(()),
            clearCacheTrigger: .never()
        )
        let output = viewModel.transform(input: input)
        let disposeBag = DisposeBag()

        var ver: String?
        output.versionText
            .drive(onNext: { v in ver = v })
            .disposed(by: disposeBag)

        let exp = expectation(description: "加载设置项")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            exp.fulfill()
        }
        waitForExpectations(timeout: 2.0)
        XCTAssertNotNil(ver)
    }

    func testGroupListViewModel() {
        let viewModel = GroupListViewModel()
        let input = GroupListViewModel.Input(
            refreshTrigger: .just(()),
            addGroupTrigger: .never(),
            deleteAllGroupsTrigger: .never()
        )
        let output = viewModel.transform(input: input)
        let disposeBag = DisposeBag()

        var groups: [MessageChatModel]?
        output.groups
            .drive(onNext: { g in groups = g })
            .disposed(by: disposeBag)

        XCTAssertNotNil(groups)
    }

    func testDesignTokensAndComponents() {
        XCTAssertEqual(DesignTokens.Spacing.sm, 8)
        XCTAssertEqual(DesignTokens.Spacing.lg, 16)
        XCTAssertEqual(DesignTokens.CornerRadius.bubble, 6)

        let appContainer = AppContainer.shared
        XCTAssertNotNil(appContainer.contactRepository)
        XCTAssertNotNil(appContainer.conversationRepository)
        XCTAssertNotNil(appContainer.messageRepository)
        XCTAssertNotNil(appContainer.groupRepository)
        XCTAssertNotNil(appContainer.momentRepository)
    }

    func testL10nAndConvenientLocalization() {
        XCTAssertFalse(L10n.confirm.isEmpty)
        XCTAssertFalse(L10n.cancel.isEmpty)
        XCTAssertFalse(L10n.chat.isEmpty)
        XCTAssertFalse(L10n.group.isEmpty)
        XCTAssertFalse(L10n.contacts.isEmpty)
        XCTAssertFalse(L10n.me.isEmpty)

        // 简便快捷语法验证
        XCTAssertEqual("common_confirm".localized, AppStrings.commonConfirm)
        XCTAssertEqual(L10n.commonConfirm, AppStrings.commonConfirm)
        XCTAssertEqual(L10n.format("common_confirm"), AppStrings.commonConfirm)
    }

    func testLanguageAndThemeSwitchDoesNotResetRootWindow() {
        let dummyWindow = UIWindow(frame: UIScreen.main.bounds)
        let dummyVC = UIViewController()
        dummyWindow.rootViewController = dummyVC
        dummyWindow.makeKeyAndVisible()

        // 切换语言测试：不重置 rootViewController
        LanguageManager.manager.setCurrentLanguage(.english)
        XCTAssertTrue(dummyWindow.rootViewController === dummyVC)

        LanguageManager.manager.setCurrentLanguage(.chinese)
        XCTAssertTrue(dummyWindow.rootViewController === dummyVC)

        // 切换主题测试：不重置 rootViewController
        ThemeCenter.shared.saveSelectionTheme(mode: .light)
        XCTAssertTrue(dummyWindow.rootViewController === dummyVC)

        ThemeCenter.shared.saveSelectionTheme(mode: .system)
        XCTAssertTrue(dummyWindow.rootViewController === dummyVC)
    }

    func testChatMessageTimestampGroupingAndPreLayout() {
        MessageRowLayout.clearCache()

        let msg1 = MessageItem()
        msg1.messageId = 1001
        msg1.msgType = 1
        msg1.sendType = 0
        msg1.message = "第一条消息[微笑]"
        msg1.date = "2026-11-29 14:00:00"

        let msg2 = MessageItem()
        msg2.messageId = 1002
        msg2.msgType = 1
        msg2.sendType = 0
        msg2.message = "1分钟内的连续消息[得意]"
        msg2.date = "2026-11-29 14:01:00"

        let msg3 = MessageItem()
        msg3.messageId = 1003
        msg3.msgType = 1
        msg3.sendType = 1
        msg3.message = "10分钟后的消息"
        msg3.date = "2026-11-29 14:11:30"

        MessageRowLayout.applyTimestampGrouping(to: [msg1, msg2, msg3])

        XCTAssertTrue(msg1.showTimestamp)
        XCTAssertFalse(msg2.showTimestamp)
        XCTAssertTrue(msg3.showTimestamp)

        let fullHeaderHeight = MessageRowLayout.rowHeight(for: msg1, availableWidth: 375)
        msg1.showTimestamp = false
        let collapsedHeaderHeight = MessageRowLayout.rowHeight(for: msg1, availableWidth: 375)
        XCTAssertLessThan(collapsedHeaderHeight, fullHeaderHeight)

        let bubbleSize = MessageRowLayout.textBubbleSize(for: msg1, availableWidth: 375)
        XCTAssertGreaterThan(bubbleSize.width, 0)
        XCTAssertGreaterThan(bubbleSize.height, 0)
    }

    func testMessageViewModelDeterministicOutgoingDirection() {
        let singleChat = MessageChatModel()
        singleChat.uid = 20001
        singleChat.name = "测试好友"
        singleChat.chatType = 1

        let viewModel = MessageViewModel(chatModel: singleChat)
        let trigger = PublishSubject<Void>()
        let output = viewModel.transform(input: MessageViewModel.Input(makeMessage: trigger.asObservable()))
        let disposeBag = DisposeBag()

        var generatedMessages: [MessageItem] = []
        output.message
            .drive(onNext: { item in
                if item.msgType != nil {
                    generatedMessages.append(item)
                }
            })
            .disposed(by: disposeBag)

        // 连续发送 10 次文本消息，验证在单聊下 100% 确定性作为本人发送（sendType == 0），绝不随机翻转为对方消息
        for index in 0..<10 {
            viewModel.messageType.accept(.text)
            viewModel.content.accept("确定性发送测试 \(index)")
            trigger.onNext(())
        }

        XCTAssertEqual(generatedMessages.count, 10)
        for msg in generatedMessages {
            XCTAssertEqual(msg.sendType, 0)
            XCTAssertEqual(msg.deliveryState, .sending)
        }
    }

    func testNavPopupMenuItemAndBilingualLocalizationCoverage() {
        let menuItem = NavPopupMenuItem(
            title: AppStrings.conversationActionSingleChat,
            iconName: "ic_tabbar01_selected",
            showsSeparator: true
        )
        XCTAssertEqual(menuItem.title, AppStrings.conversationActionSingleChat)
        XCTAssertEqual(menuItem.iconName, "ic_tabbar01_selected")
        XCTAssertTrue(menuItem.showsSeparator)

        let originalLang = LanguageManager.manager.selectedLanguage ?? .chinese
        defer {
            LanguageManager.manager.setCurrentLanguage(originalLang)
        }

        LanguageManager.manager.setCurrentLanguage(.english)
        XCTAssertEqual(AppStrings.chatMessageTagImage, "[Photo]")
        XCTAssertEqual(AppStrings.chatMessageTagVideo, "[Video]")
        XCTAssertEqual(AppStrings.photoSaveImage, "Save Image")
        XCTAssertEqual(AppStrings.photoSaveVideo, "Save Video")
        XCTAssertEqual(AppStrings.scannerUnrecognizedContent, "Unrecognized QR code content")

        LanguageManager.manager.setCurrentLanguage(.chinese)
        XCTAssertEqual(AppStrings.chatMessageTagImage, "【图片】")
        XCTAssertEqual(AppStrings.chatMessageTagVideo, "【视频】")
        XCTAssertEqual(AppStrings.photoSaveImage, "保存图片")
        XCTAssertEqual(AppStrings.photoSaveVideo, "保存视频")
        XCTAssertEqual(AppStrings.scannerUnrecognizedContent, "无法识别的内容")
    }

    func testPureSwiftJTHUDAndJTProgressHUDIntegration() {
        let testContainer = UIView(frame: CGRect(x: 0, y: 0, width: 375, height: 667))

        // 1. 验证各种 Mode 初始化及指示器装配
        let hud = JTHUD.show(addedTo: testContainer, animated: false)
        XCTAssertNotNil(hud)
        XCTAssertEqual(hud.mode, .indeterminate)
        XCTAssertTrue(testContainer.subviews.contains(hud))

        // 2. 验证 HUDAssets 文件夹图片资源加载与动态配置器 JTHUDAssetImage
        XCTAssertNotNil(JTHUDAssetImage.success)
        XCTAssertNotNil(JTHUDAssetImage.failure)
        XCTAssertNotNil(JTHUDAssetImage.error)
        XCTAssertNotNil(JTHUDAssetImage.statusError)

        // 验证全局自定义图片覆盖与恢复机制
        let overrideImage = UIImage()
        JTHUDAssetImage.customSuccessImage = overrideImage
        XCTAssertEqual(JTHUDAssetImage.success, overrideImage)
        JTHUDAssetImage.customSuccessImage = nil
        XCTAssertNotNil(JTHUDAssetImage.success)

        // 3. 模式切换 (支持图片与矢量 fallback)
        hud.mode = .success(JTHUDAssetImage.success)
        XCTAssertEqual(hud.mode, .success(JTHUDAssetImage.success))

        hud.mode = .failure(JTHUDAssetImage.failure)
        XCTAssertEqual(hud.mode, .failure(JTHUDAssetImage.failure))

        hud.mode = .error(JTHUDAssetImage.error)
        XCTAssertEqual(hud.mode, .error(JTHUDAssetImage.error))

        hud.mode = .warning(JTHUDAssetImage.statusError)
        XCTAssertEqual(hud.mode, .warning(JTHUDAssetImage.statusError))

        hud.mode = .annularDeterminate
        hud.progress = 0.75
        XCTAssertEqual(hud.progress, 0.75)

        hud.mode = .determinate
        hud.progress = 0.5
        XCTAssertEqual(hud.progress, 0.5)

        hud.mode = .determinateHorizontalBar
        hud.progress = 0.3
        XCTAssertEqual(hud.progress, 0.3)

        hud.mode = .text
        hud.label.text = "测试纯文本 Toast"
        XCTAssertEqual(hud.label.text, "测试纯文本 Toast")

        let customLabel = UILabel()
        customLabel.text = "Custom"
        hud.mode = .customView(customLabel)
        XCTAssertEqual(hud.mode, .customView(customLabel))

        // 4. 样式定制与正方形模式
        hud.isSquare = true
        XCTAssertTrue(hud.isSquare)
        hud.minSize = CGSize(width: 120, height: 120)
        XCTAssertEqual(hud.minSize, CGSize(width: 120, height: 120))
        hud.contentColor = .systemYellow
        XCTAssertEqual(hud.contentColor, .systemYellow)

        testContainer.layoutIfNeeded()
        hud.layoutIfNeeded()

        // 5. 触控拦截模式测试 (blockTouches vs passThroughTouches)
        hud.interactionMode = .blockTouches
        XCTAssertTrue(hud.point(inside: CGPoint(x: 10, y: 10), with: nil))

        hud.interactionMode = .passThroughTouches
        // 点击在左上角空白区域应穿透 (返回 false)
        XCTAssertFalse(hud.point(inside: CGPoint(x: 10, y: 10), with: nil))
        // 点击在居中卡片内部应拦截 (返回 true)
        XCTAssertTrue(hud.point(inside: CGPoint(x: 187, y: 333), with: nil))

        // 6. 查找与隐藏
        let foundHud = JTHUD.hud(for: testContainer)
        XCTAssertEqual(foundHud, hud)

        let hideResult = JTHUD.hide(for: testContainer, animated: false)
        XCTAssertTrue(hideResult)
        XCTAssertNil(JTHUD.hud(for: testContainer))

        // 7. 验证 JTProgressHUD 门面调用
        JTProgressHUD.showStatus("加载中...", view: testContainer)
        let statusHud = JTHUD.hud(for: testContainer)
        XCTAssertNotNil(statusHud)
        XCTAssertEqual(statusHud?.label.text, "加载中...")

        JTProgressHUD.hide(testContainer)
        XCTAssertNil(JTHUD.hud(for: testContainer))

        // 8. 验证成功状态图片资源装配 (icon_hud_success)
        JTProgressHUD.showSuccess("保存成功", view: testContainer)
        let successHud = JTHUD.hud(for: testContainer)
        XCTAssertNotNil(successHud)
        XCTAssertEqual(successHud?.label.text, "保存成功")
        XCTAssertEqual(successHud?.mode, .success(JTHUDAssetImage.success))

        JTProgressHUD.hide(testContainer)
        XCTAssertNil(JTHUD.hud(for: testContainer))

        // 9. 验证错误状态图片资源装配 (icon_hud_error)
        JTProgressHUD.showImageError("权限拒绝", view: testContainer)
        let errorHud = JTHUD.hud(for: testContainer)
        XCTAssertNotNil(errorHud)
        XCTAssertEqual(errorHud?.label.text, "权限拒绝")
        XCTAssertEqual(errorHud?.mode, .error(JTHUDAssetImage.error))

        JTProgressHUD.hide(testContainer)
        XCTAssertNil(JTHUD.hud(for: testContainer))

        // 10. 验证 UIView 便捷扩展 (view.showToast / view.hideHUD) 与 AppHUD 全局别名
        testContainer.showToast(message: "视图扩展调用")
        let extHud = JTHUD.hud(for: testContainer)
        XCTAssertNotNil(extHud)
        XCTAssertEqual(extHud?.label.text, "视图扩展调用")

        let hideExtResult = testContainer.hideHUD(animated: false)
        XCTAssertTrue(hideExtResult)
        XCTAssertNil(JTHUD.hud(for: testContainer))

        AppHUD.showMessageInView("操作成功", view: testContainer)
        let messageHud = JTHUD.hud(for: testContainer)
        XCTAssertNotNil(messageHud)
        XCTAssertEqual(messageHud?.label.text, "操作成功")
        XCTAssertEqual(messageHud?.mode, .text)

        AppHUD.hide(testContainer)
        XCTAssertNil(JTHUD.hud(for: testContainer))

        // 11. 验证界面适配性：位置枚举 (Top / Bottom / Center / Custom)、Margin与防溢出边界
        let positionHud = JTHUD.show(addedTo: testContainer, animated: false)
        positionHud.position = .top(offset: 30)
        XCTAssertEqual(positionHud.position, .top(offset: 30))
        positionHud.position = .bottom(offset: 40)
        XCTAssertEqual(positionHud.position, .bottom(offset: 40))
        positionHud.position = .custom(CGPoint(x: 10, y: -50))
        XCTAssertEqual(positionHud.position, .custom(CGPoint(x: 10, y: -50)) )
        positionHud.position = .center
        XCTAssertEqual(positionHud.position, .center)

        positionHud.margin = 25.0
        XCTAssertEqual(positionHud.margin, 25.0)

        // 验证 customView 双向绑定
        let myCustomView = UIView(frame: CGRect(x: 0, y: 0, width: 60, height: 60))
        positionHud.customView = myCustomView
        XCTAssertEqual(positionHud.mode, .customView(myCustomView))
        XCTAssertEqual(positionHud.customView, myCustomView)

        // 验证无障碍辅助特性 (VoiceOver)
        positionHud.label.text = "无障碍播报测试"
        XCTAssertTrue(positionHud.bezelView.isAccessibilityElement)

        positionHud.hide(animated: false)
        XCTAssertNil(JTHUD.hud(for: testContainer))
    }
}
