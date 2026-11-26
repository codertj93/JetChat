//
//  ChatMoreMenuView.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2019/11/14.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit

/// 更多功能菜单每页行数
private let kRowNumber = 2
/// 更多功能菜单每页列数
private let kColumnNumber = 4
/// 单页菜单项数量
private let kMoreMenuCellNumberOfOnePage = kRowNumber * kColumnNumber

/// 更多功能面板点击代理协议
protocol ChatMoreMenuViewDelegate: AnyObject {
    /// 点击选中指定功能项
    func menu(_ view: ChatMoreMenuView, DidSelected type: ChatMoreMenuType)
}

extension ChatMoreMenuViewDelegate {
    func menu(_ view: ChatMoreMenuView, DidSelected type: ChatMoreMenuType) {}
}

/// 聊天底部更多功能面板视图（图片、拍照、视频、位置等）
final class ChatMoreMenuView: UIView {

    // MARK: - Properties

    weak var delegate: ChatMoreMenuViewDelegate?

    /// 控制分页指示器显隐
    var hidePageController: Bool = false {
        didSet {
            pageControl.alpha = hidePageController ? 0.0 : 1.0
            UIView.animate(withDuration: 0.15, delay: 0, options: .curveEaseOut) {
                self.pageControl.isHidden = self.hidePageController
            }
            if !dataSource.isEmpty && collectionView.numberOfItems(inSection: 0) > 0 {
                collectionView.setContentOffset(.zero, animated: false)
                pageControl.currentPage = 0
            }
        }
    }

    var pageIndicatorTintColor: UIColor? {
        didSet {
            guard let color = pageIndicatorTintColor else { return }
            pageControl.pageIndicatorTintColor = color
        }
    }

    var currentPageIndicatorTintColor: UIColor? {
        didSet {
            guard let color = currentPageIndicatorTintColor else { return }
            pageControl.currentPageIndicatorTintColor = color
        }
    }

    lazy var dataSource: [ChatMoreMnueConfig] = {
        return [
            ChatMoreMnueConfig(title: "图片".rLocalized(), image: "ic_more_album", type: .album),
            ChatMoreMnueConfig(title: "拍照".rLocalized(), image: "ic_more_camera", type: .camera),
            ChatMoreMnueConfig(title: "视频".rLocalized(), image: "ic_more_video", type: .video),
            ChatMoreMnueConfig(title: "位置".rLocalized(), image: "ic_more_location", type: .location),
            ChatMoreMnueConfig(title: "语音".rLocalized(), image: "ic_more_voice", type: .voice),
            ChatMoreMnueConfig(title: "钱包".rLocalized(), image: "ic_more_wallet", type: .wallet),
            ChatMoreMnueConfig(title: "转账".rLocalized(), image: "ic_more_pay", type: .pay),
            ChatMoreMnueConfig(title: "名片".rLocalized(), image: "ic_more_friendcard", type: .friendcard),
            ChatMoreMnueConfig(title: "收藏".rLocalized(), image: "ic_more_favorite", type: .favorite),
            ChatMoreMnueConfig(title: "隐藏".rLocalized(), image: "ic_more_sight", type: .sight)
        ]
    }()

    // MARK: - UI Components

    lazy var collectionView: UICollectionView = {
        let layout = ChatKeyboardFlowLayout(column: kColumnNumber, row: kRowNumber)
        let collection = UICollectionView(frame: self.bounds, collectionViewLayout: layout)
        collection.theme.backgroundColor = themed { $0.FYColor_BackgroundColor_V14 }
        collection.register(cellWithClass: ChatMoreMenuCell.self)
        collection.showsHorizontalScrollIndicator = false
        collection.showsVerticalScrollIndicator = false
        collection.dataSource = self
        collection.delegate = self
        collection.isPagingEnabled = true
        return collection
    }()

    lazy var pageControl: UIPageControl = {
        let pager = UIPageControl()
        pager.backgroundColor = .clear
        pager.theme.pageIndicatorTintColor = themed { $0.FYColor_BorderColor_V1 }
        pager.theme.currentPageIndicatorTintColor = themed { $0.FYColor_Main_TextColor_V3 }
        pager.currentPage = 0
        pager.isUserInteractionEnabled = false
        pager.isHidden = true
        pager.numberOfPages = (self.dataSource.count + kMoreMenuCellNumberOfOnePage - 1) / kMoreMenuCellNumberOfOnePage
        return pager
    }()

    // MARK: - Life Cycle

    override init(frame: CGRect) {
        super.init(frame: frame)
        makeUI()
        reloadData()
    }

    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        makeUI()
        reloadData()
    }

    // MARK: - Setup

    private func makeUI() {
        theme.backgroundColor = themed { $0.FYColor_BackgroundColor_V14 }

        addSubview(pageControl)
        addSubview(collectionView)

        pageControl.snp.makeConstraints { make in
            make.bottom.equalTo(safeAreaLayoutGuide.snp.bottom)
            make.centerX.equalToSuperview()
            make.height.equalTo(30)
        }

        collectionView.snp.makeConstraints { make in
            make.top.left.right.equalToSuperview()
            make.bottom.equalTo(pageControl.snp.top)
        }
    }

    func reloadData() {
        setNeedsUpdateConstraints()
        layoutIfNeeded()

        pageControl.numberOfPages = (dataSource.count + kMoreMenuCellNumberOfOnePage - 1) / kMoreMenuCellNumberOfOnePage

        UIView.animate(withDuration: 0.15, delay: 0, options: .curveEaseOut) {
            self.pageControl.alpha = 1.0
            self.pageControl.isHidden = false
        }

        DispatchQueue.main.async {
            self.collectionView.reloadData()
        }
    }
}

// MARK: - UICollectionViewDataSource & Delegate

extension ChatMoreMenuView: UICollectionViewDataSource, UICollectionViewDelegate {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return dataSource.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withClass: ChatMoreMenuCell.self, for: indexPath)
        if let model = dataSource[safe: indexPath.row] {
            cell.model = model
        }
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if let model = dataSource[safe: indexPath.row], let type = model.type {
            delegate?.menu(self, DidSelected: type)
        }
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        guard scrollView == collectionView else { return }
        let pageWidth = scrollView.bounds.width > 0 ? scrollView.bounds.width : kScreenW
        let page = Int(round(scrollView.contentOffset.x / pageWidth))
        pageControl.currentPage = max(0, min(page, pageControl.numberOfPages - 1))
    }
}
