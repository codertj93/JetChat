//
//  TextMessageCell.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/11/20.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import AttributedString

/// 纯文本聊天气泡单元格，支持左右气泡背景切换、复制转发菜单与富文本排版。
class TextMessageCell: MessageBaseCell {

    // MARK: - 预缓存拉伸气泡图片（杜绝滚动复用时每次重绘拉伸图元）

    private static let senderBubbleImage: UIImage? = {
        return UIImage(named: "message_sender_background_normal")?.stretchableImage(centerStretchScale: 0.65)
    }()

    private static let receiverBubbleImage: UIImage? = {
        return UIImage(named: "message_receiver_background_normal")?.stretchableImage(centerStretchScale: 0.65)
    }()

    // MARK: - 增量布局状态缓存（避免无差别 remakeConstraints 风暴）

    private var appliedSendType: Int?
    private var appliedShowTimestamp: Bool?
    private var appliedHasEmoji: Bool?
    private var appliedContentSize: CGSize = .zero

    /// 动态计算气泡最大宽度（兼容 iPhone Duo 折叠态与展开态宽屏）
    private var kMaxWidth: CGFloat {
        return isIPhoneDuoUnfolded ? min(kScreenW * 0.58, 420.0) : (kScreenW * 0.55)
    }

    // MARK: - var lazy

    lazy var contentLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.font = UIFont.systemFont(ofSize: 15)
        switch themeService.type {
        case .light:
            label.textColor = .Color_Black_000000
        default:
            label.textColor = .Color_Black_181D21
        }
        return label
    }()

    // MARK: - life cycle

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)

        initSubview()
        setupLabelLongPressGes(cellType: .textCell)
        NotificationCenter.default.addObserver(self, selector: #selector(refreshBubbleThemeTextColor), name: .themeDidChange, object: nil)
    }

    @objc private func refreshBubbleThemeTextColor() {
        guard model?.msgType == 1 else { return }
        let textColor: UIColor = (themeService.type == .light) ? .Color_Black_000000 : .Color_Black_181D21
        if let asText = ChatFindEmotion.shared.buildAttributedText(text: model?.message, font: UIFont.systemFont(ofSize: 15), textColor: textColor) {
            contentLabel.attributed.text = asText
        } else {
            contentLabel.textColor = textColor
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    func initSubview() {
        contentView.addSubview(contentLabel)

        dateLabel.snp.remakeConstraints { (make) in
            make.top.equalToSuperview().offset(17)
            make.centerX.equalToSuperview()
            make.height.equalTo(18)
        }

        dateGradView.snp.remakeConstraints { (make) in
            make.top.equalTo(dateLabel).offset(-1)
            make.left.equalTo(dateLabel).offset(-2)
            make.bottom.equalTo(dateLabel).offset(1)
            make.right.equalTo(dateLabel).offset(2)
        }

        avatarView.snp.remakeConstraints { (make) in
            make.width.height.equalTo(40)
            make.left.equalToSuperview().offset(10)
            make.top.equalTo(dateGradView.snp.bottom).offset(5)
        }

        nameLabel.snp.remakeConstraints { (make) in
            make.top.equalTo(avatarView)
            make.left.equalTo(avatarView.snp.right).offset(3)
        }

        bubbleView.snp.remakeConstraints { (make) in
            make.top.equalTo(nameLabel.snp.bottom).offset(2)
            make.bottom.equalTo(contentLabel.snp.bottom).offset(2)
            make.left.equalTo(avatarView.snp.right)
            make.width.width.equalTo(kMaxWidth)
            make.height.equalTo(contentLabel).offset(26)
        }

        contentLabel.snp.remakeConstraints { (make) in
            make.top.equalTo(bubbleView).offset(13);
            make.left.equalTo(bubbleView).offset(20);
            make.right.equalTo(bubbleView).offset(-15);
        }

        activityIndicatorView.snp.remakeConstraints { (make) in
            make.centerY.equalTo(bubbleView)
            make.centerX.equalToSuperview()
            make.width.height.equalTo(30)
        }

        dateLabel.setContentHuggingPriority(.required, for: .horizontal)
        bubbleView.setContentHuggingPriority(.required, for: .horizontal)
    }

    override func layoutMessageCell() {
        super.layoutMessageCell()
        guard let currentModel = model, currentModel.msgType == 1 else {
            return
        }

        let showTimestamp = currentModel.showTimestamp
        updateTimestampHeaderUI(showTimestamp: showTimestamp)

        let textColor: UIColor = (themeService.type == .light) ? .Color_Black_000000 : .Color_Black_181D21
        if let asText = ChatFindEmotion.shared.buildAttributedText(text: currentModel.message, font: UIFont.systemFont(ofSize: 15), textColor: textColor) {
            contentLabel.attributed.text = asText
        } else {
            contentLabel.textColor = textColor
            contentLabel.text = currentModel.message
        }

        if let imageURL = currentModel.avatar {
            avatarView.setImageWithURL(imageURL, placeholder: "ic_avatar_placeholder", style: .avatar)
        }

        if let nickName = currentModel.nickName, !nickName.isEmpty {
            nameLabel.text = nickName
        } else {
            nameLabel.text = currentModel.name
        }

        // O(1) 读取预排版文本气泡内容尺寸（消除主线程 cellForRowAt 中的 sizeThatFits 二次排版）
        let availableWidth = contentView.bounds.width > 0 ? contentView.bounds.width : kScreenW
        let contentSize = MessageRowLayout.textBubbleSize(for: currentModel, availableWidth: availableWidth)
        if let sendType = currentModel.sendType {
            setupCellLayout(sendType: sendType, size: contentSize, showTimestamp: showTimestamp)
        }

        // O(1) 使用预缓存的九宫拉伸气泡图元
        bubbleView.image = (currentModel.sendType == 0) ? Self.senderBubbleImage : Self.receiverBubbleImage
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

// MARK: - Layout

extension TextMessageCell {

    func setupCellLayout(sendType: Int, size: CGSize, showTimestamp: Bool = true) {
        let sizeWidth  = size.width + 12
        let sizeHeight = size.height + 8
        let targetSize = CGSize(width: sizeWidth, height: sizeHeight)
        let hasEmoji = (model?.message ?? "").containEmoji
        let avatarTopOffset: CGFloat = showTimestamp ? 41 : 13

        contentLabel.preferredMaxLayoutWidth = size.width

        // 方向、时间戳显隐及 Emoji 边距均未改变时，仅做轻量级宽高增量更新，彻底避免 remakeConstraints 风暴
        if appliedSendType == sendType,
           appliedShowTimestamp == showTimestamp,
           appliedHasEmoji == hasEmoji {
            if appliedContentSize != targetSize {
                appliedContentSize = targetSize
                contentLabel.snp.updateConstraints { make in
                    make.width.equalTo(sizeWidth)
                    if sendType == 0 {
                        make.height.equalTo(sizeHeight)
                    }
                }
            }
            updateDeliveryStateUI()
            return
        }

        appliedSendType = sendType
        appliedShowTimestamp = showTimestamp
        appliedHasEmoji = hasEmoji
        appliedContentSize = targetSize

        let top: CGFloat = hasEmoji ? -10 : -12
        let bottom: CGFloat = hasEmoji ? 10 : 12

        if sendType == 0 { // 我发送的
            avatarView.snp.remakeConstraints { (make) in
                make.width.height.equalTo(40)
                make.right.equalToSuperview().offset(-10)
                make.top.equalToSuperview().offset(avatarTopOffset)
            }

            nameLabel.isHidden = true
            nameLabel.snp.remakeConstraints { (make) in
                make.top.equalTo(avatarView)
                make.right.equalTo(avatarView.snp.left).offset(-3)
                make.height.equalTo(0)
            }

            contentLabel.snp.remakeConstraints { (make) in
                make.top.equalTo(nameLabel.snp.bottom).offset(8)
                make.bottom.equalToSuperview().offset(-15)
                make.right.equalTo(avatarView.snp.left).offset(-14)
                make.width.equalTo(sizeWidth)
                make.height.equalTo(sizeHeight)
            }

            bubbleView.snp.remakeConstraints { (make) in
                make.right.equalTo(avatarView.snp.left).offset(-2)
                make.top.equalTo(contentLabel).offset(top)
                make.bottom.equalTo(contentLabel).offset(bottom)
                make.width.equalTo(contentLabel).offset(30)
            }

            activityIndicatorView.snp.remakeConstraints { (make) in
                make.centerY.equalTo(bubbleView)
                make.right.equalTo(bubbleView.snp.left)
                make.width.height.equalTo(30)
            }

            updateDeliveryStateUI()

        } else {
            avatarView.snp.remakeConstraints { (make) in
                make.width.height.equalTo(40)
                make.left.equalToSuperview().offset(10)
                make.top.equalToSuperview().offset(avatarTopOffset)
            }

            nameLabel.isHidden = false
            nameLabel.snp.remakeConstraints { (make) in
                make.top.equalTo(avatarView)
                make.left.equalTo(avatarView.snp.right).offset(3)
            }

            contentLabel.snp.remakeConstraints { (make) in
                make.top.equalTo(nameLabel.snp.bottom).offset(10)
                make.left.equalTo(avatarView.snp.right).offset(21)
                make.bottom.equalToSuperview().offset(-15)
                make.width.equalTo(sizeWidth)
            }

            bubbleView.snp.remakeConstraints { (make) in
                make.left.equalTo(avatarView.snp.right).offset(2)
                make.top.equalTo(contentLabel).offset(top)
                make.bottom.equalTo(contentLabel).offset(bottom)
                make.width.equalTo(contentLabel).offset(30)
            }

            updateDeliveryStateUI()
        }
    }
}
