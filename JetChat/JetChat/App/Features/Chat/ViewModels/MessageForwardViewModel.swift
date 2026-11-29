//
//  MessageForwardViewModel.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/27.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa
import OSLog

/// 消息转发业务逻辑层 ViewModel。
/// 遵循 RxSwift + MVVM 架构规范，统一由 Input/Output 管理好友与群聊候选列表加载、目标选择与转发入库。
final class MessageForwardViewModel: BaseViewModel, ViewModelType {

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "JetChat",
        category: "MessageForward"
    )

    struct Input {
        /// 转发类型（好友 / 群聊）
        let forwardStyle: Observable<ForwardStyle>
        /// 用户选中某一个候选转发目标
        let selectTarget: Observable<MessageChatModel>
        /// 确认执行转发触发（传入待转发的原消息实体）
        let sendForwardTrigger: Observable<MessageItem?>
    }

    struct Output {
        /// 可转发的目标列表
        let targets: Driver<[MessageChatModel]>
        /// 当前选中的目标驱动
        let selectedTarget: Driver<MessageChatModel?>
        /// 是否显示发送按钮驱动
        let isSendButtonVisible: Driver<Bool>
        /// 转发完成成功信号
        let forwardSuccess: Signal<Void>
        /// 错误消息通知驱动
        let errorMessage: Signal<String>
    }

    private let targetsRelay = BehaviorRelay<[MessageChatModel]>(value: [])
    private let selectedTargetRelay = BehaviorRelay<MessageChatModel?>(value: nil)
    private let forwardSuccessPublish = PublishRelay<Void>()
    private let errorMessagePublish = PublishRelay<String>()

    func transform(input: Input) -> Output {
        input.forwardStyle
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .map { [weak self] style -> [MessageChatModel] in
                guard let self = self else { return [] }
                return self.loadTargets(for: style)
            }
            .observe(on: MainScheduler.instance)
            .bind(to: targetsRelay)
            .disposed(by: rx.disposeBag)

        input.selectTarget
            .bind(to: selectedTargetRelay)
            .disposed(by: rx.disposeBag)

        let isSendVisible = selectedTargetRelay
            .map { $0 != nil }
            .asDriver(onErrorJustReturn: false)

        input.sendForwardTrigger
            .compactMap { [weak self] originalMessage -> (MessageItem, MessageChatModel)? in
                guard let self = self,
                      let original = originalMessage,
                      let target = self.selectedTargetRelay.value else { return nil }
                return (original, target)
            }
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .map { (original: MessageItem, target: MessageChatModel) -> Void in
                guard let uid = target.uid else { return }
                let msgItem = MessageItem()
                msgItem.message = original.message
                msgItem.chatId = uid
                msgItem.sendType = 0 // 始终是发送方
                msgItem.name = original.name
                msgItem.avatar = original.avatar
                msgItem.date = Date().chatTimestampString
                msgItem.msgType = original.msgType
                msgItem.chatType = target.chatType ?? 1
                if original.msgType == 2 {
                    msgItem.image = original.image
                } else if original.msgType == 3 {
                    msgItem.video = original.video
                    msgItem.image = original.image
                }

                // 写入数据库（DBQueryHelper 内部会自动同步更新 sessionTable 快照）
                DataBaseQueryHelper.shared.insertFromMessage(msgItem)
            }
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] in
                guard let self = self else { return }
                Self.logger.info("Message forwarded successfully.")
                self.forwardSuccessPublish.accept(())
            }, onError: { [weak self] error in
                self?.errorMessagePublish.accept(AppStrings.format("chat_forward_failed_format", error.localizedDescription))
            })
            .disposed(by: rx.disposeBag)

        return Output(
            targets: targetsRelay.asDriver(),
            selectedTarget: selectedTargetRelay.asDriver(),
            isSendButtonVisible: isSendVisible,
            forwardSuccess: forwardSuccessPublish.asSignal(),
            errorMessage: errorMessagePublish.asSignal()
        )
    }

    private func loadTargets(for style: ForwardStyle) -> [MessageChatModel] {
        switch style {
        case .friend:
            return DataBaseQueryHelper.shared.qureyFromChatsWithType(1)
        case .grouped:
            return DataBaseQueryHelper.shared.qureyFromChatsWithType(2)
        }
    }
}
