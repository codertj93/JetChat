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

    /// 文本消息
    private func makeChatTextMessage() -> Single<MessageItem> {
        return Single<MessageItem>.create { [weak self] single in
            guard let self = self else {
                return Disposables.create()
            }
            let random = arc4random() % 9
            let msgItem = MessageItem()
            msgItem.message = self.content.value
            msgItem.chatId = self.chatModel?.uid
            if self.chatModel?.chatType == 1 {
                msgItem.sendType = random % 2 == 0 ? 1 : 0
                if self.chatModel?.nickName.isBlank == false {
                    msgItem.name = random % 2 == 0 ? self.chatModel?.nickName : "逆流而上"
                } else {
                    msgItem.name = random % 2 == 0 ? self.chatModel?.name : "逆流而上"
                }
                msgItem.avatar = random % 2 == 0 ? self.chatModel?.avatar : "https://img2.woyaogexing.com/2019/11/27/d1dddb1e1faf4b578f12b28a08b04174!400x400.jpeg"
            } else {
                msgItem.sendType = 0
                msgItem.name = "逆流而上"
                msgItem.avatar = "https://img2.woyaogexing.com/2019/11/27/d1dddb1e1faf4b578f12b28a08b04174!400x400.jpeg"
            }

            msgItem.date = Date().chatTimestampString
            msgItem.msgType = 1 //文字
            msgItem.chatType = self.chatModel?.chatType

            single(.success(msgItem))
            return Disposables.create()
        }
    }

    /// 图片消息
    private func makeChatImageMessage() -> Single<MessageItem> {
        return Single<MessageItem>.create { [weak self] single in
            guard let self = self else {
                return Disposables.create()
            }
            let random = arc4random() % 9
            let msgItem = MessageItem()
            msgItem.chatId = self.chatModel?.uid

            if self.chatModel?.chatType == 1 {
                msgItem.sendType = random % 2 == 0 ? 1 : 0
                if self.chatModel?.nickName.isBlank == false {
                    msgItem.name = random % 2 == 0 ? self.chatModel?.nickName : "逆流而上"
                    msgItem.nickName = random % 2 == 0 ? self.chatModel?.nickName : "逆流而上"
                } else {
                    msgItem.name = random % 2 == 0 ? self.chatModel?.name : "逆流而上"
                }
                msgItem.avatar = random % 2 == 0 ? self.chatModel?.avatar : "https://img2.woyaogexing.com/2019/11/27/d1dddb1e1faf4b578f12b28a08b04174!400x400.jpeg"
            } else {
                msgItem.sendType = 0
                msgItem.name = "逆流而上"
                msgItem.avatar = "https://img2.woyaogexing.com/2019/11/27/d1dddb1e1faf4b578f12b28a08b04174!400x400.jpeg"
            }

            msgItem.date = Date().chatTimestampString
            if let customImageURL = self.pickedImageURL.value, !customImageURL.isEmpty {
                msgItem.image = customImageURL
                msgItem.sendType = 0
                msgItem.name = "逆流而上"
                msgItem.avatar = "https://img2.woyaogexing.com/2019/11/27/d1dddb1e1faf4b578f12b28a08b04174!400x400.jpeg"
                self.pickedImageURL.accept(nil)
            } else {
                msgItem.image = random % 2 == 0 ? "http://img2.woyaogexing.com/2022/04/27/76d9d570d2004c9ba326587045dede07!360x640.jpeg" : "http://img2.woyaogexing.com/2022/04/27/fcc7c52df7454e1680a6625cc3fea7b0.jpeg"
            }
            msgItem.msgType = 2 //图片
            msgItem.message = "【图片】"
            msgItem.chatType = self.chatModel?.chatType

            single(.success(msgItem))
            return Disposables.create()
        }
    }

    /// 视频消息
    private func makeChatVideoMessage() -> Single<MessageItem> {
        return Single<MessageItem>.create { [weak self] single in
            guard let self = self else {
                return Disposables.create()
            }
            let random = arc4random() % 9
            let msgItem = MessageItem()
            msgItem.chatId = self.chatModel?.uid

            if self.chatModel?.chatType == 1 {
                msgItem.sendType = random % 2 == 0 ? 1 : 0
                if self.chatModel?.nickName.isBlank == false {
                    msgItem.name = random % 2 == 0 ? self.chatModel?.nickName : "逆流而上"
                    msgItem.nickName = random % 2 == 0 ? self.chatModel?.nickName : "逆流而上"
                } else {
                    msgItem.name = random % 2 == 0 ? self.chatModel?.name : "逆流而上"
                }
                msgItem.avatar = random % 2 == 0 ? self.chatModel?.avatar : "https://img2.woyaogexing.com/2019/11/27/d1dddb1e1faf4b578f12b28a08b04174!400x400.jpeg"
            } else {
                msgItem.sendType = 0
                msgItem.name = "逆流而上"
                msgItem.avatar = "https://img2.woyaogexing.com/2019/11/27/d1dddb1e1faf4b578f12b28a08b04174!400x400.jpeg"
            }

            msgItem.date = Date().chatTimestampString
            if let customVideoURL = self.pickedVideoURL.value, !customVideoURL.isEmpty {
                msgItem.video = customVideoURL
                msgItem.image = self.pickedVideoCoverURL.value
                msgItem.sendType = 0
                msgItem.name = "逆流而上"
                msgItem.avatar = "https://img2.woyaogexing.com/2019/11/27/d1dddb1e1faf4b578f12b28a08b04174!400x400.jpeg"
                self.pickedVideoURL.accept(nil)
                self.pickedVideoCoverURL.accept(nil)
            } else {
                msgItem.image = random % 2 == 0 ? "http://img2.woyaogexing.com/2022/04/25/e484edc5029c41fda2e0dbf1b4310818.jpeg" : "http://img2.woyaogexing.com/2022/04/28/69f49803d9ea443c84c88907e8e76879.jpeg"
                msgItem.video = random % 2 == 0 ? "localVideo0.mp4" : "https://aweme.snssdk.com/aweme/v1/playwm/?video_id=v0200ff00000bdkpfpdd2r6fb5kf6m50&line=0.mp4"
            }
            msgItem.msgType = 3 //视频
            msgItem.message = "【视频】"
            msgItem.chatType = self.chatModel?.chatType

            single(.success(msgItem))
            return Disposables.create()
        }
    }

    /// 自动发送文本信息
    private func makeChatAutoSendText() -> Single<MessageItem> {
        return Single<MessageItem>.create { [weak self] single in
            guard let self = self else {
                return Disposables.create()
            }
            let random = arc4random() % 20
            let msgItem = MessageItem()
            msgItem.message = random % 2 == 0 ? "😬😬😬😬😬😬你觉得今天天气如何呢？" : "周末一起去郊游吧😸😸😸😸😸"
            msgItem.chatId = self.chatModel?.uid
            msgItem.sendType = 1
            msgItem.name = random % 2 == 0 ? "彩虹天堂🌈" : "惊鸿一面🍎"
            msgItem.avatar = random % 2 == 0 ? "https://img2.woyaogexing.com/2019/11/23/593796f9c01c43ca8c44b6501a45db90!400x400.jpeg" : "https://img2.woyaogexing.com/2019/11/11/4f3352cc750c4648a1c7e320cf045fbc!400x400.jpeg"
            msgItem.date = Date().chatTimestampString
            msgItem.msgType = 1 //文字
            msgItem.chatType = self.chatModel?.chatType

            single(.success(msgItem))
            return Disposables.create()
        }
    }

    /// 模拟群组群员自动发送消息
    private func makeChatGroupAutoSend() -> Single<MessageItem> {
        let random = arc4random() % 3
        switch random {
        case 0:
            return makeChatImageMessage()
        case 1:
            return makeChatVideoMessage()
        default:
            return makeChatAutoSendText()
        }
    }
}
