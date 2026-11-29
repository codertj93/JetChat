//
//  VideoMessageCell.swift
//  JetChat
//
//  Created by fangyuan on 2019/12/22.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit

/// 视频消息聊天单元格，展示视频封面缩略图、播放时长、播放三角图标并支持调用播放器。
class VideoMessageCell: MessageBaseCell {

    override var menuAnchorView: UIView {
        return videoImageView
    }

    private var mediaSize = CGSize(width: 100, height: 145)
    private var appliedSendType: Int?
    private var appliedShowTimestamp: Bool?
    private var appliedMediaSize: CGSize = .zero

    // MARK: - var lazy

    lazy var videoImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.theme.backgroundColor = themed { $0.backgroundColor2 }
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 10
        imageView.layer.cornerCurve = .continuous
        return imageView
    }()

    lazy var playImgView: UIImageView = {
        let image = UIImage(named: "play_btn_normal")
        let imageView = UIImageView(image: image)
        return imageView
    }()

    lazy var videoTap: UITapGestureRecognizer = {
        let tap = UITapGestureRecognizer(target: self, action: #selector(videoTapAction(_:)))
        return tap
    }()

    // MARK: - life cycle

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)

        initSubview()
        setupLabelLongPressGes(cellType: .videoCell)
        if let longPress = longPressGesture {
            videoTap.require(toFail: longPress)
        }
    }

    func initSubview() {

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

        videoImageView.isUserInteractionEnabled = true
        videoImageView.addGestureRecognizer(self.videoTap)
        contentView.addSubview(videoImageView)
        videoImageView.snp.remakeConstraints { (make) in
            make.top.equalTo(nameLabel.snp.bottom).offset(5)
            make.left.equalTo(avatarView.snp.right).offset(5)
            make.bottom.equalTo(self.contentView).offset(-17).priority(.high)
            make.width.equalTo(mediaSize.width)
            make.height.equalTo(mediaSize.height)
        }

        videoImageView.addSubview(playImgView)
        videoImageView.bringSubviewToFront(playImgView)
        playImgView.snp.makeConstraints { (make) in
            make.center.equalToSuperview()
            make.size.equalTo(CGSize(width: 40, height: 40))
        }

        activityIndicatorView.snp.remakeConstraints { (make) in
            make.centerY.equalTo(videoImageView)
            make.centerX.equalToSuperview()
            make.width.height.equalTo(30)
        }

        dateLabel.setContentHuggingPriority(.required, for: .horizontal)
        videoImageView.setContentHuggingPriority(.required, for: .horizontal)
    }

    override func layoutMessageCell() {
        super.layoutMessageCell()
        guard let currentModel = model, currentModel.msgType == 3 else {
            return
        }

        let showTimestamp = currentModel.showTimestamp
        updateTimestampHeaderUI(showTimestamp: showTimestamp)

        if let avatarURL = currentModel.avatar {
            avatarView.setImageWithURL(avatarURL, style: .avatar)
        }

        let availableWidth = contentView.bounds.width > 0 ? contentView.bounds.width : kScreenW
        mediaSize = MediaLayout.displaySize(imageURL: currentModel.image, videoURL: currentModel.video, availableWidth: availableWidth)

        if let imageURL = currentModel.image {
            videoImageView.setImageWithURL(imageURL) { result in
                if case let .success(imageResult) = result {
                    let image = imageResult.image
                    guard image.size.height > 0 else { return }
                    let actualRatio = image.size.width / image.size.height
                    MediaLayout.updateAspectRatio(for: imageURL, ratio: actualRatio)
                }
            }
        }

        if currentModel.nickName.isBlank == false {
            nameLabel.text = currentModel.nickName
        } else {
            nameLabel.text = currentModel.name
        }

        // 重新布局
        if let sendType = currentModel.sendType {
            setupCellLayout(sendType: sendType, showTimestamp: showTimestamp)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }

    // MARK: - Action

    @objc func videoTapAction(_ tap: UITapGestureRecognizer) {
        if let videoModel = self.model {
            delegate?.cell(self, didTapVideoAt: videoModel)
        }
    }

}


// MARK: - Layout

extension VideoMessageCell {

    func setupCellLayout(sendType: Int, showTimestamp: Bool = true) {
        let avatarTopOffset: CGFloat = showTimestamp ? 41 : 13

        // 方向与时间戳显隐状态未改变时，仅更新视频封面宽高约束，杜绝 remakeConstraints 风暴
        if appliedSendType == sendType, appliedShowTimestamp == showTimestamp {
            if appliedMediaSize != mediaSize {
                appliedMediaSize = mediaSize
                videoImageView.snp.updateConstraints { make in
                    make.width.equalTo(mediaSize.width)
                    make.height.equalTo(mediaSize.height)
                }
            }
            updateDeliveryStateUI()
            return
        }

        appliedSendType = sendType
        appliedShowTimestamp = showTimestamp
        appliedMediaSize = mediaSize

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

            videoImageView.snp.remakeConstraints { (make) in
                make.top.equalTo(nameLabel)
                make.right.equalTo(avatarView.snp.left).offset(-5)
                make.bottom.equalTo(self.contentView).offset(-17).priority(.high)
                make.width.equalTo(mediaSize.width)
                make.height.equalTo(mediaSize.height)
            }

            activityIndicatorView.snp.remakeConstraints { (make) in
                make.centerY.equalTo(videoImageView)
                make.right.equalTo(videoImageView.snp.left)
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

            videoImageView.snp.remakeConstraints { (make) in
                make.top.equalTo(nameLabel.snp.bottom).offset(5)
                make.left.equalTo(avatarView.snp.right).offset(5)
                make.bottom.equalTo(self.contentView).offset(-17).priority(.high)
                make.width.equalTo(mediaSize.width)
                make.height.equalTo(mediaSize.height)
            }

            updateDeliveryStateUI()
        }
    }

}
