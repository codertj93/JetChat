//
//  ContactDetailViewModel.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

/// 联系人详情业务逻辑层统一 ViewModel。
/// 遵循 RxSwift + MVVM-C 与 Clean Architecture 架构规范，统一由 Input/Output 驱动。
final class ContactDetailViewModel: AppBaseViewModel, AppViewModelType {

    // MARK: - Input / Output 契约定义

    struct Input {
        /// 当前联系人模型输入
        let chatModel: Observable<MessageChatModel?>
        /// 联系人 ID 流
        let contactId: Observable<Int>
        /// 点击“发消息”事件
        let sendMessageTrigger: Observable<Void>
        /// 点击“设置备注名”事件
        let editRemarkTrigger: Observable<Void>

        init(
            chatModel: Observable<MessageChatModel?> = .empty(),
            contactId: Observable<Int> = .empty(),
            sendMessageTrigger: Observable<Void> = .empty(),
            editRemarkTrigger: Observable<Void> = .empty()
        ) {
            self.chatModel = chatModel
            self.contactId = contactId
            self.sendMessageTrigger = sendMessageTrigger
            self.editRemarkTrigger = editRemarkTrigger
        }
    }

    struct Output {
        /// 联系人数据流驱动
        let chatModel: Driver<MessageChatModel?>
        /// 菜单选项列表驱动（单聊时显示“设置备注名”）
        let menuItems: Driver<[String]>
        /// Clean 领域模型联系人驱动
        let contact: Driver<Contact?>
        /// 是否支持修改备注驱动
        let isRemarkEnabled: Driver<Bool>
        /// 导航至聊天页面信号（携带 MessageChatModel）
        let navigateToChat: Signal<MessageChatModel>
        /// 导航至修改备注页面信号（携带 MessageChatModel）
        let navigateToEditRemark: Signal<MessageChatModel>
    }

    // MARK: - Private Relays

    private let repository: ContactRepositoryType
    private let chatModelRelay = BehaviorRelay<MessageChatModel?>(value: nil)
    private let contactRelay = BehaviorRelay<Contact?>(value: nil)
    private let menuItemsRelay = BehaviorRelay<[String]>(value: [])
    private let navigateToChatPublish = PublishRelay<MessageChatModel>()
    private let navigateToEditRemarkPublish = PublishRelay<MessageChatModel>()

    // MARK: - Initializer

    init(
        initialContact: Contact? = nil,
        repository: ContactRepositoryType = AppContainer.shared.contactRepository
    ) {
        self.repository = repository
        self.contactRelay.accept(initialContact)
        super.init()
    }

    // MARK: - Transform

    func transform(input: Input) -> Output {
        // 绑定模型与菜单选项
        input.chatModel
            .subscribe(onNext: { [weak self] model in
                guard let self = self else { return }
                self.chatModelRelay.accept(model)
                if let model = model, model.chatType == 1 {
                    self.menuItemsRelay.accept([AppStrings.contactsSetRemarkPlaceholder])
                } else {
                    self.menuItemsRelay.accept([])
                }
            })
            .disposed(by: disposeBag)

        input.contactId
            .flatMapLatest { [weak self] id -> Observable<Contact?> in
                guard let self = self else { return .empty() }
                return self.repository.getContact(byId: id)
            }
            .bind(to: contactRelay)
            .disposed(by: disposeBag)

        // 响应发消息操作
        input.sendMessageTrigger
            .compactMap { [weak self] () -> MessageChatModel? in
                guard let self = self else { return nil }
                if let model = self.chatModelRelay.value {
                    return model
                }
                if let contact = self.contactRelay.value {
                    let chat = MessageChatModel()
                    chat.uid = contact.id
                    chat.name = contact.name
                    chat.nickName = contact.nickName
                    chat.avatar = contact.avatar
                    chat.chatType = contact.chatType
                    return chat
                }
                return nil
            }
            .bind(to: navigateToChatPublish)
            .disposed(by: disposeBag)

        // 响应修改备注名操作
        input.editRemarkTrigger
            .compactMap { [weak self] () -> MessageChatModel? in
                guard let self = self else { return nil }
                if let model = self.chatModelRelay.value {
                    return model
                }
                if let contact = self.contactRelay.value {
                    let chat = MessageChatModel()
                    chat.uid = contact.id
                    chat.name = contact.name
                    chat.nickName = contact.nickName
                    chat.avatar = contact.avatar
                    chat.chatType = contact.chatType
                    return chat
                }
                return nil
            }
            .bind(to: navigateToEditRemarkPublish)
            .disposed(by: disposeBag)

        let isRemarkEnabled = chatModelRelay
            .map { $0?.chatType == 1 }
            .asDriver(onErrorJustReturn: true)

        return Output(
            chatModel: chatModelRelay.asDriver(),
            menuItems: menuItemsRelay.asDriver(),
            contact: contactRelay.asDriver(),
            isRemarkEnabled: isRemarkEnabled,
            navigateToChat: navigateToChatPublish.asSignal(),
            navigateToEditRemark: navigateToEditRemarkPublish.asSignal()
        )
    }
}
