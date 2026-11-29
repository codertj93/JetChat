//
//  ContactListViewModel.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa
import OSLog

/// 通讯录好友列表业务逻辑层统一 ViewModel。
/// 遵循大厂 MVVM-C 与 Clean Architecture 架构规范，统一由 Input/Output 驱动。
final class ContactListViewModel: AppBaseViewModel, AppViewModelType {

    // MARK: - Logger

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "JetChat",
        category: "ContactListViewModel"
    )

    // MARK: - Input / Output 契约定义

    struct Input {
        /// 触发加载/刷新好友列表
        let refreshTrigger: Observable<Void>
        /// 触发添加模拟好友
        let addContactTrigger: Observable<Void>
        /// 触发清空所有好友及聊天记录
        let deleteAllContactsTrigger: Observable<Void>

        init(
            refreshTrigger: Observable<Void>,
            addContactTrigger: Observable<Void> = .empty(),
            deleteAllContactsTrigger: Observable<Void> = .empty()
        ) {
            self.refreshTrigger = refreshTrigger
            self.addContactTrigger = addContactTrigger
            self.deleteAllContactsTrigger = deleteAllContactsTrigger
        }
    }

    struct Output {
        /// Clean 领域模型联系人列表驱动
        let domainContacts: Driver<[Contact]>
        /// UI 展示用 MessageChatModel 好友列表驱动
        let contacts: Driver<[MessageChatModel]>
        /// 联系人总数文本
        let contactCountText: Driver<String>
        /// 导航栏“删除所有好友”按钮可见性驱动
        let isDeleteButtonVisible: Driver<Bool>
        /// 好友新增成功的单次事件（用于滚动至底部）
        let contactAdded: Signal<MessageChatModel>
    }

    // MARK: - Private Properties

    private let repository: ContactRepositoryType
    private let contactsRelay = BehaviorRelay<[MessageChatModel]>(value: [])
    private let isDeleteButtonVisibleRelay = BehaviorRelay<Bool>(value: false)
    private let contactAddedPublish = PublishRelay<MessageChatModel>()

    // MARK: - Initializer

    init(repository: ContactRepositoryType = AppContainer.shared.contactRepository) {
        self.repository = repository
        super.init()
    }

    // MARK: - Transform

    func transform(input: Input) -> Output {
        // 1. 刷新好友列表
        input.refreshTrigger
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .map { () -> [MessageChatModel] in
                return DataBaseQueryHelper.shared.qureyFromChatsWithType(1)
            }
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] (list) in
                guard let self = self else { return }
                self.contactsRelay.accept(list)
                self.isDeleteButtonVisibleRelay.accept(!list.isEmpty)
            })
            .disposed(by: disposeBag)

        // 2. 添加单个模拟好友
        input.addContactTrigger
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .flatMapLatest { [weak self] () -> Observable<MessageChatModel?> in
                guard let self = self else { return .empty() }
                return self.repository.addMockContact()
                    .map { [weak self] () -> MessageChatModel? in
                        guard let self = self else { return nil }
                        var uid = 10000
                        if let lastUser = self.contactsRelay.value.last {
                            uid = (lastUser.uid ?? 9999) + 1
                        }
                        let chat = MessageChatModel()
                        chat.uid = uid
                        chat.name = AppStrings.contactsUsernamePrefix + "\(uid)"
                        chat.avatar = "http://img.duoziwang.com/2019/02/04232036664241.jpg"
                        chat.isShowName = true
                        chat.chatType = 1 // 单聊

                        DataBaseQueryHelper.shared.insertFromChat(chat)
                        return chat
                    }
            }
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] (newChat) in
                guard let self = self, let newChat = newChat else { return }
                var current = self.contactsRelay.value
                current.append(newChat)
                self.contactsRelay.accept(current)
                self.isDeleteButtonVisibleRelay.accept(true)
                self.contactAddedPublish.accept(newChat)
            })
            .disposed(by: disposeBag)

        // 3. 删除全部好友
        input.deleteAllContactsTrigger
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .flatMapLatest { [weak self] () -> Observable<[MessageChatModel]> in
                guard let self = self else { return .empty() }
                return self.repository.clearAllContacts()
                    .map { () -> [MessageChatModel] in
                        DataBaseQueryHelper.shared.deleteFromChatsWithType(1)
                        DataBaseQueryHelper.shared.deleteFromMessagesWithType(1)
                        NotificationCenter.default.post(name: .needRefreshSessionList, object: nil)
                        return []
                    }
            }
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] (emptyList) in
                guard let self = self else { return }
                self.contactsRelay.accept(emptyList)
                self.isDeleteButtonVisibleRelay.accept(false)
            })
            .disposed(by: disposeBag)

        let domainContactsDriver = repository.observeContacts()
            .asDriver(onErrorJustReturn: [])

        let countTextDriver = contactsRelay
            .map { AppStrings.format("contacts_count_format", $0.count) }
            .asDriver(onErrorJustReturn: AppStrings.format("contacts_count_format", 0))

        return Output(
            domainContacts: domainContactsDriver,
            contacts: contactsRelay.asDriver(),
            contactCountText: countTextDriver,
            isDeleteButtonVisible: isDeleteButtonVisibleRelay.asDriver(),
            contactAdded: contactAddedPublish.asSignal()
        )
    }
}
