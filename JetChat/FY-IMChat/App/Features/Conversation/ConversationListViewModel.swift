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

/// 会话列表业务逻辑层 ViewModel（RxSwift + Clean Architecture）
public final class ConversationListViewModel: AppBaseViewModel, AppViewModelType {

    public struct Input {
        /// 手动刷新会话列表
        public let refreshTrigger: Observable<Void>
        /// 全部标为已读
        public let markAllAsReadTrigger: Observable<Void>
        /// 删除特定会话
        public let deleteConversationTrigger: Observable<Int>
    }

    public struct Output {
        /// 会话列表数据流驱动
        public let conversations: Driver<[Conversation]>
        /// 未读总数角标驱动
        public let totalUnreadCount: Driver<Int>
        /// 一键已读按钮可见性
        public let isMarkReadButtonVisible: Driver<Bool>
    }

    private let repository: ConversationRepositoryType

    public init(repository: ConversationRepositoryType = AppContainer.shared.conversationRepository) {
        self.repository = repository
        super.init()
    }

    public func transform(input: Input) -> Output {
        input.markAllAsReadTrigger
            .flatMapLatest { [weak self] () -> Observable<Void> in
                guard let self = self else { return .empty() }
                return self.repository.markAllAsRead()
            }
            .subscribe()
            .disposed(by: disposeBag)

        input.deleteConversationTrigger
            .flatMapLatest { [weak self] chatId -> Observable<Void> in
                guard let self = self else { return .empty() }
                return self.repository.deleteConversation(chatId: chatId)
            }
            .subscribe()
            .disposed(by: disposeBag)

        let conversationsDriver = repository.observeConversations()
            .asDriver(onErrorJustReturn: [])

        let totalUnreadDriver = repository.observeTotalUnreadCount()
            .asDriver(onErrorJustReturn: 0)

        let isMarkReadVisible = totalUnreadDriver
            .map { $0 > 0 }

        return Output(
            conversations: conversationsDriver,
            totalUnreadCount: totalUnreadDriver,
            isMarkReadButtonVisible: isMarkReadVisible
        )
    }
}
