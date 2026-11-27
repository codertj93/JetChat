//
//  FYContactsViewModel.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2026/11/27.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa
import OSLog

/// 联系人/好友列表业务逻辑层 ViewModel。
/// 遵循大厂 MVVM 架构规范，统一由 Input/Output 驱动，消除 ViewController 内对数据库的直接耦合。
final class FYContactsViewModel: BaseViewModel, ViewModelType {

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "JetChat",
        category: "ContactsViewModel"
    )

    // MARK: - Input / Output 契约定义

    struct Input {
        /// 触发加载/刷新好友列表
        let refreshTrigger: Observable<Void>
        /// 触发添加模拟好友
        let addContactTrigger: Observable<Void>
        /// 触发清空所有好友及聊天记录
        let deleteAllContactsTrigger: Observable<Void>
    }

    struct Output {
        /// 好友数据列表
        let contacts: Driver<[FYMessageChatModel]>
        /// 导航栏“删除所有好友”按钮可见性驱动
        let isDeleteButtonVisible: Driver<Bool>
        /// 好友新增成功的单次事件（用于滚动至底部）
        let contactAdded: Signal<FYMessageChatModel>
    }

    // MARK: - 私有状态 Relay

    private let contactsRelay = BehaviorRelay<[FYMessageChatModel]>(value: [])
    private let isDeleteButtonVisibleRelay = BehaviorRelay<Bool>(value: false)
    private let contactAddedPublish = PublishRelay<FYMessageChatModel>()

    // MARK: - 业务转换

    func transform(input: Input) -> Output {
        // 1. 刷新好友列表
        input.refreshTrigger
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .map { () -> [FYMessageChatModel] in
                return FYDBQueryHelper.shared.qureyFromChatsWithType(1)
            }
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] (list) in
                guard let self = self else { return }
                self.contactsRelay.accept(list)
                self.isDeleteButtonVisibleRelay.accept(!list.isEmpty)
            })
            .disposed(by: rx.disposeBag)

        // 2. 添加单个好友
        input.addContactTrigger
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .map { [weak self] () -> FYMessageChatModel? in
                guard let self = self else { return nil }
                var uid = 10000
                if let lastUser = self.contactsRelay.value.last {
                    uid = (lastUser.uid ?? 9999) + 1
                }
                let chat = FYMessageChatModel()
                chat.uid = uid
                chat.name = "用户名：" + "\(uid)"
                chat.avatar = "http://img.duoziwang.com/2019/02/04232036664241.jpg"
                chat.isShowName = true
                chat.chatType = 1 // 单聊

                FYDBQueryHelper.shared.insertFromChat(chat)
                return chat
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
            .disposed(by: rx.disposeBag)

        // 3. 删除全部好友
        input.deleteAllContactsTrigger
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .map { () -> [FYMessageChatModel] in
                FYDBQueryHelper.shared.deleteFromChatsWithType(1)
                FYDBQueryHelper.shared.deleteFromMessagesWithType(1)
                NotificationCenter.default.post(name: .kNeedRefreshSesstionList, object: nil)
                return []
            }
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] (emptyList) in
                guard let self = self else { return }
                self.contactsRelay.accept(emptyList)
                self.isDeleteButtonVisibleRelay.accept(false)
            })
            .disposed(by: rx.disposeBag)

        return Output(
            contacts: contactsRelay.asDriver(),
            isDeleteButtonVisible: isDeleteButtonVisibleRelay.asDriver(),
            contactAdded: contactAddedPublish.asSignal()
        )
    }
}
