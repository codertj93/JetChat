//
//  ChatMoreMenuCell.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/11/16.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit

/// 聊天键盘下方“+”更多功能扩展面板单元格，展示相册、拍摄、位置、文件等功能图标。
class ChatMoreMenuCell: UICollectionViewCell {

    // MARK: - lazy var

    var model: ChatMoreMenuConfig? {
        didSet {
            guard model != nil else {
                return
            }

            if let imageName = model?.image {
                self.imageView.image = UIImage(named: imageName)
            }
            self.titleLabel.text = model?.title ?? ""
        }
    }

    override var isHighlighted: Bool {
        didSet {
            let alpha: CGFloat = isHighlighted ? 0.6 : 1.0
            imageView.alpha = alpha
            titleLabel.alpha = alpha
        }
    }

    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.textAlignment = .center
        label.theme.textColor = themed{ $0.mainTextColor1 }
        label.font = UIFont.systemFont(ofSize: 14)
        return label
    }()

    private lazy var imageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()

    // MARK: - life cycle

    override init(frame: CGRect) {
        super.init(frame: frame)

        contentView.addSubview(imageView)
        contentView.addSubview(titleLabel)

        imageView.snp.makeConstraints { (make) in
            make.centerX.equalToSuperview()
            make.centerY.equalToSuperview().offset(-10)
            make.width.height.equalTo(36)
        }

        titleLabel.snp.makeConstraints { (make) in
            make.left.right.equalToSuperview()
            make.top.equalTo(imageView.snp.bottom)
            make.height.equalTo(21)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
