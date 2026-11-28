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

/// 设置/修改好友备注名业务逻辑层 ViewModel
public final class EditRemarkViewModel: AppBaseViewModel, AppViewModelType {

    public struct Input {
        public let remarkText: Observable<String>
        public let saveTrigger: Observable<Void>
    }

    public struct Output {
        public let initialRemark: Driver<String>
        public let isSaveEnabled: Driver<Bool>
        public let saveSuccess: Signal<Void>
    }

    private let contact: Contact
    private let repository: ContactRepositoryType
    private let saveSuccessPublish = PublishRelay<Void>()

    public init(
        contact: Contact,
        repository: ContactRepositoryType = AppContainer.shared.contactRepository
    ) {
        self.contact = contact
        self.repository = repository
        super.init()
    }

    public func transform(input: Input) -> Output {
        let initialRemarkDriver = Driver.just(contact.nickName)

        let isSaveEnabledDriver = input.remarkText
            .map { text in
                let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                return !trimmed.isEmpty && trimmed.count <= 10
            }
            .asDriver(onErrorJustReturn: false)

        input.saveTrigger
            .withLatestFrom(input.remarkText)
            .flatMapLatest { [weak self] newRemark -> Observable<Void> in
                guard let self = self else { return .empty() }
                let trimmed = newRemark.trimmingCharacters(in: .whitespacesAndNewlines)
                return self.repository.updateRemark(id: self.contact.id, newRemark: trimmed)
            }
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] in
                self?.saveSuccessPublish.accept(())
            })
            .disposed(by: disposeBag)

        return Output(
            initialRemark: initialRemarkDriver,
            isSaveEnabled: isSaveEnabledDriver,
            saveSuccess: saveSuccessPublish.asSignal()
        )
    }
}
