//
//  ContactInfoView.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/11/30.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit

/// 联系人个人信息卡片视图，展示大尺寸头像、昵称、微信号与个性签名。
class ContactInfoView: UIView {

    // MARK: - setter

    var chatModel: MessageChatModel? {
        didSet {
            guard let model = chatModel else {
                return
            }

            nameLabel.text = model.name

            if let nickName = model.nickName, nickName.length > 0 {
                nickLabel.text = AppStrings.contactsRemarkPrefix + nickName
            } else {
                nickLabel.text = nil
            }

            uidLabel.text = "uid：\(model.uid ?? 1000)"
            if let avatar = model.avatar, !avatar.isEmpty {
                avatarView.setImageWithURL(avatar, placeholder: "ic_avatar_placeholder", style: .avatar)
            } else {
                avatarView.image = UIImage(named: "ic_avatar_placeholder")
            }
        }
    }


    // MARK: - private lazy var

    private lazy var avatarView: UIImageView = {
        let imageView = UIImageView()
        imageView.theme.backgroundColor = themed { $0.backgroundColor2 }
        imageView.cornerRadius = 5
        return imageView
    }()

    private lazy var nameLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 14)
        label.theme.textColor = themed { $0.mainTextColor1 }
        return label
    }()

    private lazy var nickLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 13)
        label.theme.textColor = themed { $0.mainTextColor2 }
        return label
    }()

    private lazy var uidLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 12)
        label.theme.textColor = themed { $0.mainTextColor2 }
        return label
    }()

    // MARK: - life cycle

    override init(frame: CGRect) {
        super.init(frame: frame)

        makeUI()
    }

    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)

        makeUI()
    }

    func makeUI() {
        self.addSubview(avatarView)
        self.addSubview(nameLabel)
        self.addSubview(nickLabel)
        self.addSubview(uidLabel)

        avatarView.snp.remakeConstraints { (make) in
            make.width.height.equalTo(60)
            make.left.equalToSuperview().offset(10)
            make.centerY.equalToSuperview()
        }

        nameLabel.snp.remakeConstraints { (make) in
            make.top.equalTo(avatarView).offset(2)
            make.left.equalTo(avatarView.snp.right).offset(10)
            make.right.lessThanOrEqualToSuperview().offset(-10)
        }

        nickLabel.snp.remakeConstraints { (make) in
            make.left.equalTo(nameLabel)
            make.top.equalTo(nameLabel.snp.bottom).offset(5)
            make.right.lessThanOrEqualToSuperview().offset(-10)
        }

        uidLabel.snp.remakeConstraints { (make) in
            make.bottom.equalTo(avatarView).offset(-2)
            make.left.equalTo(nameLabel)
            make.right.lessThanOrEqualToSuperview().offset(-10)
        }
    }
}
