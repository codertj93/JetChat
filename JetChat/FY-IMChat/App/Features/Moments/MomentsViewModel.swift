//
//  MomentsViewModel.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

/// 朋友圈业务逻辑层 ViewModel（RxSwift + Clean Architecture）
public final class MomentsViewModel: AppBaseViewModel, AppViewModelType {

    public struct Input {
        public let refreshTrigger: Observable<Void>
        public let loadMoreTrigger: Observable<Void>
        public let likeTrigger: Observable<(momentId: Int, userName: String)>
        public let commentTrigger: Observable<(momentId: Int, comment: MomentComment)>
        public let deleteTrigger: Observable<Int>
    }

    public struct Output {
        public let moments: Driver<[Moment]>
        public let isRefreshing: Driver<Bool>
        public let hasMoreData: Driver<Bool>
        public let errorMessage: Signal<String>
    }

    private let repository: MomentRepositoryType
    private let isRefreshingRelay = BehaviorRelay<Bool>(value: false)
    private let hasMoreDataRelay = BehaviorRelay<Bool>(value: true)
    private let errorMessagePublish = PublishRelay<String>()

    private var currentPage = 1

    public init(repository: MomentRepositoryType = AppContainer.shared.momentRepository) {
        self.repository = repository
        super.init()
    }

    public func transform(input: Input) -> Output {
        let refreshStream = input.refreshTrigger
            .flatMapLatest { [weak self] () -> Observable<[Moment]> in
                guard let self = self else { return .empty() }
                self.isRefreshingRelay.accept(true)
                self.currentPage = 1
                self.hasMoreDataRelay.accept(true)
                return self.repository.loadMoments(page: 1)
                    .do(onNext: { [weak self] _ in
                        self?.isRefreshingRelay.accept(false)
                    }, onError: { [weak self] error in
                        self?.isRefreshingRelay.accept(false)
                        self?.errorMessagePublish.accept(error.localizedDescription)
                    })
            }

        let loadMoreStream = input.loadMoreTrigger
            .filter { [weak self] in self?.hasMoreDataRelay.value ?? false }
            .flatMapLatest { [weak self] () -> Observable<[Moment]> in
                guard let self = self else { return .empty() }
                self.currentPage = 2
                self.hasMoreDataRelay.accept(false) // 演示数据两页后无更多
                return self.repository.loadMoments(page: 2)
                    .do(onError: { [weak self] error in
                        self?.errorMessagePublish.accept(error.localizedDescription)
                    })
            }

        input.likeTrigger
            .flatMapLatest { [weak self] pair -> Observable<Void> in
                guard let self = self else { return .empty() }
                return self.repository.likeMoment(momentId: pair.momentId, userName: pair.userName)
            }
            .subscribe()
            .disposed(by: disposeBag)

        input.commentTrigger
            .flatMapLatest { [weak self] pair -> Observable<Void> in
                guard let self = self else { return .empty() }
                return self.repository.addComment(momentId: pair.momentId, comment: pair.comment)
            }
            .subscribe()
            .disposed(by: disposeBag)

        input.deleteTrigger
            .flatMapLatest { [weak self] id -> Observable<Void> in
                guard let self = self else { return .empty() }
                return self.repository.deleteMoment(momentId: id)
            }
            .subscribe()
            .disposed(by: disposeBag)

        let momentsDriver = Observable.merge(refreshStream, loadMoreStream)
            .asDriver(onErrorJustReturn: [])

        return Output(
            moments: momentsDriver,
            isRefreshing: isRefreshingRelay.asDriver(),
            hasMoreData: hasMoreDataRelay.asDriver(),
            errorMessage: errorMessagePublish.asSignal()
        )
    }
}
