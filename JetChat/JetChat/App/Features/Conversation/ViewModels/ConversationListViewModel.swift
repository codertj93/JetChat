//
//  ConversationListViewModel.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa
import OSLog

/// 会话列表业务逻辑层统一 ViewModel。
/// 遵循 RxSwift + MVVM-C 与 Clean Architecture 规范，统筹数据库 IO 与响应式数据流。
final class ConversationListViewModel: AppBaseViewModel, AppViewModelType {

    // MARK: - Logger

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "JetChat",
        category: "ConversationListViewModel"
    )

    // MARK: - Input / Output 契约定义

    struct Input {
        /// 触发全量/增量刷新会话列表
        let refreshTrigger: Observable<Void>
        /// 触发“全部已读”操作
        let readAllTrigger: Observable<Void>
        /// 触发删除特定会话 (chatId)
        let deleteChatTrigger: Observable<Int>
        /// 触发清除单个会话未读角标 (chatId)
        let clearBadgeTrigger: Observable<Int>

        init(
            refreshTrigger: Observable<Void>,
            readAllTrigger: Observable<Void> = .empty(),
            deleteChatTrigger: Observable<Int> = .empty(),
            clearBadgeTrigger: Observable<Int> = .empty()
        ) {
            self.refreshTrigger = refreshTrigger
            self.readAllTrigger = readAllTrigger
            self.deleteChatTrigger = deleteChatTrigger
            self.clearBadgeTrigger = clearBadgeTrigger
        }
    }

    struct Output {
        /// 会话列表展示模型驱动
        let sessions: Driver<[MessageItem]>
        /// Clean 领域实体列表驱动
        let conversations: Driver<[Conversation]>
        /// 未读总数数值驱动
        let totalUnreadCount: Driver<Int>
        /// TabBar 全局未读数角标文本（无未读时为 nil）
        let unreadBadge: Driver<String?>
        /// 导航栏“全部已读”按钮可见性驱动
        let isClearButtonVisible: Driver<Bool>
    }

    // MARK: - Private Relays

    private let repository: ConversationRepositoryType
    private let sessionsRelay = BehaviorRelay<[MessageItem]>(value: [])
    private let unreadBadgeRelay = BehaviorRelay<String?>(value: nil)
    private let isClearButtonVisibleRelay = BehaviorRelay<Bool>(value: false)

    // MARK: - Initializer

    init(repository: ConversationRepositoryType = AppContainer.shared.conversationRepository) {
        self.repository = repository
        super.init()
    }

    // MARK: - Transform

    func transform(input: Input) -> Output {
        // 1. 刷新会话列表及角标（后台查询，主线程响应）
        input.refreshTrigger
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .map { [weak self] () -> ([MessageItem], String?, Bool) in
                guard let self = self else { return ([], nil, false) }
                return self.fetchSessionSnapshot()
            }
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] (items, badge, isClearVisible) in
                guard let self = self else { return }
                self.sessionsRelay.accept(items)
                self.unreadBadgeRelay.accept(badge)
                self.isClearButtonVisibleRelay.accept(isClearVisible)
            })
            .disposed(by: disposeBag)

        // 2. 全部标记为已读
        input.readAllTrigger
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .flatMapLatest { [weak self] () -> Observable<Void> in
                guard let self = self else { return .empty() }
                return self.repository.markAllAsRead()
            }
            .map { [weak self] () -> ([MessageItem], String?, Bool) in
                guard let self = self else { return ([], nil, false) }
                if DataBaseQueryHelper.shared.queryFromSesstionsUnReadCount() > 0 {
                    DataBaseQueryHelper.shared.clearAllUnreadCounts()
                }
                return self.fetchSessionSnapshot()
            }
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] (items, badge, isClearVisible) in
                guard let self = self else { return }
                self.sessionsRelay.accept(items)
                self.unreadBadgeRelay.accept(badge)
                self.isClearButtonVisibleRelay.accept(isClearVisible)
            })
            .disposed(by: disposeBag)

        // 3. 删除指定会话及其聊天记录
        input.deleteChatTrigger
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .flatMapLatest { [weak self] chatId -> Observable<([MessageItem], String?, Bool)> in
                guard let self = self else { return .empty() }
                return self.repository.deleteConversation(chatId: chatId)
                    .map { [weak self] () -> ([MessageItem], String?, Bool) in
                        guard let self = self else { return ([], nil, false) }
                        DataBaseQueryHelper.shared.deleteFromMesssageWithId(chatId)
                        let user = DataBaseQueryHelper.shared.qureyFromChatId(chatId)
                        if let uid = user.uid, (user.unReadCount ?? 0) > 0 {
                            user.unReadCount = 0
                            DataBaseQueryHelper.shared.updateFromChatModel(user, uid: uid)
                        }
                        return self.fetchSessionSnapshot()
                    }
            }
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] (items, badge, isClearVisible) in
                guard let self = self else { return }
                self.sessionsRelay.accept(items)
                self.unreadBadgeRelay.accept(badge)
                self.isClearButtonVisibleRelay.accept(isClearVisible)
            })
            .disposed(by: disposeBag)

        // 4. 清除指定会话的未读角标
        input.clearBadgeTrigger
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .map { [weak self] (chatId: Int) -> ([MessageItem], String?, Bool) in
                guard let self = self else { return ([], nil, false) }
                let user = DataBaseQueryHelper.shared.qureyFromChatId(chatId)
                if let uid = user.uid, (user.unReadCount ?? 0) > 0 {
                    user.unReadCount = 0
                    DataBaseQueryHelper.shared.updateFromChatModel(user, uid: uid)
                }
                return self.fetchSessionSnapshot()
            }
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] (items, badge, isClearVisible) in
                guard let self = self else { return }
                self.sessionsRelay.accept(items)
                self.unreadBadgeRelay.accept(badge)
                self.isClearButtonVisibleRelay.accept(isClearVisible)
            })
            .disposed(by: disposeBag)

        let conversationsDriver = repository.observeConversations()
            .asDriver(onErrorJustReturn: [])

        let totalUnreadDriver = repository.observeTotalUnreadCount()
            .asDriver(onErrorJustReturn: 0)

        return Output(
            sessions: sessionsRelay.asDriver(),
            conversations: conversationsDriver,
            totalUnreadCount: totalUnreadDriver,
            unreadBadge: unreadBadgeRelay.asDriver(),
            isClearButtonVisible: isClearButtonVisibleRelay.asDriver()
        )
    }

    // MARK: - Private Helper

    private func fetchSessionSnapshot() -> ([MessageItem], String?, Bool) {
        let items = DataBaseQueryHelper.shared.qureyFromLastSesstions()
        let unreadCount = DataBaseQueryHelper.shared.queryFromSesstionsUnReadCount()
        let badgeValue: String?
        if unreadCount > 0 {
            badgeValue = unreadCount > 99 ? "99+" : "\(unreadCount)"
        } else {
            badgeValue = nil
        }
        let isClearVisible = unreadCount > 0
        return (items, badgeValue, isClearVisible)
    }
}
