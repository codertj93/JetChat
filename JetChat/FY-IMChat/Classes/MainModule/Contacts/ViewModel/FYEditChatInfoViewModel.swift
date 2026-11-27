//
//  FYEditChatInfoViewModel.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2026/11/27.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

/// 修改备注名业务逻辑层 ViewModel。
/// 遵循 RxSwift + MVVM 架构规范，统一由 Input/Output 驱动，负责文本验证、保存和后台持久化。
final class FYEditChatInfoViewModel: BaseViewModel, ViewModelType {

    struct Input {
        /// 当前传入的模型
        let chatModel: Observable<FYMessageChatModel?>
        /// 文本框实时输入流
        let textInput: Observable<String>
        /// 点击“保存”触发事件
        let saveTrigger: Observable<Void>
    }

    struct Output {
        /// 初始备注名驱动
        let initialText: Driver<String>
        /// 保存按钮是否可见/可用驱动
        let isSaveEnabled: Driver<Bool>
        /// 保存成功并通知刷新的完成信号
        let saveSuccess: Signal<Void>
    }

    private let chatModelRelay = BehaviorRelay<FYMessageChatModel?>(value: nil)
    private let textInputRelay = BehaviorRelay<String>(value: "")
    private let saveSuccessPublish = PublishRelay<Void>()

    func transform(input: Input) -> Output {
        // 绑定模型与初始备注名
        let initialTextDriver = input.chatModel
            .do(onNext: { [weak self] model in
                self?.chatModelRelay.accept(model)
            })
            .map { model -> String in
                guard let nickName = model?.nickName, !nickName.isBlank else { return "" }
                return nickName
            }
            .asDriver(onErrorJustReturn: "")

        // 绑定文本输入
        input.textInput
            .bind(to: textInputRelay)
            .disposed(by: rx.disposeBag)

        // 按钮显示状态：文本非空时显示保存
        let isSaveEnabled = input.textInput
            .map { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .asDriver(onErrorJustReturn: false)

        // 保存操作：后台数据库写入与通知触发
        input.saveTrigger
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .compactMap { [weak self] () -> (FYMessageChatModel, Int, String)? in
                guard let self = self,
                      let model = self.chatModelRelay.value,
                      let uid = model.uid else { return nil }
                let newNickName = self.textInputRelay.value.trimmingCharacters(in: .whitespacesAndNewlines)
                model.nickName = newNickName
                FYDBQueryHelper.shared.updateFromChatModel(model, uid: uid)
                FYDBQueryHelper.shared.updatePeerMessagesNickName(newNickName, forChatId: uid)
                return (model, uid, newNickName)
            }
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] _ in
                guard let self = self else { return }
                NotificationCenter.default.post(name: .kNeedRefreshSesstionList, object: nil)
                NotificationCenter.default.post(name: .kNeedRefreshChatInfoList, object: nil)
                self.saveSuccessPublish.accept(())
            })
            .disposed(by: rx.disposeBag)

        return Output(
            initialText: initialTextDriver,
            isSaveEnabled: isSaveEnabled,
            saveSuccess: saveSuccessPublish.asSignal()
        )
    }
}
