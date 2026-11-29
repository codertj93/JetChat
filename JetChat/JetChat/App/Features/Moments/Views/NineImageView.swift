//
//  NineImageView.swift
//  JetChat
//
//  Created by Jett on 2022/4/14.
//  Copyright © 2022 Jett. All rights reserved.
//

import Kingfisher
import JXPhotoBrowser
import UIKit

/// 朋友圈九宫格单图尺寸（随 iPhone Duo 折展状态动态计算，展开态限制最大单图宽度为 140pt）
public var mImageW: CGFloat {
    let available = min(kScreenW - 156.0, 420.0)
    return max(70.0, floor(available / 3.0))
}

/// 朋友圈多图九宫格网格视图，根据图片数量自适应单图、四宫格与九宫格排版布局。
class NineImageView: UICollectionView {

    var images = [String]() {
        didSet {
            reloadData()
        }
    }

    var isRounds = false

    init(frame: CGRect) {
        let layout = UICollectionViewFlowLayout()
        layout.minimumInteritemSpacing = 5
        layout.minimumLineSpacing = 5
        super.init(frame: frame, collectionViewLayout: layout)
        delegate = self
        dataSource = self
        backgroundColor = .clear
        contentInsetAdjustmentBehavior = .never
    }

    required init?(coder: NSCoder) {
        fatalError()
    }

    @objc var onPreviewImages: (([String], IndexPath, UIView)->Void)?
}

extension NineImageView: UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return images.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.cell(NineImageViewCell.self, indexPath: indexPath)
        cell.imageView.setImageWithURL(images[indexPath.item], placeholder: R.image.ic_placeholder() ?? UIImage())
        if isRounds {
            cell.imageView.layer.cornerRadius = 5
            cell.imageView.layer.masksToBounds = true
        }
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        // 不能动态设置size
        return CGSize(width: mImageW, height: mImageW)
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        appLogDebug("打开朋友圈九宫格预览，索引：\(indexPath.item)")

        guard !images.isEmpty else { return }
        if let cell = collectionView.cellForItem(at: indexPath) as? NineImageViewCell {
            onPreviewImages?(images, indexPath, cell.imageView)
        } else {
            onPreviewImages?(images, indexPath, collectionView)
        }
    }
}

/// 朋友圈九宫格单图展示单元格，封装图片自适应填充与圆角剪裁。
class NineImageViewCell: UICollectionViewCell {

    lazy var imageView: UIImageView = {
        let iv = UIImageView()
        iv.contentMode = .scaleAspectFill
        iv.clipsToBounds = true
        iv.autoresizesSubviews = true
        iv.clearsContextBeforeDrawing = true
        return iv
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.addSubview(imageView)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        imageView.frame = contentView.bounds
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
