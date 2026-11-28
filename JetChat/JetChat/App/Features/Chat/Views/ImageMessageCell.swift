//
//  ImageMessageCell.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/11/27.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit

/// 图片消息聊天单元格，自适应媒体原图比例并支持点击原位缩放全屏预览。
class ImageMessageCell: MessageBaseCell {

    override var menuAnchorView: UIView {
        return pictureView
    }

    private var mediaSize = CGSize(width: 80, height: 120)

    // MARK: - var lazy

    lazy var pictureView: UIImageView = {
        let imageView = UIImageView()
        imageView.backgroundColor = .random
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 10
        imageView.layer.cornerCurve = .continuous
        return imageView
    }()

    lazy var pictureTap: UITapGestureRecognizer = {
        let tap = UITapGestureRecognizer(target: self, action: #selector(pictureTapAction(_:)))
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
        setupLabelLongPressGes(cellType: .imageCell)
        if let longPress = longPressGesture {
            pictureTap.require(toFail: longPress)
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

        pictureView.isUserInteractionEnabled = true
        pictureView.addGestureRecognizer(self.pictureTap)
        contentView.addSubview(pictureView)
        pictureView.snp.remakeConstraints { (make) in
            make.top.equalTo(nameLabel.snp.bottom).offset(5)
            make.left.equalTo(avatarView.snp.right).offset(5)
            make.bottom.equalTo(self.contentView).offset(-17).priority(.high)
            make.width.equalTo(mediaSize.width)
            make.height.equalTo(mediaSize.height)
        }

        activityIndicatorView.snp.remakeConstraints { (make) in
            make.centerY.equalTo(pictureView)
            make.centerX.equalToSuperview()
            make.width.height.equalTo(30)
        }

        dateLabel.setContentHuggingPriority(.required, for: .horizontal)
        pictureView.setContentHuggingPriority(.required, for: .horizontal)
    }

    override func layoutMessageCell() {
        super.layoutMessageCell()
        guard let msgType = model?.msgType, msgType == 2 else {
            return
        }

        dateLabel.text = model?.date

        if let avatarURL = model?.avatar {
            avatarView.setImageWithURL(avatarURL, style: .avatar)
        }

        let availableWidth = contentView.bounds.width > 0 ? contentView.bounds.width : kScreenW
        mediaSize = MediaLayout.displaySize(imageURL: model?.image, availableWidth: availableWidth)

        if let imageURL = model?.image {
            pictureView.setImageWithURL(imageURL) { [weak self] result in
                guard let self = self else { return }
                if case let .success(imageResult) = result {
                    let image = imageResult.image
                    guard image.size.height > 0 else { return }
                    let actualRatio = image.size.width / image.size.height
                    MediaLayout.updateAspectRatio(for: imageURL, ratio: actualRatio)
                    let currentAvailableWidth = self.contentView.bounds.width > 0 ? self.contentView.bounds.width : kScreenW
                    let updatedSize = MediaLayout.displaySize(imageURL: imageURL, availableWidth: currentAvailableWidth)
                    if abs(updatedSize.width - self.mediaSize.width) > 2 || abs(updatedSize.height - self.mediaSize.height) > 2 {
                        self.mediaSize = updatedSize
                        if let sendType = self.model?.sendType {
                            self.setupCellLayout(sendType: sendType)
                        }
                    }
                }
            }
        }

        if model?.nickName.isBlank == false {
            nameLabel.text = model?.nickName
        } else {
            nameLabel.text = model?.name
        }

        // 重新布局
        if let sendType = model?.sendType {
            setupCellLayout(sendType: sendType)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }


    // MARK: - Action

    @objc func pictureTapAction(_ tap: UITapGestureRecognizer) {
        if let dataModel = self.model {
            delegate?.cell(self, didTapPictureAt: dataModel)
        }
    }

}


// MARK: - Layout

extension ImageMessageCell {

    func setupCellLayout(sendType: Int) {

        if sendType == 0 { //我发送的
            avatarView.snp.remakeConstraints { (make) in
                make.width.height.equalTo(40)
                make.right.equalToSuperview().offset(-10)
                make.top.equalTo(dateGradView.snp.bottom).offset(5)
            }

            nameLabel.isHidden = true
            nameLabel.snp.remakeConstraints { (make) in
                make.top.equalTo(avatarView)
                make.right.equalTo(avatarView.snp.left).offset(-3)
                make.height.equalTo(0)
            }

            pictureView.snp.remakeConstraints { (make) in
                make.top.equalTo(nameLabel)
                make.right.equalTo(avatarView.snp.left).offset(-5)
                make.bottom.equalTo(self.contentView).offset(-17).priority(.high)
                make.width.equalTo(mediaSize.width)
                make.height.equalTo(mediaSize.height)
            }

            activityIndicatorView.snp.remakeConstraints { (make) in
                make.centerY.equalTo(pictureView)
                make.right.equalTo(pictureView.snp.left)
                make.width.height.equalTo(30)
            }

            // start
            activityStartAnimating()

        } else {
            avatarView.snp.remakeConstraints { (make) in
                make.width.height.equalTo(40)
                make.left.equalToSuperview().offset(10)
                make.top.equalTo(dateGradView.snp.bottom).offset(5)
            }

            nameLabel.isHidden = false
            nameLabel.snp.remakeConstraints { (make) in
                make.top.equalTo(avatarView)
                make.left.equalTo(avatarView.snp.right).offset(3)
            }

            pictureView.snp.remakeConstraints { (make) in
                make.top.equalTo(nameLabel.snp.bottom).offset(5)
                make.left.equalTo(avatarView.snp.right).offset(5)
                make.bottom.equalTo(self.contentView).offset(-17).priority(.high)
                make.width.equalTo(mediaSize.width)
                make.height.equalTo(mediaSize.height)
            }
        }
    }

}
