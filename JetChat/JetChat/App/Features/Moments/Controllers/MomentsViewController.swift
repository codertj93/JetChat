//
//  MomentsViewController.swift
//  JetChat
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
import SafariServices

/// 朋友圈列表控制器。
/// 遵循 RxSwift + MVVM 架构规范，由 MomentsViewModel 统一管理分页加载、动态点赞、评论与删除。
class MomentsViewController: BaseIGListViewController {

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "JetChat",
        category: "Moments"
    )

    // MARK: - Properties & ViewModel

    private let viewModel = MomentsViewModel()

    private let refreshTrigger = PublishSubject<Void>()
    private let loadMoreTrigger = PublishSubject<Void>()
    private let deleteMomentTrigger = PublishSubject<Int>()
    private let likeTrigger = PublishSubject<(momentId: Int, userName: String)>()
    private let commentTrigger = PublishSubject<(momentId: Int, comment: CommentInfo)>()

    fileprivate var contentOffsetY: CGFloat = 0

    fileprivate var publish: NSObjectProtocol?
    fileprivate var location: NSObjectProtocol?
    fileprivate var delete: NSObjectProtocol?
    fileprivate var contentOffset: NSObjectProtocol?
    fileprivate var push: NSObjectProtocol?
    fileprivate var openURL: NSObjectProtocol?

    private lazy var momentNavBar: MomentNavBar = {
        let nav = MomentNavBar(frame: CGRect(x: 0, y: 0, width: kScreenW, height: kNavigaH))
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
        case is MomentInfo:
            let section = MomentBindingSection()
            return section
        default:
            return ListSectionController()
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = AppStrings.momentsTitle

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

        let input = MomentsViewModel.Input(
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
                appLogError(message)
            })
            .disposed(by: rx.disposeBag)
    }

    private func addRefreshing() {
        collectionView.mj_header = MomentsHeaderRefresh(refreshingBlock: { [weak self] in
            self?.refreshTrigger.onNext(())
        })

        collectionView.mj_footer = MJRefreshAutoNormalFooter(refreshingBlock: { [weak self] in
            self?.loadMoreTrigger.onNext(())
        })
    }
}

// MARK: - Notifications

fileprivate extension MomentsViewController {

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
            guard let object = noti.object as? MomentInfo else { return }
            MomentsViewController.logger.debug(
                "Moment location selected: \(object.location, privacy: .public)"
            )
        }

        delete = NotificationCenter.default.addObserver(
            forName: Notification.Name.list.delete,
            object: nil,
            queue: OperationQueue.main
        ) { [weak self] noti in
            guard let object = noti.object as? MomentInfo else { return }
            self?.deleteMomentTrigger.onNext(object.id)
        }

        contentOffset = NotificationCenter.default.addObserver(
            forName: NSNotification.Name.list.contentOffset,
            object: nil,
            queue: OperationQueue.main
        ) { [weak self] noti in
            guard let offset = noti.object as? CGFloat, let self = self else { return }
            if offset <= 0 { return }
            DispatchQueue.main.async {
                self.collectionView.setContentOffset(CGPoint(x: 0, y: offset), animated: true)
            }
        }

        push = NotificationCenter.default.addObserver(
            forName: NSNotification.Name.list.push,
            object: nil,
            queue: OperationQueue.main
        ) { [weak self] noti in
            guard let self = self else { return }
            let infoVC = ContactInfoViewController()
            if let userInfo = noti.object as? MomentUserInfo {
                let chatModel = MessageChatModel()
                chatModel.uid = userInfo.user_id
                chatModel.nickName = userInfo.user_name
                chatModel.name = userInfo.user_name
                chatModel.avatar = userInfo.avatar_url
                infoVC.chatModel = chatModel
                self.navigationController?.pushViewController(infoVC, animated: true)
            } else if let moment = noti.object as? MomentInfo {
                let chatModel = MessageChatModel()
                chatModel.uid = moment.id
                chatModel.nickName = moment.userName
                chatModel.name = moment.userName
                chatModel.avatar = moment.avatar
                infoVC.chatModel = chatModel
                self.navigationController?.pushViewController(infoVC, animated: true)
            } else if let userModel = noti.object as? MessageChatModel {
                infoVC.chatModel = userModel
                self.navigationController?.pushViewController(infoVC, animated: true)
            }
        }

        openURL = NotificationCenter.default.addObserver(
            forName: Notification.Name.list.openURL,
            object: nil,
            queue: OperationQueue.main
        ) { [weak self] noti in
            guard let self = self else { return }
            var targetURL: URL?
            if let url = noti.object as? URL {
                targetURL = url
            } else if let urlStr = noti.object as? String {
                let resolved = (urlStr.hasPrefix("http://") || urlStr.hasPrefix("https://")) ? urlStr : "https://\(urlStr)"
                targetURL = URL(string: resolved)
            }
            guard let url = targetURL else { return }

            if url.scheme == "http" || url.scheme == "https" {
                let safariVC = SFSafariViewController(url: url)
                self.present(safariVC, animated: true)
            } else {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
        }
    }
}

// MARK: - <UIScrollViewDelegate>

extension MomentsViewController: UIScrollViewDelegate {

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
