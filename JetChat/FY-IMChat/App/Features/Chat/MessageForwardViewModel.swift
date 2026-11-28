//
//  MessageForwardViewModel.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

/// 消息转发业务逻辑层 ViewModel（RxSwift + Clean Architecture）
public final class MessageForwardViewModel: AppBaseViewModel, AppViewModelType {

    public struct Input {
        public let messageToForward: Message
        public let forwardStyle: Observable<Int> // 1: 好友, 2: 群聊
        public let selectTarget: Observable<Contact>
        public let confirmForwardTrigger: Observable<Void>
    }

    public struct Output {
        public let candidates: Driver<[Contact]>
        public let selectedTarget: Driver<Contact?>
        public let isSendEnabled: Driver<Bool>
        public let forwardSuccess: Signal<Void>
    }

    private let contactRepository: ContactRepositoryType
    private let groupRepository: GroupRepositoryType
    private let messageRepository: MessageRepositoryType

    private let selectedTargetRelay = BehaviorRelay<Contact?>(value: nil)
    private let forwardSuccessPublish = PublishRelay<Void>()

    public init(
        contactRepository: ContactRepositoryType = AppContainer.shared.contactRepository,
        groupRepository: GroupRepositoryType = AppContainer.shared.groupRepository,
        messageRepository: MessageRepositoryType = AppContainer.shared.messageRepository
    ) {
        self.contactRepository = contactRepository
        self.groupRepository = groupRepository
        self.messageRepository = messageRepository
        super.init()
    }

    public func transform(input: Input) -> Output {
        let candidatesDriver = input.forwardStyle
            .flatMapLatest { [weak self] style -> Observable<[Contact]> in
                guard let self = self else { return .empty() }
                if style == 1 {
                    return self.contactRepository.observeContacts()
                } else {
                    return self.groupRepository.observeGroups()
                }
            }
            .asDriver(onErrorJustReturn: [])

        input.selectTarget
            .bind(to: selectedTargetRelay)
            .disposed(by: disposeBag)

        let isSendEnabled = selectedTargetRelay
            .map { $0 != nil }
            .asDriver(onErrorJustReturn: false)

        input.confirmForwardTrigger
            .compactMap { [weak self] in self?.selectedTargetRelay.value }
            .flatMapLatest { [weak self] target -> Observable<Void> in
                guard let self = self else { return .empty() }
                return self.messageRepository.forwardMessage(
                    input.messageToForward,
                    toChatId: target.id,
                    chatType: target.chatType
                )
            }
            .observe(on: MainScheduler.instance)
            .bind(to: forwardSuccessPublish)
            .disposed(by: disposeBag)

        return Output(
            candidates: candidatesDriver,
            selectedTarget: selectedTargetRelay.asDriver(),
            isSendEnabled: isSendEnabled,
            forwardSuccess: forwardSuccessPublish.asSignal()
        )
    }
}
