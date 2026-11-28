//
//  GroupListViewModel.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

/// 群聊列表业务逻辑层 ViewModel（RxSwift + Clean Architecture）
public final class GroupListViewModel: AppBaseViewModel, AppViewModelType {

    public struct Input {
        public let refreshTrigger: Observable<Void>
        public let addMockGroupTrigger: Observable<Void>
        public let clearAllGroupsTrigger: Observable<Void>
    }

    public struct Output {
        public let groups: Driver<[Contact]>
        public let groupCountText: Driver<String>
    }

    private let repository: GroupRepositoryType

    public init(repository: GroupRepositoryType = AppContainer.shared.groupRepository) {
        self.repository = repository
        super.init()
    }

    public func transform(input: Input) -> Output {
        input.addMockGroupTrigger
            .flatMapLatest { [weak self] () -> Observable<Void> in
                guard let self = self else { return .empty() }
                return self.repository.addMockGroup()
            }
            .subscribe()
            .disposed(by: disposeBag)

        input.clearAllGroupsTrigger
            .flatMapLatest { [weak self] () -> Observable<Void> in
                guard let self = self else { return .empty() }
                return self.repository.clearAllGroups()
            }
            .subscribe()
            .disposed(by: disposeBag)

        let groupsDriver = repository.observeGroups()
            .asDriver(onErrorJustReturn: [])

        let countTextDriver = groupsDriver
            .map { "\($0.count) 个群聊" }

        return Output(
            groups: groupsDriver,
            groupCountText: countTextDriver
        )
    }
}
