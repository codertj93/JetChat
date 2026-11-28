//
//  ContactDetailViewModel.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

/// 联系人详情业务逻辑层 ViewModel
public final class ContactDetailViewModel: AppBaseViewModel, AppViewModelType {

    public struct Input {
        public let contactId: Observable<Int>
        public let sendMessageTrigger: Observable<Void>
        public let editRemarkTrigger: Observable<Void>
    }

    public struct Output {
        public let contact: Driver<Contact?>
        public let isRemarkEnabled: Driver<Bool>
        public let navigateToChat: Signal<Contact>
        public let navigateToEditRemark: Signal<Contact>
    }

    private let repository: ContactRepositoryType
    private let contactRelay = BehaviorRelay<Contact?>(value: nil)
    private let navigateToChatPublish = PublishRelay<Contact>()
    private let navigateToEditRemarkPublish = PublishRelay<Contact>()

    public init(
        initialContact: Contact? = nil,
        repository: ContactRepositoryType = AppContainer.shared.contactRepository
    ) {
        self.repository = repository
        self.contactRelay.accept(initialContact)
        super.init()
    }

    public func transform(input: Input) -> Output {
        input.contactId
            .flatMapLatest { [weak self] id -> Observable<Contact?> in
                guard let self = self else { return .empty() }
                return self.repository.getContact(byId: id)
            }
            .bind(to: contactRelay)
            .disposed(by: disposeBag)

        input.sendMessageTrigger
            .compactMap { [weak self] in self?.contactRelay.value }
            .bind(to: navigateToChatPublish)
            .disposed(by: disposeBag)

        input.editRemarkTrigger
            .compactMap { [weak self] in self?.contactRelay.value }
            .bind(to: navigateToEditRemarkPublish)
            .disposed(by: disposeBag)

        let isRemarkEnabled = contactRelay
            .map { $0?.chatType == 1 }
            .asDriver(onErrorJustReturn: true)

        return Output(
            contact: contactRelay.asDriver(),
            isRemarkEnabled: isRemarkEnabled,
            navigateToChat: navigateToChatPublish.asSignal(),
            navigateToEditRemark: navigateToEditRemarkPublish.asSignal()
        )
    }
}
