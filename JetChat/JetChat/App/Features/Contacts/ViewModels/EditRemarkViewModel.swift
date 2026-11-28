//
//  EditRemarkViewModel.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

/// 设置/修改好友备注名业务逻辑层统一 ViewModel。
/// 遵循 RxSwift + MVVM-C 与 Clean Architecture 架构规范，统一由 Input/Output 驱动。
final class EditRemarkViewModel: AppBaseViewModel, AppViewModelType {

    // MARK: - Input / Output 契约定义

    struct Input {
        /// 当前传入的 MessageChatModel
        let chatModel: Observable<MessageChatModel?>
        /// 文本框实时输入流
        let textInput: Observable<String>
        /// 点击“保存”触发事件
        let saveTrigger: Observable<Void>

        init(
            chatModel: Observable<MessageChatModel?> = .empty(),
            textInput: Observable<String>,
            saveTrigger: Observable<Void>
        ) {
            self.chatModel = chatModel
            self.textInput = textInput
            self.saveTrigger = saveTrigger
        }
    }

    struct Output {
        /// 初始备注名驱动
        let initialText: Driver<String>
        /// 保存按钮是否可用驱动
        let isSaveEnabled: Driver<Bool>
        /// 保存成功完成信号
        let saveSuccess: Signal<Void>
    }

    // MARK: - Private Relays

    private let contact: Contact?
    private let repository: ContactRepositoryType
    private let chatModelRelay = BehaviorRelay<MessageChatModel?>(value: nil)
    private let textInputRelay = BehaviorRelay<String>(value: "")
    private let saveSuccessPublish = PublishRelay<Void>()

    // MARK: - Initializer

    init(
        contact: Contact? = nil,
        repository: ContactRepositoryType = AppContainer.shared.contactRepository
    ) {
        self.contact = contact
        self.repository = repository
        super.init()
    }

    // MARK: - Transform

    func transform(input: Input) -> Output {
        // 绑定模型与初始备注名
        let initialTextDriver: Driver<String>
        if let contact = contact {
            initialTextDriver = Driver.just(contact.nickName)
        } else {
            initialTextDriver = input.chatModel
                .map { model -> String in
                    guard let nickName = model?.nickName, !nickName.isBlank else { return "" }
                    return nickName
                }
                .asDriver(onErrorJustReturn: "")
        }

        input.chatModel
            .subscribe(onNext: { [weak self] model in
                self?.chatModelRelay.accept(model)
            })
            .disposed(by: disposeBag)

        input.textInput
            .bind(to: textInputRelay)
            .disposed(by: disposeBag)

        let isSaveEnabledDriver = input.textInput
            .map { text in
                let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                return !trimmed.isEmpty && trimmed.count <= 12
            }
            .asDriver(onErrorJustReturn: false)

        input.saveTrigger
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .flatMapLatest { [weak self] () -> Observable<Void> in
                guard let self = self else { return .empty() }
                let newNickName = self.textInputRelay.value.trimmingCharacters(in: .whitespacesAndNewlines)

                if let contact = self.contact {
                    return self.repository.updateRemark(id: contact.id, newRemark: newNickName)
                }

                if let model = self.chatModelRelay.value, let uid = model.uid {
                    model.nickName = newNickName
                    DataBaseQueryHelper.shared.updateFromChatModel(model, uid: uid)
                    DataBaseQueryHelper.shared.updatePeerMessagesNickName(newNickName, forChatId: uid)
                }
                return .just(())
            }
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] in
                guard let self = self else { return }
                NotificationCenter.default.post(name: .needRefreshSessionList, object: nil)
                NotificationCenter.default.post(name: .needRefreshChatInfoList, object: nil)
                self.saveSuccessPublish.accept(())
            })
            .disposed(by: disposeBag)

        return Output(
            initialText: initialTextDriver,
            isSaveEnabled: isSaveEnabledDriver,
            saveSuccess: saveSuccessPublish.asSignal()
        )
    }
}
