//
//  FYSesstionListViewModel.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2026/11/27.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa
import OSLog

/// 会话列表业务逻辑层 ViewModel。
/// 遵循大厂 MVVM 架构规范，统一由 Input/Output 驱动，将数据库 IO 与数据变换从 ViewController 解耦并移至后台线程。
final class FYSesstionListViewModel: BaseViewModel, ViewModelType {

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "JetChat",
        category: "SessionViewModel"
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
    }

    struct Output {
        /// 会话列表数据流
        let sessions: Driver<[FYMessageItem]>
        /// TabBar 全局未读数角标（无未读时为 nil）
        let unreadBadge: Driver<String?>
        /// 导航栏“全部已读”按钮可见性驱动
        let isClearButtonVisible: Driver<Bool>
    }

    // MARK: - 私有状态 Relay

    private let sessionsRelay = BehaviorRelay<[FYMessageItem]>(value: [])
    private let unreadBadgeRelay = BehaviorRelay<String?>(value: nil)
    private let isClearButtonVisibleRelay = BehaviorRelay<Bool>(value: false)

    // MARK: - 业务转换

    func transform(input: Input) -> Output {
        // 1. 刷新会话列表及角标（后台查询，主线程响应）
        input.refreshTrigger
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .map { [weak self] () -> ([FYMessageItem], String?, Bool) in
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
            .disposed(by: rx.disposeBag)

        // 2. 全部标记为已读
        input.readAllTrigger
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .map { [weak self] () -> ([FYMessageItem], String?, Bool) in
                guard let self = self else { return ([], nil, false) }
                if FYDBQueryHelper.shared.queryFromSesstionsUnReadCount() > 0 {
                    FYDBQueryHelper.shared.clearAllUnreadCounts()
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
            .disposed(by: rx.disposeBag)

        // 3. 删除指定会话及其聊天记录
        input.deleteChatTrigger
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .map { [weak self] (chatId: Int) -> ([FYMessageItem], String?, Bool) in
                guard let self = self else { return ([], nil, false) }
                FYDBQueryHelper.shared.deleteFromMesssageWithId(chatId)
                let user = FYDBQueryHelper.shared.qureyFromChatId(chatId)
                if let uid = user.uid, (user.unReadCount ?? 0) > 0 {
                    user.unReadCount = 0
                    FYDBQueryHelper.shared.updateFromChatModel(user, uid: uid)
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
            .disposed(by: rx.disposeBag)

        // 4. 清除指定会话的未读角标
        input.clearBadgeTrigger
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .map { [weak self] (chatId: Int) -> ([FYMessageItem], String?, Bool) in
                guard let self = self else { return ([], nil, false) }
                let user = FYDBQueryHelper.shared.qureyFromChatId(chatId)
                if let uid = user.uid, (user.unReadCount ?? 0) > 0 {
                    user.unReadCount = 0
                    FYDBQueryHelper.shared.updateFromChatModel(user, uid: uid)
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
            .disposed(by: rx.disposeBag)

        return Output(
            sessions: sessionsRelay.asDriver(),
            unreadBadge: unreadBadgeRelay.asDriver(),
            isClearButtonVisible: isClearButtonVisibleRelay.asDriver()
        )
    }

    // MARK: - 数据聚合

    /// 后台线程读取会话快照与角标状态
    private func fetchSessionSnapshot() -> ([FYMessageItem], String?, Bool) {
        let items = FYDBQueryHelper.shared.qureyFromLastSesstions()
        let unreadCount = FYDBQueryHelper.shared.queryFromSesstionsUnReadCount()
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
