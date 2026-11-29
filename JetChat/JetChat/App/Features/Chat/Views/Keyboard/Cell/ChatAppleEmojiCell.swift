//
//  ChatAppleEmojiCell.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/11/18.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit

/// 聊天表情键盘 Apple 原生表情展示单元格，支持点击表情即时上屏。
class ChatAppleEmojiCell: UICollectionViewCell {

    // MARK: - lazy var

    var model: ChatEmoticon? {
        didSet {
            guard let emoticon = model else {
                return
            }

            if emoticon.isDelete {
                emojiBtn.setTitle(nil, for: .normal)
                emojiBtn.setImage(UIImage(named: "ic_emotion_delete"), for: .normal)
                emojiBtn.setImage(UIImage(named: "ic_emotion_delete"), for: .highlighted)
            } else if emoticon.isSpace {
                emojiBtn.setImage(nil, for: .normal)
                emojiBtn.setTitle(nil, for: .normal)
            } else if let emojiCode = emoticon.emojiCode, !emojiCode.isEmpty {
                emojiBtn.setTitle(emojiCode, for: .normal)
                emojiBtn.setImage(nil, for: .normal)
            } else {
                guard let imgPath = emoticon.imgPath else {
                    return
                }

                emojiBtn.setTitle(nil, for: .normal)
                emojiBtn.setImage(ChatFindEmotion.shared.cachedImage(forPath: imgPath), for: .normal)
            }
        }
    }

    override var isHighlighted: Bool {
        didSet {
            emojiBtn.alpha = isHighlighted ? 0.5 : 1.0
        }
    }

    lazy var emojiBtn: UIButton = {
        let button = UIButton(type: .custom)
        button.backgroundColor = .clear
        button.titleLabel?.font = UIFont.systemFont(ofSize: 26)
        button.isUserInteractionEnabled = false
        return button
    }()

    // MARK: - life cycle

    override init(frame: CGRect) {
        super.init(frame: frame)

        contentView.addSubview(emojiBtn)
        emojiBtn.snp.makeConstraints { (make) in
            make.centerX.centerY.equalToSuperview()
            make.width.height.equalTo(36)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
