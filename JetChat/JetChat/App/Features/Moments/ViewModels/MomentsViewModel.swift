//
//  MomentsViewModel.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/27.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa
import OSLog

/// 朋友圈数据与交互业务逻辑层 ViewModel。
/// 遵循 RxSwift + MVVM 架构规范，统一由 Input/Output 驱动分页加载、点赞、评论与删除事件。
final class MomentsViewModel: BaseViewModel, ViewModelType {

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "JetChat",
        category: "MomentsViewModel"
    )

    struct Input {
        /// 下拉刷新触发
        let refreshTrigger: Observable<Void>
        /// 上拉加载更多触发
        let loadMoreTrigger: Observable<Void>
        /// 删除某条动态 (momentId)
        let deleteMomentTrigger: Observable<Int>
        /// 点赞动态 (momentId, userName)
        let likeTrigger: Observable<(momentId: Int, userName: String)>
        /// 评论动态 (momentId, comment)
        let commentTrigger: Observable<(momentId: Int, comment: CommentInfo)>
    }

    struct Output {
        /// 朋友圈动态数据流驱动
        let moments: Driver<[MomentInfo]>
        /// 是否正在刷新状态驱动
        let isRefreshing: Driver<Bool>
        /// 是否已达最后一页驱动
        let hasReachedLastPage: Driver<Bool>
        /// 错误消息通知驱动
        let errorMessage: Signal<String>
    }

    private let feedLoader: MomentFeedLoading
    private let momentsRelay = BehaviorRelay<[MomentInfo]>(value: [])
    private let isRefreshingRelay = BehaviorRelay<Bool>(value: false)
    private let hasReachedLastPageRelay = BehaviorRelay<Bool>(value: false)
    private let errorMessagePublish = PublishRelay<String>()

    private var nextMomentSeedId = 1000

    init(feedLoader: MomentFeedLoading = MomentFeedLoader()) {
        self.feedLoader = feedLoader
        super.init()
    }

    func transform(input: Input) -> Output {
        // 下拉刷新加载第一页
        input.refreshTrigger
            .flatMapLatest { [weak self] () -> Observable<[MomentInfo]> in
                guard let self = self else { return .empty() }
                self.isRefreshingRelay.accept(true)
                self.hasReachedLastPageRelay.accept(false)
                return Observable.create { observer in
                    Task {
                        do {
                            let items = try await self.feedLoader.load(resource: "moments1")
                            observer.onNext(items)
                            observer.onCompleted()
                        } catch {
                            observer.onError(error)
                        }
                    }
                    return Disposables.create()
                }
            }
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] items in
                guard let self = self else { return }
                self.isRefreshingRelay.accept(false)
                self.nextMomentSeedId = 1000
                items.forEach { item in
                    self.nextMomentSeedId += 1
                    item.id = self.nextMomentSeedId
                }
                self.momentsRelay.accept(items)
            }, onError: { [weak self] error in
                self?.isRefreshingRelay.accept(false)
                self?.errorMessagePublish.accept(AppStrings.format("moments_error_refresh_failed_format", error.localizedDescription))
            })
            .disposed(by: rx.disposeBag)

        // 上拉加载更多
        input.loadMoreTrigger
            .filter { [weak self] in !(self?.hasReachedLastPageRelay.value ?? false) }
            .flatMapLatest { [weak self] () -> Observable<[MomentInfo]> in
                guard let self = self else { return .empty() }
                return Observable.create { observer in
                    Task {
                        do {
                            let items = try await self.feedLoader.load(resource: "moments2")
                            observer.onNext(items)
                            observer.onCompleted()
                        } catch {
                            observer.onError(error)
                        }
                    }
                    return Disposables.create()
                }
            }
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] items in
                guard let self = self else { return }
                var current = self.momentsRelay.value
                items.forEach { item in
                    self.nextMomentSeedId += 1
                    item.id = self.nextMomentSeedId
                    current.append(item)
                }
                self.hasReachedLastPageRelay.accept(true)
                self.momentsRelay.accept(current)
            }, onError: { [weak self] error in
                self?.errorMessagePublish.accept(AppStrings.format("moments_error_load_more_failed_format", error.localizedDescription))
            })
            .disposed(by: rx.disposeBag)

        // 删除动态
        input.deleteMomentTrigger
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] momentId in
                guard let self = self else { return }
                var current = self.momentsRelay.value
                current.removeAll { $0.id == momentId }
                self.momentsRelay.accept(current)
            })
            .disposed(by: rx.disposeBag)

        // 点赞动态
        input.likeTrigger
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] (momentId, userName) in
                guard let self = self else { return }
                let current = self.momentsRelay.value
                if let target = current.first(where: { $0.id == momentId }) {
                    if !target.comments.contains(where: { $0.person == userName && $0.comment == "👍" }) {
                        let likeComment = CommentInfo()
                        likeComment.person = userName
                        likeComment.comment = "👍"
                        target.comments.append(likeComment)
                        self.momentsRelay.accept(current)
                    }
                }
            })
            .disposed(by: rx.disposeBag)

        // 评论动态
        input.commentTrigger
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] (momentId, comment) in
                guard let self = self else { return }
                let current = self.momentsRelay.value
                if let target = current.first(where: { $0.id == momentId }) {
                    target.comments.append(comment)
                    self.momentsRelay.accept(current)
                }
            })
            .disposed(by: rx.disposeBag)

        return Output(
            moments: momentsRelay.asDriver(),
            isRefreshing: isRefreshingRelay.asDriver(),
            hasReachedLastPage: hasReachedLastPageRelay.asDriver(),
            errorMessage: errorMessagePublish.asSignal()
        )
    }
}
