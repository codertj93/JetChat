//
//  ContactListViewModel.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

/// 通讯录好友列表业务逻辑层 ViewModel（RxSwift + Clean Architecture）
public final class ContactListViewModel: AppBaseViewModel, AppViewModelType {

    public struct Input {
        public let refreshTrigger: Observable<Void>
        public let addMockContactTrigger: Observable<Void>
        public let clearAllContactsTrigger: Observable<Void>
    }

    public struct Output {
        public let contacts: Driver<[Contact]>
        public let contactCountText: Driver<String>
    }

    private let repository: ContactRepositoryType

    public init(repository: ContactRepositoryType = AppContainer.shared.contactRepository) {
        self.repository = repository
        super.init()
    }

    public func transform(input: Input) -> Output {
        input.addMockContactTrigger
            .flatMapLatest { [weak self] () -> Observable<Void> in
                guard let self = self else { return .empty() }
                return self.repository.addMockContact()
            }
            .subscribe()
            .disposed(by: disposeBag)

        input.clearAllContactsTrigger
            .flatMapLatest { [weak self] () -> Observable<Void> in
                guard let self = self else { return .empty() }
                return self.repository.clearAllContacts()
            }
            .subscribe()
            .disposed(by: disposeBag)

        let contactsDriver = repository.observeContacts()
            .asDriver(onErrorJustReturn: [])

        let countTextDriver = contactsDriver
            .map { "\($0.count) 位联系人" }

        return Output(
            contacts: contactsDriver,
            contactCountText: countTextDriver
        )
    }
}
