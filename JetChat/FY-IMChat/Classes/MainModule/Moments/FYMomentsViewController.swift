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
import OSLog

class FYMomentsViewController: FYBaseIGListViewController {

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "JetChat",
        category: "Moments"
    )

    // MARK: - lazy var

    fileprivate var contentOffsetY: CGFloat = 0
    fileprivate var nextMomentSeedId: Int = 1000

    fileprivate var publish: NSObjectProtocol?
    fileprivate var location: NSObjectProtocol?
    fileprivate var delete: NSObjectProtocol?
    fileprivate var contentOffset: NSObjectProtocol?
    fileprivate var push: NSObjectProtocol?
    fileprivate var openURL: NSObjectProtocol?
    private var isLoadingMoments = false
    private var hasReachedLastPage = false
    private let feedLoader: FYMomentFeedLoading = FYMomentFeedLoader()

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

    // MARK: - life cycle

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
        loadData()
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
            make.left.top.right.equalTo(self.view);
            make.height.equalTo(kNavigaH)
        }
    }

    private func addRefreshing() {
        collectionView.mj_header = FYMomentsHeaderRefresh(refreshingBlock: { [weak self] in
            self?.hasReachedLastPage = false
            self?.loadData("moments1", replacing: true)
        })

        collectionView.mj_footer = MJRefreshAutoNormalFooter(refreshingBlock: { [weak self] in
            guard let self = self else { return }
            guard !self.hasReachedLastPage else {
                self.collectionView.mj_footer?.endRefreshingWithNoMoreData()
                return
            }
            self.loadData("moments2", replacing: false)
        })
    }

    private func loadData(_ resource: String = "moments1", replacing: Bool = true) {
        guard !isLoadingMoments else {
            collectionView.mj_header?.endRefreshing()
            collectionView.mj_footer?.endRefreshing()
            return
        }

        isLoadingMoments = true
        Task { @MainActor [weak self] in
            guard let self = self else { return }

            defer {
                self.isLoadingMoments = false
                self.collectionView.mj_header?.endRefreshing()
                if self.hasReachedLastPage {
                    self.collectionView.mj_footer?.endRefreshingWithNoMoreData()
                } else {
                    self.collectionView.mj_footer?.endRefreshing()
                }
            }

            do {
                let modelArray = try await feedLoader.load(resource: resource)
                if replacing {
                    objects.removeAll(keepingCapacity: true)
                    nextMomentSeedId = 1000
                }

                modelArray.forEach { info in
                    self.nextMomentSeedId += 1
                    info.id = self.nextMomentSeedId
                    self.objects.append(info)
                }
                hasReachedLastPage = resource == "moments2"
                requestAdapterUpdate(animated: !replacing)
            } catch is CancellationError {
                return
            } catch {
                fyLogError("朋友圈加载失败：\(error.localizedDescription)")
            }
        }
    }
}

fileprivate extension FYMomentsViewController {

    func notification() {
        publish = NotificationCenter.default.addObserver(forName: NSNotification.Name.list.publish, object: nil, queue: OperationQueue.main) {[weak self] (noti) in
            self?.loadData()
        }

        location = NotificationCenter.default.addObserver(forName: NSNotification.Name.list.location, object: nil, queue: OperationQueue.main) { (noti) in
            guard let object = noti.object as? FYMomentInfo else {
                return
            }
            FYMomentsViewController.logger.debug(
                "Moment location selected: \(object.location, privacy: .public)"
            )
        }

        delete = NotificationCenter.default.addObserver(forName: Notification.Name.list.delete, object: nil, queue: OperationQueue.main) {[weak self] (noti) in
            guard let object = noti.object as? FYMomentInfo, let self = self else {
                return
            }
            self.objects.removeAll { (element) -> Bool in
                guard let ele = element as? FYMomentInfo else {
                    return false
                }
                return ele.id == object.id
            }
            self.requestAdapterUpdate(animated: true)
        }

        contentOffset = NotificationCenter.default.addObserver(forName: NSNotification.Name.list.contentOffset, object: nil, queue: OperationQueue.main, using: {[weak self] (noti) in
            guard let offset = noti.object as? CGFloat, let self = self else {
                return
            }
            if offset < 0 { return }
            self.collectionView.setContentOffset(CGPoint(x: 0, y: offset), animated: false)
        })

        push = NotificationCenter.default.addObserver(forName: NSNotification.Name.list.push, object: nil, queue: OperationQueue.main, using: { (noti) in
            guard let userId = noti.object as? Int else {
                return
            }
            FYMomentsViewController.logger.debug("Moment profile selected: \(userId)")
        })

        openURL = NotificationCenter.default.addObserver(forName: Notification.Name.list.openURL, object: nil, queue: OperationQueue.main, using: { (noti) in
            guard let url = noti.object as? URL else {
                return
            }
            FYMomentsViewController.logger.debug(
                "Moment URL selected: \(url.absoluteString, privacy: .public)"
            )
        })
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
