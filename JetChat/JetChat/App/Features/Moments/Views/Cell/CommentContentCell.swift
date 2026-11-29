//
//  CommentContentCell.swift
//  JetChat
//
//  Created by Jett on 2020/6/9.
//  Copyright © 2022 Jett. All rights reserved.
//

import Foundation
import UIKit

/// 朋友圈单条评论展示单元格，支持点击评论者头像与富文本昵称点击事件。
class CommentContentCell: UITableViewCell {

    fileprivate lazy var avatarImageView: UIImageView = {
        let iv = UIImageView()
        iv.layer.cornerRadius = 5
        iv.layer.masksToBounds = true
        iv.isUserInteractionEnabled = true
        let tap = UITapGestureRecognizer(target: self, action: #selector(viewClick(_:)))
        iv.addGestureRecognizer(tap)
        return iv
    }()

    fileprivate lazy var titleBtn: UIButton = {
        let btn = UIButton(type: .custom)
        btn.theme.titleColor(from: themed { $0.mainTextColor1 }, for: .normal)
        btn.titleLabel?.font = UIFont.systemFont(ofSize: 14)
        btn.contentHorizontalAlignment = .left
        btn.addTarget(self, action: #selector(click(_:)), for: .touchUpInside)
        return btn
    }()

    fileprivate lazy var contentLabel: MomentLabel = {
        let lb = MomentLabel()
        lb.font = UIFont.systemFont(ofSize: 14)
        lb.theme.textColor = themed{ $0.mainTextColor3 }
        lb.numberOfLines = 0
        return lb
    }()

    var comment: CommentInfo? {
        didSet {
            guard let comment = comment else {
                avatarImageView.image = nil
                titleBtn.setTitle(nil, for: .normal)
                contentLabel.text = nil
                return
            }
            avatarImageView.setImageWithURL(
                comment.avatar_url,
                placeholder: R.image.ic_avatar_placeholder() ?? UIImage(),
                style: .avatar
            )
            titleBtn.setTitle(comment.person, for: .normal)

            if let parent = comment.reply, !parent.isEmpty {
                contentLabel.text = AppStrings.format("moments_reply_content_format", parent, comment.comment)
            } else {
                contentLabel.text = comment.comment
            }
        }
    }

    var onClick: ((CommentContentClickAction)->Void)?
    var onTextClick: (()->Void)?

    static func getHeight(_ model: CommentInfo) -> CGFloat {
        let font = UIFont.systemFont(ofSize: 14)
        let width = kScreenW - 50 - 34 - MomentHeaderCell.padding * 2
        let height = 50 + model.comment.textSize(width, font: font).height - font.lineHeight
        return height
    }

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        self.selectionStyle = .none
        self.backgroundColor = .clear

        contentView.addSubview(avatarImageView)
        contentView.addSubview(titleBtn)
        contentView.addSubview(contentLabel)
        setMultiLabel(contentLabel)

        avatarImageView.snp.makeConstraints { (make) in
            make.width.height.equalTo(40)
            make.leading.equalToSuperview()
            make.top.equalTo(5)
        }

        titleBtn.snp.makeConstraints { (make) in
            make.leading.equalTo(avatarImageView.snp.trailing).offset(5)
            make.top.equalTo(avatarImageView)
            make.height.equalTo(18)
            make.trailing.lessThanOrEqualToSuperview().offset(-5)
        }

        contentLabel.snp.makeConstraints { (make) in
            make.leading.equalTo(titleBtn)
            make.trailing.lessThanOrEqualToSuperview().offset(-5)
            make.top.equalTo(titleBtn.snp.bottom)
        }
    }

    private func setMultiLabel(_ label: MomentLabel) {
        let reply = MomentLabelType.custom(pattern: "回复(.+)：", start: 2, tender: -1)
        label.customColor = [reply: .Color_Blue_375793]
        label.enabledTypes = [.URL, .phone, reply]
        label.handleNormalTap {[weak self] text in
            self?.onTextClick?()
        }
        label.handleCustomTap(reply) {[weak self] (text) in
            self?.onClick?(.reply)
        }
        label.handleURLTap { (text) in
            NotificationCenter.default.post(name: NSNotification.Name.list.openURL, object: text)
        }
        label.handlePhoneTap { [weak self] phone in
            guard let self = self, let vc = self.findViewController() else { return }
            UIAlertController.show(
                title: phone,
                message: nil,
                confirmTitle: L10n.commonConfirm,
                cancelTitle: L10n.commonCancel,
                from: vc
            ) {
                if let url = URL(string: "telprompt://\(phone)") ?? URL(string: "tel://\(phone)") {
                    UIApplication.shared.open(url, options: [:], completionHandler: nil)
                }
            }
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    @objc private func viewClick(_ ges: UIGestureRecognizer) {
        onClick?(.avatar)
    }

    @objc private func click(_ btn: UIButton) {
        onClick?(.title)
    }
}
