//
//  ChatViewModel.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

/// 聊天主界面业务逻辑层 ViewModel（RxSwift + Clean Architecture）
public final class ChatViewModel: AppBaseViewModel, AppViewModelType {

    public struct Input {
        public let refreshTrigger: Observable<Void>
        public let sendTextTrigger: Observable<String>
        public let sendImageTrigger: Observable<String> // image URL
        public let sendVideoTrigger: Observable<(imageURL: String, videoURL: String)>
    }

    public struct Output {
        public let messages: Driver<[Message]>
        public let targetTitle: Driver<String>
        public let messageSent: Signal<Void>
    }

    public let targetContact: Contact
    private let repository: MessageRepositoryType
    private let messageSentPublish = PublishRelay<Void>()

    public init(
        targetContact: Contact,
        repository: MessageRepositoryType = AppContainer.shared.messageRepository
    ) {
        self.targetContact = targetContact
        self.repository = repository
        super.init()
    }

    public func transform(input: Input) -> Output {
        input.sendTextTrigger
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .flatMapLatest { [weak self] text -> Observable<Void> in
                guard let self = self else { return .empty() }
                let msg = Message(
                    chatId: self.targetContact.id,
                    content: text,
                    type: .text,
                    direction: .outgoing,
                    chatType: self.targetContact.chatType
                )
                return self.repository.sendMessage(msg)
            }
            .bind(to: messageSentPublish)
            .disposed(by: disposeBag)

        input.sendImageTrigger
            .filter { !$0.isEmpty }
            .flatMapLatest { [weak self] imageURL -> Observable<Void> in
                guard let self = self else { return .empty() }
                let msg = Message(
                    chatId: self.targetContact.id,
                    content: AppStrings.chatMessageTagImage,
                    type: .image,
                    direction: .outgoing,
                    imageURL: imageURL,
                    chatType: self.targetContact.chatType
                )
                return self.repository.sendMessage(msg)
            }
            .bind(to: messageSentPublish)
            .disposed(by: disposeBag)

        input.sendVideoTrigger
            .flatMapLatest { [weak self] pair -> Observable<Void> in
                guard let self = self else { return .empty() }
                let msg = Message(
                    chatId: self.targetContact.id,
                    content: AppStrings.chatMessageTagVideo,
                    type: .video,
                    direction: .outgoing,
                    imageURL: pair.imageURL,
                    videoURL: pair.videoURL,
                    chatType: self.targetContact.chatType
                )
                return self.repository.sendMessage(msg)
            }
            .bind(to: messageSentPublish)
            .disposed(by: disposeBag)

        let messagesDriver = repository.observeMessages(forChatId: targetContact.id)
            .asDriver(onErrorJustReturn: [])

        let titleDriver = Driver.just(targetContact.displayName)

        return Output(
            messages: messagesDriver,
            targetTitle: titleDriver,
            messageSent: messageSentPublish.asSignal()
        )
    }
}
