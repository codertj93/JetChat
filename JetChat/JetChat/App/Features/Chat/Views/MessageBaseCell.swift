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
    case videoCell
    static let viodeCell: RootCellType = .videoCell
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
        let imageView = UIImageView(image: R.image.ic_avatar_placeholder() ?? UIImage())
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
        contentView.addInteraction(editMenuInteraction)
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        if activityIndicatorView.isAnimating {
            activityIndicatorView.stopAnimating()
        }
        activityIndicatorView.isHidden = true
    }

    /// 提供子类调用
    open func layoutMessageCell() { }

    /// 同步顶部时间胶囊显隐与文案（支持 5 分钟时间聚合折叠）
    open func updateTimestampHeaderUI(showTimestamp: Bool) {
        dateLabel.text = showTimestamp ? model?.date : nil
        dateLabel.isHidden = !showTimestamp
        dateGradView.isHidden = !showTimestamp
    }

    /// 根据消息显式投递状态（`deliveryState`）驱动发送指示器，杜绝 Cell 复用串位与重复字符串解析
    open func updateDeliveryStateUI() {
        guard let currentModel = model,
              currentModel.sendType == 0,
              currentModel.deliveryState == .sending else {
            if activityIndicatorView.isAnimating {
                activityIndicatorView.stopAnimating()
            }
            activityIndicatorView.isHidden = true
            return
        }
        activityIndicatorView.isHidden = false
        if !activityIndicatorView.isAnimating {
            activityIndicatorView.startAnimating()
        }
    }

    /// 执行加载动画（兼容子类调用）
    open func activityStartAnimating() {
        updateDeliveryStateUI()
    }

    /// 气泡菜单弹出的锚点视图，子类可按需返回气泡或媒体视图
    open var menuAnchorView: UIView {
        return bubbleView
    }

    /// 长按手势识别器，子类可用于建立手势互斥依赖
    open private(set) var longPressGesture: UILongPressGestureRecognizer?

    /// 提供子类调用
    /// - Parameter cellType: cell类型
    open func setupLabelLongPressGes(cellType: RootCellType) {
        allowsCopyInMenu = cellType == .textCell
        if let existing = longPressGesture {
            contentView.removeGestureRecognizer(existing)
        }
        let longPressGes = UILongPressGestureRecognizer(
            target: self,
            action: #selector(handleLongPress(_:))
        )

        longPressGes.minimumPressDuration = 0.5
        longPressGes.numberOfTouchesRequired = 1
        longPressGes.allowableMovement = 15
        longPressGes.delegate = self

        contentView.addGestureRecognizer(longPressGes)
        self.longPressGesture = longPressGes
    }

    @objc private func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began else {
            return
        }
        let pointInContent = gesture.location(in: contentView)
        let anchor = menuAnchorView
        let anchorFrameInContent = anchor.convert(anchor.bounds, to: contentView)
        let touchTargetFrame = anchorFrameInContent.insetBy(dx: -10, dy: -10)
        guard touchTargetFrame.contains(pointInContent) else {
            return
        }
        let configuration = UIEditMenuConfiguration(
            identifier: nil,
            sourcePoint: pointInContent
        )
        // 判断气泡在屏幕中的垂直空间，显式设置箭头方向，防止系统自动省略指向箭头
        let anchorRectInWindow = anchor.convert(anchor.bounds, to: nil)
        let isNearScreenTop = anchorRectInWindow.minY < 160
        configuration.preferredArrowDirection = isNearScreenTop ? .up : .down

        editMenuInteraction.presentEditMenu(with: configuration)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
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


    override func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        // 点击手势与长按手势严格互斥，防止长按完成松手时误触发点击进入浏览
        if gestureRecognizer is UITapGestureRecognizer || otherGestureRecognizer is UITapGestureRecognizer {
            return false
        }
        return true
    }

    override func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRequireFailureOf otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        // 任何子视图的点击手势均必须在长按手势失败后方可触发
        if gestureRecognizer is UITapGestureRecognizer && otherGestureRecognizer is UILongPressGestureRecognizer {
            return true
        }
        return false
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
        suggestedActions: [UIMenuElement]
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
                at: 0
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
        let anchor = menuAnchorView
        guard anchor.window != nil && !anchor.bounds.isEmpty else {
            return .null
        }
        let anchorFrame = anchor.convert(anchor.bounds, to: contentView)
        // 将箭头精准对齐至长按触点在气泡顶底边缘的横向投影处，并限制在气泡安全宽度内
        let touchX = configuration.sourcePoint.x
        let minX = anchorFrame.minX + 16
        let maxX = max(minX, anchorFrame.maxX - 16)
        let clampedX = min(max(touchX, minX), maxX)
        return CGRect(
            x: clampedX - 10,
            y: anchorFrame.minY,
            width: 20,
            height: anchorFrame.height
        )
    }
}
