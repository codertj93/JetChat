//
//  FYContactsInfoViewModel.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2026/11/27.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

/// 个人/联系人信息业务逻辑层 ViewModel。
/// 遵循 RxSwift + MVVM 架构规范，统一由 Input/Output 驱动。
final class FYContactsInfoViewModel: BaseViewModel, ViewModelType {

    struct Input {
        /// 当前联系人模型输入
        let chatModel: Observable<FYMessageChatModel?>
        /// 点击“发消息”事件
        let sendMessageTrigger: Observable<Void>
        /// 点击“设置备注名”事件
        let remarkTrigger: Observable<Void>
    }

    struct Output {
        /// 联系人数据流驱动
        let chatModel: Driver<FYMessageChatModel?>
        /// 菜单选项列表驱动（单聊时显示“设置备注名”）
        let menuItems: Driver<[String]>
        /// 导航至聊天页面信号
        let navigateToChat: Signal<FYMessageChatModel>
        /// 导航至修改备注页面信号
        let navigateToEditRemark: Signal<FYMessageChatModel>
    }

    private let chatModelRelay = BehaviorRelay<FYMessageChatModel?>(value: nil)
    private let menuItemsRelay = BehaviorRelay<[String]>(value: [])
    private let navigateToChatPublish = PublishRelay<FYMessageChatModel>()
    private let navigateToEditRemarkPublish = PublishRelay<FYMessageChatModel>()

    func transform(input: Input) -> Output {
        // 绑定模型与菜单选项
        input.chatModel
            .subscribe(onNext: { [weak self] model in
                guard let self = self else { return }
                self.chatModelRelay.accept(model)
                if let model = model, model.chatType == 1 {
                    self.menuItemsRelay.accept(["设置备注名".rLocalized()])
                } else {
                    self.menuItemsRelay.accept([])
                }
            })
            .disposed(by: rx.disposeBag)

        // 响应发消息操作
        input.sendMessageTrigger
            .compactMap { [weak self] in self?.chatModelRelay.value }
            .bind(to: navigateToChatPublish)
            .disposed(by: rx.disposeBag)

        // 响应修改备注名操作
        input.remarkTrigger
            .compactMap { [weak self] in self?.chatModelRelay.value }
            .bind(to: navigateToEditRemarkPublish)
            .disposed(by: rx.disposeBag)

        return Output(
            chatModel: chatModelRelay.asDriver(),
            menuItems: menuItemsRelay.asDriver(),
            navigateToChat: navigateToChatPublish.asSignal(),
            navigateToEditRemark: navigateToEditRemarkPublish.asSignal()
        )
    }
}
