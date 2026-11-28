//
//  MessageBaseCell.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/11/23.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit

enum RootCellType {
    case textCell
    case imageCell
    case viodeCell
}

enum MenuShowStyle {
    case share
    case copy
    case delete
}

protocol MessageBaseCellDelegate: AnyObject {
    func cell(_ cell: MessageBaseCell, didMenu style: MenuShowStyle, model: MessageItem)
    func cell(_ cell: MessageBaseCell, didTapAvatarAt model: MessageItem)
    func cell(_ cell: MessageBaseCell, didTapPictureAt model: MessageItem)
    func cell(_ cell: MessageBaseCell, didTapVideoAt model: MessageItem)
}

extension MessageBaseCellDelegate {
    func cell(_ cell: MessageBaseCell, didMenu style: MenuShowStyle, model: MessageItem) {}
    func cell(_ cell: MessageBaseCell, didTapAvatarAt model: MessageItem) {}
    func cell(_ cell: MessageBaseCell, didTapPictureAt model: MessageItem) {}
    func cell(_ cell: MessageBaseCell, didTapVideoAt model: MessageItem) {}
}

/// 聊天消息单元格基类，统一定义头像、昵称、发送时间、气泡背景与点击代理协议。
class MessageBaseCell: UITableViewCell {

    private var allowsCopyInMenu = true
    private lazy var editMenuInteraction = UIEditMenuInteraction(delegate: self)

    var model: MessageItem? {
        didSet {
            guard let _ = model else {
                return
            }

            layoutMessageCell()
        }
    }


    // MARK: - lazy var

    weak var delegate: MessageBaseCellDelegate?

    lazy var avatarTap: UITapGestureRecognizer = {
        let tap = UITapGestureRecognizer(target: self, action: #selector(avatarTapAction(_:)))
        return tap
    }()

    lazy var avatarView: UIImageView = {
        let imageView = UIImageView(image: R.image.ic_avatar_placeholder()!)
        imageView.cornerRadius = 7
        imageView.addGestureRecognizer(self.avatarTap)
        imageView.isUserInteractionEnabled = true
        return imageView
    }()

    lazy var bubbleView: UIImageView = {
        let imageView = UIImageView()
        return imageView
    }()

    lazy var nameLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 15)
        label.theme.textColor = themed { $0.mainTextColor2 }
        return label
    }()

    lazy var dateLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 11)
        label.textColor = .white
        return label
    }()

    lazy var dateGradView: UIView = {
        let view = UIView()
        view.cornerRadius = 5
        view.backgroundColor = .RGBA(r: 190, g: 190, b: 190, a: 0.6)
        return view
    }()

    lazy var activityIndicatorView: UIActivityIndicatorView = {
        let activityView = UIActivityIndicatorView(style: .medium)
        activityView.backgroundColor = .clear
        activityView.isHidden = true
        return activityView
    }()

    // MARK: - life cycle

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        selectionStyle = .none
    }

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        backgroundColor = .clear

        contentView.addSubview(dateGradView)
        contentView.addSubview(dateLabel)
        contentView.addSubview(avatarView)
        contentView.addSubview(bubbleView)
        contentView.addSubview(nameLabel)
        contentView.addSubview(activityIndicatorView)
        addInteraction(editMenuInteraction)
    }

    /// 提供子类调用
    open func layoutMessageCell() { }

    /// 执行加载动画
    open func activityStartAnimating() {
        guard let sendType = model?.sendType, sendType == 0 else {
            return
        }
        guard let sendDate = model?.date else {
            return
        }

        let nowDate = Date().chatTimestampString
        if ((nowDate.stringToTimeStamp().doubleValue - sendDate.stringToTimeStamp().doubleValue) <= 1) {
            self.activityIndicatorView.isHidden = false
            self.activityIndicatorView.startAnimating()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.25) { [weak self] in
                self?.activityIndicatorView.stopAnimating()
                self?.activityIndicatorView.isHidden = true
            }
        }
    }

    /// 提供子类调用
    /// - Parameter cellType: cell类型
    open func setupLabelLongPressGes(cellType: RootCellType) {
        allowsCopyInMenu = cellType == .textCell
        let longPressGes = UILongPressGestureRecognizer(
            target: self,
            action: #selector(handleLongPress(_:))
        )

        longPressGes.minimumPressDuration = 1
        //longPressGes.numberOfTapsRequired = 1
        longPressGes.numberOfTouchesRequired = 1
        // 长按有效移动范围（从点击开始，长按移动的允许范围 单位 px
        longPressGes.allowableMovement = 15

        self.addGestureRecognizer(longPressGes)
    }

    @objc private func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began else {
            return
        }
        let configuration = UIEditMenuConfiguration(
            identifier: nil,
            sourcePoint: gesture.location(in: self)
        )
        editMenuInteraction.presentEditMenu(with: configuration)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        editMenuInteraction.dismissMenu()
    }

    // MARK: - Action

    /// 分享
    @objc open func menuShareAction() {
        if let dataModel = self.model {
            delegate?.cell(self, didMenu: .share, model: dataModel)
        }
    }

    /// 复制
    @objc open func menuCopyAction() {
        if let dataModel = self.model {
            delegate?.cell(self, didMenu: .copy, model: dataModel)
        }
    }


    /// 删除
    @objc open func menuDeleteAction() {
        if let dataModel = self.model {
            delegate?.cell(self, didMenu: .delete, model: dataModel)
        }
    }


    /// 点击用户头像
    @objc func avatarTapAction(_ tap: UIGestureRecognizer) {
        if let dataModel = self.model {
            delegate?.cell(self, didTapAvatarAt: dataModel)
        }
    }

}

extension MessageBaseCell: UIEditMenuInteractionDelegate {
    func editMenuInteraction(
        _ interaction: UIEditMenuInteraction,
        menuFor configuration: UIEditMenuConfiguration,
        defaultMenu: UIMenu?
    ) -> UIMenu? {
        var actions = [
            UIAction(title: AppStrings.commonForward, image: UIImage(systemName: "arrowshape.turn.up.right")) {
                [weak self] _ in
                self?.menuShareAction()
            }
        ]
        if allowsCopyInMenu {
            actions.insert(
                UIAction(title: AppStrings.commonCopy, image: UIImage(systemName: "doc.on.doc")) {
                    [weak self] _ in
                    self?.menuCopyAction()
                },
                at: 1
            )
        }
        actions.append(
            UIAction(
                title: AppStrings.commonDelete,
                image: UIImage(systemName: "trash"),
                attributes: .destructive
            ) { [weak self] _ in
                self?.menuDeleteAction()
            }
        )
        return UIMenu(children: actions)
    }

    func editMenuInteraction(
        _ interaction: UIEditMenuInteraction,
        targetRectFor configuration: UIEditMenuConfiguration
    ) -> CGRect {
        bubbleView.frame.isEmpty ? bounds : bubbleView.frame
    }
}
