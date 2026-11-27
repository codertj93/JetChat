//
//  FYMomentsViewController.swift
//  FY-JetChat
//
//  Created by Jett on 2022/4/28.
//  Copyright © 2022 Jett. All rights reserved.
//

import UIKit
import IGListKit
import IGListDiffKit
import MJRefresh
import RxSwift
import RxCocoa
import OSLog

/// 朋友圈列表控制器。
/// 遵循 RxSwift + MVVM 架构规范，由 FYMomentsViewModel 统一管理分页加载、动态点赞、评论与删除。
class FYMomentsViewController: FYBaseIGListViewController {

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "JetChat",
        category: "Moments"
    )

    // MARK: - Properties & ViewModel

    private let viewModel = FYMomentsViewModel()

    private let refreshTrigger = PublishSubject<Void>()
    private let loadMoreTrigger = PublishSubject<Void>()
    private let deleteMomentTrigger = PublishSubject<Int>()
    private let likeTrigger = PublishSubject<(momentId: Int, userName: String)>()
    private let commentTrigger = PublishSubject<(momentId: Int, comment: FYCommentInfo)>()

    fileprivate var contentOffsetY: CGFloat = 0

    fileprivate var publish: NSObjectProtocol?
    fileprivate var location: NSObjectProtocol?
    fileprivate var delete: NSObjectProtocol?
    fileprivate var contentOffset: NSObjectProtocol?
    fileprivate var push: NSObjectProtocol?
    fileprivate var openURL: NSObjectProtocol?

    private lazy var momentNavBar: FYMomentNavBar = {
        let nav = FYMomentNavBar(frame: CGRect(x: 0, y: 0, width: kScreenW, height: kNavigaH))
        nav.onClick = { [weak self] index in
            switch index {
            case 100:
                self?.navigationController?.popViewController(animated: true)
            default:
                break
            }
        }
        return nav
    }()

    // MARK: - Life Cycle

    override func listAdapter(_ listAdapter: ListAdapter, sectionControllerFor object: Any) -> ListSectionController {
        switch object {
        case is FYMomentInfo:
            let section = FYMomentBindingSection()
            return section
        default:
            return ListSectionController()
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = "朋友圈".rLocalized()

        notification()
        addRefreshing()
        refreshTrigger.onNext(())
    }

    deinit {
        [publish, location, delete, contentOffset, push, openURL].compactMap { $0 }.forEach {
            NotificationCenter.default.removeObserver($0)
        }
    }

    override func makeUI() {
        super.makeUI()
        adapter.scrollViewDelegate = self

        view.addSubview(momentNavBar)
        momentNavBar.snp.makeConstraints { make in
            make.left.top.right.equalTo(self.view)
            make.height.equalTo(kNavigaH)
        }
    }

    override func bindViewModel() {
        super.bindViewModel()

        let input = FYMomentsViewModel.Input(
            refreshTrigger: refreshTrigger.asObservable(),
            loadMoreTrigger: loadMoreTrigger.asObservable(),
            deleteMomentTrigger: deleteMomentTrigger.asObservable(),
            likeTrigger: likeTrigger.asObservable(),
            commentTrigger: commentTrigger.asObservable()
        )
        let output = viewModel.transform(input: input)

        output.moments
            .drive(onNext: { [weak self] items in
                guard let self = self else { return }
                self.objects = items
                self.requestAdapterUpdate(animated: true)
            })
            .disposed(by: rx.disposeBag)

        output.isRefreshing
            .drive(onNext: { [weak self] isRefreshing in
                if !isRefreshing {
                    self?.collectionView.mj_header?.endRefreshing()
                    self?.collectionView.mj_footer?.endRefreshing()
                }
            })
            .disposed(by: rx.disposeBag)

        output.hasReachedLastPage
            .drive(onNext: { [weak self] isLast in
                if isLast {
                    self?.collectionView.mj_footer?.endRefreshingWithNoMoreData()
                } else {
                    self?.collectionView.mj_footer?.resetNoMoreData()
                }
            })
            .disposed(by: rx.disposeBag)

        output.errorMessage
            .emit(onNext: { message in
                fyLogError(message)
            })
            .disposed(by: rx.disposeBag)
    }

    private func addRefreshing() {
        collectionView.mj_header = FYMomentsHeaderRefresh(refreshingBlock: { [weak self] in
            self?.refreshTrigger.onNext(())
        })

        collectionView.mj_footer = MJRefreshAutoNormalFooter(refreshingBlock: { [weak self] in
            self?.loadMoreTrigger.onNext(())
        })
    }
}

// MARK: - Notifications

fileprivate extension FYMomentsViewController {

    func notification() {
        publish = NotificationCenter.default.addObserver(
            forName: NSNotification.Name.list.publish,
            object: nil,
            queue: OperationQueue.main
        ) { [weak self] _ in
            self?.refreshTrigger.onNext(())
        }

        location = NotificationCenter.default.addObserver(
            forName: NSNotification.Name.list.location,
            object: nil,
            queue: OperationQueue.main
        ) { noti in
            guard let object = noti.object as? FYMomentInfo else { return }
            FYMomentsViewController.logger.debug(
                "Moment location selected: \(object.location, privacy: .public)"
            )
        }

        delete = NotificationCenter.default.addObserver(
            forName: Notification.Name.list.delete,
            object: nil,
            queue: OperationQueue.main
        ) { [weak self] noti in
            guard let object = noti.object as? FYMomentInfo else { return }
            self?.deleteMomentTrigger.onNext(object.id)
        }

        contentOffset = NotificationCenter.default.addObserver(
            forName: NSNotification.Name.list.contentOffset,
            object: nil,
            queue: OperationQueue.main
        ) { [weak self] noti in
            guard let offset = noti.object as? CGFloat, let self = self else { return }
            if offset < 0 { return }
            self.collectionView.setContentOffset(CGPoint(x: 0, y: offset), animated: false)
        }

        push = NotificationCenter.default.addObserver(
            forName: NSNotification.Name.list.push,
            object: nil,
            queue: OperationQueue.main
        ) { noti in
            guard let userId = noti.object as? Int else { return }
            FYMomentsViewController.logger.debug("Moment profile selected: \(userId)")
        }

        openURL = NotificationCenter.default.addObserver(
            forName: Notification.Name.list.openURL,
            object: nil,
            queue: OperationQueue.main
        ) { noti in
            guard let url = noti.object as? URL else { return }
            FYMomentsViewController.logger.debug(
                "Moment URL selected: \(url.absoluteString, privacy: .public)"
            )
        }
    }
}

// MARK: - <UIScrollViewDelegate>

extension FYMomentsViewController: UIScrollViewDelegate {

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        contentOffsetY = scrollView.contentOffset.y

        momentNavBar.navBarView.alpha = contentOffsetY / 150
        momentNavBar.titleLabel.alpha = contentOffsetY / 150

        if contentOffsetY / 150 > 0.6 {
            momentNavBar.isScrollUp = true
        } else {
            momentNavBar.isScrollUp = false
        }
    }
}
