//
//  CommentThumbView.swift
//  JetChat
//
//  Created by Jett on 2020/5/11.
//  Copyright © 2022 Jett. All rights reserved.
//

import Foundation
import UIKit

/// 点赞头像
class CommentThumbView: NineImageView {

    /// 动态计算点赞头像尺寸（兼容 iPhone Duo 折叠态与展开态）
    static var itemWidth: CGFloat {
        return min(44.0, (kScreenW - 30 - 16 * 2) / 7.0)
    }

    var onClick: ((Int)->Void)?

    override func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.cell(NineImageViewCell.self, indexPath: indexPath)
        cell.imageView.setImageWithURL(images[indexPath.item], style: .avatar)
        if isRounds {
            cell.imageView.layer.cornerRadius = 5
            cell.imageView.layer.masksToBounds = true
        }
        return cell
    }

    override func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return CGSize(width: CommentThumbView.itemWidth, height: CommentThumbView.itemWidth)
    }

    override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        appLogDebug("朋友圈点赞头像索引：\(indexPath.item)")
        onClick?(indexPath.item)
    }
}
