//
//  GroupListViewModel.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/27.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa
import OSLog

/// 群聊列表业务逻辑层 ViewModel。
/// 遵循大厂 MVVM 架构规范，统一由 Input/Output 驱动，将数据库操作与业务状态完全解耦。
final class GroupListViewModel: BaseViewModel, ViewModelType {

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "JetChat",
        category: "ChatRoomListViewModel"
    )

    // MARK: - Input / Output 契约定义

    struct Input {
        /// 触发加载/刷新群组列表
        let refreshTrigger: Observable<Void>
        /// 触发创建/加入新群组
        let addGroupTrigger: Observable<Void>
        /// 触发删除全部群组及聊天记录
        let deleteAllGroupsTrigger: Observable<Void>
    }

    struct Output {
        /// 群组列表数据
        let groups: Driver<[MessageChatModel]>
        /// 导航栏“删除所有群组”按钮可见性驱动
        let isDeleteButtonVisible: Driver<Bool>
        /// 群组新增成功的单次事件（用于滚动至底部）
        let groupAdded: Signal<MessageChatModel>
    }

    // MARK: - 私有状态 Relay

    private let groupsRelay = BehaviorRelay<[MessageChatModel]>(value: [])
    private let isDeleteButtonVisibleRelay = BehaviorRelay<Bool>(value: false)
    private let groupAddedPublish = PublishRelay<MessageChatModel>()

    // MARK: - 业务转换

    func transform(input: Input) -> Output {
        // 1. 刷新群聊列表
        input.refreshTrigger
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .map { () -> [MessageChatModel] in
                return DataBaseQueryHelper.shared.qureyFromChatsWithType(2)
            }
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] (list) in
                guard let self = self else { return }
                self.groupsRelay.accept(list)
                self.isDeleteButtonVisibleRelay.accept(!list.isEmpty)
            })
            .disposed(by: rx.disposeBag)

        // 2. 加入/创建新群组
        input.addGroupTrigger
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .map { [weak self] () -> MessageChatModel? in
                guard let self = self else { return nil }
                var uid = 20000
                if let lastGroup = self.groupsRelay.value.last {
                    uid = (lastGroup.uid ?? 19999) + 1
                }
                let chat = MessageChatModel()
                chat.uid = uid
                chat.name = AppStrings.groupNamePrefix + "\(uid)"
                chat.avatar = "http://img.duoziwang.com/2019/02/04232036664241.jpg"
                chat.isShowName = true
                chat.chatType = 2 // 群聊

                DataBaseQueryHelper.shared.insertFromChat(chat)
                return chat
            }
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] (newGroup) in
                guard let self = self, let newGroup = newGroup else { return }
                var current = self.groupsRelay.value
                current.append(newGroup)
                self.groupsRelay.accept(current)
                self.isDeleteButtonVisibleRelay.accept(true)
                self.groupAddedPublish.accept(newGroup)
            })
            .disposed(by: rx.disposeBag)

        // 3. 删除全部群聊
        input.deleteAllGroupsTrigger
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .map { () -> [MessageChatModel] in
                DataBaseQueryHelper.shared.deleteFromChatsWithType(2)
                DataBaseQueryHelper.shared.deleteFromMessagesWithType(2)
                NotificationCenter.default.post(name: .needRefreshSessionList, object: nil)
                return []
            }
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] (emptyList) in
                guard let self = self else { return }
                self.groupsRelay.accept(emptyList)
                self.isDeleteButtonVisibleRelay.accept(false)
            })
            .disposed(by: rx.disposeBag)

        return Output(
            groups: groupsRelay.asDriver(),
            isDeleteButtonVisible: isDeleteButtonVisibleRelay.asDriver(),
            groupAdded: groupAddedPublish.asSignal()
        )
    }
}
