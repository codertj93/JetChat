//
//  ConversationCell.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/11/28.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit

/// 首页会话列表项单元格，呈现会话头像、红点未读数角标、最新消息摘要与时间戳。
class ConversationCell: UITableViewCell {

    var avatarOnClick: (()->Void)?

    var model: MessageItem? {
        didSet {
            guard let msgItem = model else {
                return
            }

            if msgItem.nickName.isBlank == false {
                nameLabel.text = msgItem.nickName
            } else {
                nameLabel.text = msgItem.name
            }

            if msgItem.msgType == 2 {
                messageLabel.text = AppStrings.chatMessageTagImage
            } else if msgItem.msgType == 3 {
                messageLabel.text = AppStrings.chatMessageTagVideo
            } else {
                messageLabel.text = msgItem.message
            }

            if let doubleDate = msgItem.date?.stringToTimeStamp().doubleValue {
                dateLabel.text = msgItem.date?.detailDate24Week(time: doubleDate * 1000)
            }
            if let avatar = msgItem.avatar, !avatar.isEmpty {
                avatarView.setImageWithURL(avatar, placeholder: "ic_avatar_placeholder", style: .avatar)
            } else {
                avatarView.image = UIImage(named: "ic_avatar_placeholder")
            }

            if let unReadCount = msgItem.unReadCount, unReadCount > 0 {
                if unReadCount <= 99 {
                    badgeLabel.text = "\(unReadCount)"
                } else {
                    badgeLabel.text = "99+"
                }
                badgeLabel.isHidden = false
            } else {
                badgeLabel.isHidden = true
                badgeLabel.text = nil
            }
        }
    }

    // MARK: - var lazy

    private lazy var avatarView: UIImageView = {
        let imageView = UIImageView()
        imageView.cornerRadius = 7
        imageView.tapClosure { [weak self] in
            self?.avatarTapAction()
        }
        return imageView
    }()

    private lazy var nameLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 15)
        label.theme.textColor = themed { $0.mainTextColor1 }
        return label
    }()

    private lazy var badgeLabel: UILabel = {
        let label = UILabel()
        label.isHidden = true
        label.textColor = .white
        label.backgroundColor = .systemRed
        label.font = .PingFangRegular(10)
        label.textAlignment = .center
        label.layer.cornerRadius = 8
        label.layer.masksToBounds = true
        return label
    }()

    private lazy var messageLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 14)
        label.theme.textColor = themed { $0.mainTextColor10 }
        return label
    }()

    private lazy var dateLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 12)
        label.textAlignment = .right
        label.theme.textColor = themed { $0.mainTextColor2 }
        return label
    }()

    lazy var lineView: UIView = {
        let v = UIView()
        v.theme.backgroundColor = themed { $0.borderColor2 }
        return v
    }()

    // MARK: - life cycle

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        selectionStyle = .none
    }

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)

        setupSubview()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setupSubview() {
        selectionStyle = .default
        self.theme.backgroundColor = themed { $0.backgroundColor5 }
        selectedBackgroundView = UIView()
        selectedBackgroundView?.theme.backgroundColor = themed {
            $0.borderColor2.withAlphaComponent(0.28)
        }

        contentView.addSubview(avatarView)
        contentView.addSubview(nameLabel)
        contentView.addSubview(dateLabel)
        contentView.addSubview(messageLabel)
        contentView.addSubview(badgeLabel)
        contentView.addSubview(lineView)

        avatarView.snp.makeConstraints { (make) in
            make.left.equalToSuperview().offset(14)
            make.centerY.equalToSuperview()
            make.width.height.equalTo(60)
        }

        badgeLabel.snp.makeConstraints { (make) in
            make.right.equalTo(avatarView).offset(6)
            make.top.equalTo(avatarView).offset(-4)
            make.height.equalTo(16)
            make.width.greaterThanOrEqualTo(16)
        }

        dateLabel.snp.makeConstraints { (make) in
            make.right.equalToSuperview().offset(-14)
            make.top.equalTo(avatarView)
        }
        dateLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        dateLabel.setContentHuggingPriority(.required, for: .horizontal)

        nameLabel.snp.makeConstraints { (make) in
            make.left.equalTo(avatarView.snp.right).offset(12)
            make.top.equalTo(avatarView)
            make.right.lessThanOrEqualTo(dateLabel.snp.left).offset(-8)
        }

        messageLabel.snp.makeConstraints { (make) in
            make.left.equalTo(nameLabel)
            make.top.equalTo(nameLabel.snp.bottom).offset(20)
            make.right.equalToSuperview().offset(-14)
        }

        lineView.snp.makeConstraints { make in
            make.bottom.right.equalToSuperview()
            make.left.equalTo(avatarView)
            make.height.equalTo(0.7)
        }
    }

    // MARK: - Action

    @objc
    func avatarTapAction() {
        if avatarOnClick != nil {
            avatarOnClick!()
        }
    }
}
