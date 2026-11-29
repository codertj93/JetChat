//
//  MomentsHeaderRefresh.swift
//  JetChat
//
//  Created by Jett on 2022/4/28.
//  Copyright © 2022 Jett. All rights reserved.
//

import UIKit
import MJRefresh

fileprivate let kHeaderHeight: CGFloat = 60

/// 朋友圈下拉刷新控件，支持微信风格动态旋转菊花与下拉弹性回弹动画。
class MomentsHeaderRefresh: MJRefreshHeader {

    private lazy var rotateImageView: UIImageView = {
        let imageView = UIImageView(image: R.image.ic_album_reflash())
        return imageView
    }()

    // MARK: - prepare

    override func prepare() {
        super.prepare()

        self.ignoredScrollViewContentInsetTop = -60
        self.mj_h = kHeaderHeight

        self.addSubview(rotateImageView)
        self.mj_y = -self.mj_h - self.ignoredScrollViewContentInsetTop;
    }

    override func placeSubviews() {
        super.placeSubviews()

        self.rotateImageView.frame = CGRect(x: 30, y: 30, width: 30, height: 30)
    }

    // MARK: - ScrollViewPanStateDidChange

    override func scrollViewPanStateDidChange(_ change: [AnyHashable : Any]?) {
        super.scrollViewPanStateDidChange(change)

        self.mj_y = -self.mj_h - self.ignoredScrollViewContentInsetTop
        let scrollViewOffsetY: CGFloat = self.scrollView?.mj_offsetY ?? 0
        let pullingY: CGFloat = abs(scrollViewOffsetY + kNavigaH +
                                     self.ignoredScrollViewContentInsetTop)

        if pullingY >= kHeaderHeight {
            let marginY: CGFloat = -kHeaderHeight - (pullingY - kHeaderHeight) -
            self.ignoredScrollViewContentInsetTop

            self.mj_y = marginY
        }

        UIView.animate(withDuration: 1.35) {
            self.rotateImageView.transform = CGAffineTransform(rotationAngle: CGFloat.pi / 2).concatenating(self.rotateImageView.transform)
        }
    }

    // MARK: - MJRefreshState

    override var state: MJRefreshState {
        didSet {
            switch state {
            case .idle:
                self.rotateImageView.isHidden = true
                self.rotateImageView.layer.removeAnimation(forKey: "refreshRotation")
            case .pulling:
                self.rotateImageView.isHidden = false
            case .refreshing:
                self.rotateImageView.isHidden = false
                let animation = CABasicAnimation(keyPath: "transform.rotation.z")
                animation.toValue = Double.pi * 2.0
                animation.duration = 1.0
                animation.repeatCount = .infinity
                animation.isCumulative = true
                self.rotateImageView.layer.add(animation, forKey: "refreshRotation")
            default:
                break
            }
        }
    }
}
