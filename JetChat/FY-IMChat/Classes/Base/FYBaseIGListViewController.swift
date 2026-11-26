//
//  FYBaseIGListViewController.swift
//  FY-JetChat
//
//  Created by Jett on 2022/4/28.
//  Copyright © 2022 Jett. All rights reserved.
//

import UIKit
import IGListKit
import IGListDiffKit

class FYBaseIGListViewController: FYBaseViewController {

    // MARK: - lazy var

    var objects: [ListDiffable] = [ListDiffable]()
    private var isAdapterUpdateQueued = false
    private var pendingAdapterUpdateAnimated = false

    /// 朋友圈-列表
    lazy var collectionView: UICollectionView = {
        let flowLayout = UICollectionViewFlowLayout()
        let collectionView = UICollectionView(frame: CGRect.zero, collectionViewLayout: flowLayout)
        collectionView.contentInsetAdjustmentBehavior = .never
        collectionView.backgroundColor = .clear
        return collectionView
    }()

    lazy var adapter: ListAdapter = {
        let adapter = ListAdapter(updater: ListAdapterUpdater(), viewController: self)
        return adapter
    }()

    // MARK: - life cycle

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        self.navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        self.view.endEditing(true)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.theme.backgroundColor = themed { $0.FYColor_BackgroundColor_V5 }

        self.fd_prefersNavigationBarHidden = true
        self.modalPresentationCapturesStatusBarAppearance = false

        view.addSubview(collectionView)
        adapter.collectionView = collectionView
        adapter.dataSource = self

        makeUI()
        createViewModel()
        bindViewModel()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if collectionView.bounds.size != view.bounds.size {
            collectionView.frame = view.bounds
            collectionView.collectionViewLayout.invalidateLayout()
        }
    }

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: { [weak self] _ in
            self?.collectionView.collectionViewLayout.invalidateLayout()
        }, completion: { [weak self] _ in
            guard let self = self else { return }
            self.collectionView.frame = self.view.bounds
            self.requestAdapterUpdate(animated: false)
        })
    }

    /// 将 IGListKit 更新合并到下一次主线程布局周期，避免尺寸变化期间同步刷新触发布局断言。
    func requestAdapterUpdate(animated: Bool) {
        pendingAdapterUpdateAnimated = pendingAdapterUpdateAnimated || animated
        guard !isAdapterUpdateQueued else { return }
        isAdapterUpdateQueued = true

        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.isAdapterUpdateQueued = false
            guard self.isViewLoaded else { return }

            let shouldAnimate = self.pendingAdapterUpdateAnimated
            self.pendingAdapterUpdateAnimated = false
            self.collectionView.collectionViewLayout.invalidateLayout()
            self.adapter.performUpdates(animated: shouldAnimate, completion: nil)
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        view.endEditing(true)
        kActiveWindow?.endEditing(true)
    }
}

// MARK: - <ListAdapterDataSource>

extension FYBaseIGListViewController : ListAdapterDataSource {

    func objects(for listAdapter: ListAdapter) -> [ListDiffable] {
        return objects
    }

    func listAdapter(_ listAdapter: ListAdapter, sectionControllerFor object: Any) -> ListSectionController {
        return ListSectionController()
    }

    func emptyView(for listAdapter: ListAdapter) -> UIView? {
        // 无数据时collectionView的展示
        return nil
    }
}

extension Notification.Name {

    struct list {
        /// 发布通知
        static let publish = Notification.Name("list-publish")
        /// 删除通知
        static let delete = Notification.Name("list-delete")
        /// 定位通知
        static let location = Notification.Name("list-location")
        /// collectionview的评论列表定位到当前通知
        static let contentOffset = Notification.Name("list-contentOffset")
        /// 跳转通知
        static let push = Notification.Name("list-push")
        /// 打开URL通知
        static let openURL = Notification.Name("list-openURL")
    }
}


extension NSObject {
    /// 返回类名
    static var fy_className: String {
        get {
            let a = NSStringFromClass(self)
            let className = a.split(separator: ".").last
            return String(className!)
        }
    }
}


public extension UITableView {
    /// 获取当前`cell`实例
    func cell<T>(_ cellClass: T.Type, reuseIdentifier: String? = nil, fromNib: Bool = false) -> T where T : UITableViewCell {
        let identifier = reuseIdentifier ?? cellClass.fy_className
        var cell = dequeueReusableCell(withIdentifier: identifier) as? T
        if cell == nil {
            if fromNib {
                cell = Bundle.main.loadNibNamed(cellClass.fy_className, owner: self
                                                , options: nil)?.last as? T
            }else {
                cell = T(style: .default, reuseIdentifier: identifier)
            }
        }
        return cell!
    }
}

public extension UICollectionView {

    /// 获取当前`cell`实例
    func cell<T>(_ cellClass: T.Type, indexPath: IndexPath, reuseIdentifier: String? = nil, fromNib: Bool = false) -> T where T : UICollectionViewCell {
        let identifier = reuseIdentifier ?? cellClass.fy_className
        if fromNib {
            register(UINib(nibName: cellClass.fy_className, bundle: nil), forCellWithReuseIdentifier: identifier)
        }else {
            register(cellClass, forCellWithReuseIdentifier: identifier)
        }
        return dequeueReusableCell(withReuseIdentifier: identifier, for: indexPath) as! T
    }
}

