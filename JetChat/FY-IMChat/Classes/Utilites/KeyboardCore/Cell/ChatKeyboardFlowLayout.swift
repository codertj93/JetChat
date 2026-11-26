//
//  ChatKeyboardFlowLayout.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2019/11/16.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit

/// 聊天底部面板（表情网格 / 更多菜单）横向分页流水布局
final class ChatKeyboardFlowLayout: UICollectionViewFlowLayout {

    /// 缓存所有 Cell 的布局属性
    private var attributesArr: [UICollectionViewLayoutAttributes] = []
    /// 每页列数
    private var col: Int = 0
    /// 每页行数
    private var row: Int = 0

    init(column: Int, row: Int) {
        super.init()
        self.col = column
        self.row = row
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepare() {
        super.prepare()
        attributesArr.removeAll()

        guard let collectionView = collectionView, col > 0, row > 0 else {
            return
        }
        let collectionW = collectionView.bounds.width > 0 ? collectionView.bounds.width : kScreenW
        let collectionH = collectionView.bounds.height > 0 ? collectionView.bounds.height : 180.0

        let itemW: CGFloat = collectionW / CGFloat(col)
        let itemH: CGFloat = min(itemW, collectionH / CGFloat(row))

        itemSize = CGSize(width: itemW, height: itemH)
        minimumLineSpacing = 0
        minimumInteritemSpacing = 0
        scrollDirection = .horizontal

        collectionView.isPagingEnabled = true
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.showsVerticalScrollIndicator = false

        let verticalMargin = max(0, (collectionH - CGFloat(row) * itemH) * 0.5)

        let itemsCount = collectionView.numberOfItems(inSection: 0)
        let itemsPerPage = col * row

        for itemIndex in 0..<itemsCount {
            let indexPath = IndexPath(item: itemIndex, section: 0)
            let attributes = UICollectionViewLayoutAttributes(forCellWith: indexPath)

            let page = itemIndex / itemsPerPage
            let indexInPage = itemIndex % itemsPerPage
            let columnIndex = indexInPage % col
            let rowIndex = indexInPage / col

            let x = itemW * CGFloat(columnIndex) + CGFloat(page) * collectionW
            let y = verticalMargin + itemH * CGFloat(rowIndex)

            attributes.frame = CGRect(x: x, y: y, width: itemW, height: itemH)
            attributesArr.append(attributes)
        }
    }

    override func layoutAttributesForElements(in rect: CGRect) -> [UICollectionViewLayoutAttributes]? {
        return attributesArr.filter { rect.intersects($0.frame) }
    }

    override var collectionViewContentSize: CGSize {
        guard let collectionView = collectionView, col > 0, row > 0 else {
            return .zero
        }
        let collectionW = collectionView.bounds.width > 0 ? collectionView.bounds.width : kScreenW
        let itemsCount = collectionView.numberOfItems(inSection: 0)
        let itemsPerPage = col * row
        let pageCount = (itemsCount + itemsPerPage - 1) / itemsPerPage
        return CGSize(width: collectionW * CGFloat(max(1, pageCount)), height: collectionView.bounds.height)
    }

    override func shouldInvalidateLayout(forBoundsChange newBounds: CGRect) -> Bool {
        guard let oldBounds = collectionView?.bounds else { return false }
        return oldBounds.size != newBounds.size
    }
}
