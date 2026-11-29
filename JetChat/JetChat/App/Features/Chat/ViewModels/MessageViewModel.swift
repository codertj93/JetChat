//
//  MessageViewModel.swift
//  JetChat
//
//  Created by fangyuan on 2020/1/3.
//  Copyright © 2020 iOS.Jet. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

public enum ChatDataType {
    case none
    case text
    case image
    case video
    case autoSend
}

/// 聊天会话消息流业务逻辑层 ViewModel。
/// 遵循 RxSwift + MVVM 标准架构规范，彻底解耦 UI 控件（无 UITableView 依赖）。
/// 媒体浏览（大图/视频展示及转场动画）完全交由视图控制器（ChatViewController）统筹。
class MessageViewModel: BaseViewModel, ViewModelType {

    // MARK: - 响应式输入状态

    /// 消息类型
    let messageType = BehaviorRelay<ChatDataType>(value: .none)
    /// 文本内容
    let content = BehaviorRelay<String>(value: "")
    /// 用户从相册选择的真实图片本地缓存 URL（为空时回退至默认示例图片）
    let pickedImageURL = BehaviorRelay<String?>(value: nil)
    /// 用户从相册选择的视频本地缓存 URL
    let pickedVideoURL = BehaviorRelay<String?>(value: nil)
    /// 用户从相册选择的视频缩略图本地缓存 URL
    let pickedVideoCoverURL = BehaviorRelay<String?>(value: nil)

    var chatModel: MessageChatModel?

    // MARK: - Transform 契约

    struct Input {
        let makeMessage: Observable<Void>
    }

    struct Output {
        let message: Driver<MessageItem>
    }

    func transform(input: MessageViewModel.Input) -> MessageViewModel.Output {
        let messageRelay = PublishRelay<MessageItem>()

        // 发送/生成消息
        input.makeMessage.flatMapLatest { [weak self] () -> Single<MessageItem> in
            guard let self = self else {
                return Single.never()
            }

            switch self.messageType.value {
            case .text:
                return self.makeChatTextMessage().trackActivity(self.loading).asSingle()
            case .image:
                return self.makeChatImageMessage().trackActivity(self.loading).asSingle()
            case .video:
                return self.makeChatVideoMessage().trackActivity(self.loading).asSingle()
            case .autoSend:
                return self.makeChatGroupAutoSend().trackActivity(self.loading).asSingle()
            case .none:
                return Single.never()
            }
        }
        .asObservable()
        .subscribe(onNext: { data in
            messageRelay.accept(data)
        })
        .disposed(by: rx.disposeBag)

        return Output(message: messageRelay.asDriver(onErrorJustReturn: MessageItem()))
    }

    // MARK: - Initializer

    init(chatModel: MessageChatModel) {
        self.chatModel = chatModel
        super.init()
    }
}

// MARK: - Configuration Message

extension MessageViewModel {

    private static let currentUserName = "逆流而上"
    private static let currentUserAvatar = "https://img2.woyaogexing.com/2019/11/27/d1dddb1e1faf4b578f12b28a08b04174!400x400.jpeg"

    /// 本人主动发送的文本消息（100% 确定性作为发送方 `sendType = 0` 即时上屏）
    private func makeChatTextMessage() -> Single<MessageItem> {
        return Single<MessageItem>.create { [weak self] single in
            guard let self = self else {
                return Disposables.create()
            }
            let msgItem = MessageItem()
            msgItem.message = self.content.value
            msgItem.chatId = self.chatModel?.uid
            msgItem.sendType = 0
            msgItem.name = Self.currentUserName
            msgItem.avatar = Self.currentUserAvatar
            msgItem.date = Date().chatTimestampString
            msgItem.msgType = 1 // 文字
            msgItem.chatType = self.chatModel?.chatType
            msgItem.deliveryState = .sending

            single(.success(msgItem))
            return Disposables.create()
        }
    }

    /// 本人主动发送的图片消息（100% 确定性作为发送方 `sendType = 0` 即时上屏）
    private func makeChatImageMessage(isIncomingAutoSend: Bool = false) -> Single<MessageItem> {
        return Single<MessageItem>.create { [weak self] single in
            guard let self = self else {
                return Disposables.create()
            }
            let random = arc4random() % 9
            let msgItem = MessageItem()
            msgItem.chatId = self.chatModel?.uid
            msgItem.date = Date().chatTimestampString

            if let customImageURL = self.pickedImageURL.value, !customImageURL.isEmpty, !isIncomingAutoSend {
                msgItem.image = customImageURL
                msgItem.sendType = 0
                msgItem.name = Self.currentUserName
                msgItem.avatar = Self.currentUserAvatar
                msgItem.deliveryState = .sending
                self.pickedImageURL.accept(nil)
            } else if isIncomingAutoSend {
                msgItem.sendType = 1
                msgItem.deliveryState = .sent
                self.applyIncomingSenderIdentity(to: msgItem, seed: Int(random))
                msgItem.image = random % 2 == 0
                    ? "http://img2.woyaogexing.com/2022/04/27/76d9d570d2004c9ba326587045dede07!360x640.jpeg"
                    : "http://img2.woyaogexing.com/2022/04/27/fcc7c52df7454e1680a6625cc3fea7b0.jpeg"
            } else {
                msgItem.sendType = 0
                msgItem.name = Self.currentUserName
                msgItem.avatar = Self.currentUserAvatar
                msgItem.deliveryState = .sending
                msgItem.image = random % 2 == 0
                    ? "http://img2.woyaogexing.com/2022/04/27/76d9d570d2004c9ba326587045dede07!360x640.jpeg"
                    : "http://img2.woyaogexing.com/2022/04/27/fcc7c52df7454e1680a6625cc3fea7b0.jpeg"
            }

            msgItem.msgType = 2 // 图片
            msgItem.message = AppStrings.chatMessageTagImage
            msgItem.chatType = self.chatModel?.chatType

            single(.success(msgItem))
            return Disposables.create()
        }
    }

    /// 本人主动发送的视频消息（100% 确定性作为发送方 `sendType = 0` 即时上屏）
    private func makeChatVideoMessage(isIncomingAutoSend: Bool = false) -> Single<MessageItem> {
        return Single<MessageItem>.create { [weak self] single in
            guard let self = self else {
                return Disposables.create()
            }
            let random = arc4random() % 9
            let msgItem = MessageItem()
            msgItem.chatId = self.chatModel?.uid
            msgItem.date = Date().chatTimestampString

            if let customVideoURL = self.pickedVideoURL.value, !customVideoURL.isEmpty, !isIncomingAutoSend {
                msgItem.video = customVideoURL
                msgItem.image = self.pickedVideoCoverURL.value
                msgItem.sendType = 0
                msgItem.name = Self.currentUserName
                msgItem.avatar = Self.currentUserAvatar
                msgItem.deliveryState = .sending
                self.pickedVideoURL.accept(nil)
                self.pickedVideoCoverURL.accept(nil)
            } else if isIncomingAutoSend {
                msgItem.sendType = 1
                msgItem.deliveryState = .sent
                self.applyIncomingSenderIdentity(to: msgItem, seed: Int(random))
                msgItem.image = random % 2 == 0
                    ? "http://img2.woyaogexing.com/2022/04/25/e484edc5029c41fda2e0dbf1b4310818.jpeg"
                    : "http://img2.woyaogexing.com/2022/04/28/69f49803d9ea443c84c88907e8e76879.jpeg"
                msgItem.video = "localVideo0.mp4"
            } else {
                msgItem.sendType = 0
                msgItem.name = Self.currentUserName
                msgItem.avatar = Self.currentUserAvatar
                msgItem.deliveryState = .sending
                msgItem.image = random % 2 == 0
                    ? "http://img2.woyaogexing.com/2022/04/25/e484edc5029c41fda2e0dbf1b4310818.jpeg"
                    : "http://img2.woyaogexing.com/2022/04/28/69f49803d9ea443c84c88907e8e76879.jpeg"
                msgItem.video = "localVideo0.mp4"
            }

            msgItem.msgType = 3 // 视频
            msgItem.message = AppStrings.chatMessageTagVideo
            msgItem.chatType = self.chatModel?.chatType

            single(.success(msgItem))
            return Disposables.create()
        }
    }

    /// 模拟对方或群成员自动回复文本信息（`sendType = 1`）
    private func makeChatAutoSendText() -> Single<MessageItem> {
        return Single<MessageItem>.create { [weak self] single in
            guard let self = self else {
                return Disposables.create()
            }
            let replies = [
                "收到，刚才这波操作很丝滑！[微笑]",
                "😬😬😬你觉得今天天气如何呢？",
                "周末一起去郊游吧😸😸😸",
                "好的，没问题，稍后我们详细聊！"
            ]
            let random = Int(arc4random() % UInt32(replies.count))
            let msgItem = MessageItem()
            msgItem.message = replies[random]
            msgItem.chatId = self.chatModel?.uid
            msgItem.sendType = 1
            msgItem.deliveryState = .sent
            self.applyIncomingSenderIdentity(to: msgItem, seed: random)
            msgItem.date = Date().chatTimestampString
            msgItem.msgType = 1 // 文字
            msgItem.chatType = self.chatModel?.chatType

            single(.success(msgItem))
            return Disposables.create()
        }
    }

    /// 填充接收方（`sendType = 1`）的昵称与头像（区分单聊好友与群聊成员）
    private func applyIncomingSenderIdentity(to msgItem: MessageItem, seed: Int) {
        if chatModel?.chatType == 1 {
            if let nick = chatModel?.nickName, !nick.isBlank {
                msgItem.name = nick
                msgItem.nickName = nick
            } else {
                msgItem.name = chatModel?.name ?? "好友"
            }
            msgItem.avatar = chatModel?.avatar
        } else {
            msgItem.name = seed % 2 == 0 ? "彩虹天堂🌈" : "惊鸿一面🍎"
            msgItem.avatar = seed % 2 == 0
                ? "https://img2.woyaogexing.com/2019/11/23/593796f9c01c43ca8c44b6501a45db90!400x400.jpeg"
                : "https://img2.woyaogexing.com/2019/11/11/4f3352cc750c4648a1c7e320cf045fbc!400x400.jpeg"
        }
    }

    /// 模拟群组群员或单聊好友自动回复消息
    private func makeChatGroupAutoSend() -> Single<MessageItem> {
        if chatModel?.chatType == 1 {
            return makeChatAutoSendText()
        }
        let random = arc4random() % 3
        switch random {
        case 0:
            return makeChatImageMessage(isIncomingAutoSend: true)
        case 1:
            return makeChatVideoMessage(isIncomingAutoSend: true)
        default:
            return makeChatAutoSendText()
        }
    }
}
