//
//  JTHUDBezelView.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/29.
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit

/// JTHUD 居中卡片容器视图（承载指示器、标题、副标题与操作按钮）
public class JTHUDBezelView: UIView {

    /// 默认自适应深色纯色背景 (0 外部依赖)
    public static let defaultBezelColor: UIColor = UIColor(white: 0.0, alpha: 0.72)

    /// 内部自包含无侵入字体解析器 (优先 PingFang，优雅回退系统字体)
    internal static func defaultFont(size: CGFloat, weight: UIFont.Weight = .regular) -> UIFont {
        let fontName = (weight == .medium || weight == .semibold || weight == .bold) ? "PingFangSC-Medium" : "PingFangSC-Regular"
        if let font = UIFont(name: fontName, size: size) {
            return font
        }
        return UIFont.systemFont(ofSize: size, weight: weight)
    }

    // MARK: - 样式与外观属性

    /// 背景卡片材质
    public var style: JTHUDBackgroundStyle = .solidColor(defaultBezelColor) {
        didSet { updateBackgroundStyle() }
    }

    /// 纯色背景填充颜色 (当 style 为 .solidColor 时生效)
    public var color: UIColor = defaultBezelColor {
        didSet {
            style = .solidColor(color)
        }
    }

    /// 统一内容前景色 (影响 Label、菊花及指示器)
    public var contentColor: UIColor = .white {
        didSet {
            label.textColor = contentColor
            detailsLabel.textColor = contentColor
            actionButton.setTitleColor(contentColor, for: .normal)
            actionButton.configuration?.baseForegroundColor = contentColor
            actionButton.layer.borderColor = contentColor.withAlphaComponent(0.6).cgColor
        }
    }

    /// 卡片圆角半径
    public var bezelCornerRadius: CGFloat = 10.0 {
        didSet {
            layer.cornerRadius = bezelCornerRadius
            effectView?.layer.cornerRadius = bezelCornerRadius
        }
    }

    /// 是否强制宽高正方形 (常用于纯菊花或紧凑 Loading)
    public var isSquare: Bool = false {
        didSet { invalidateIntrinsicContentSize() }
    }

    /// 最小尺寸
    public var minSize: CGSize = .zero {
        didSet { invalidateIntrinsicContentSize() }
    }

    /// 内边距
    public var contentInsets: UIEdgeInsets = UIEdgeInsets(top: 16, left: 20, bottom: 16, right: 20) {
        didSet {
            stackViewTopConstraint?.constant = contentInsets.top
            stackViewLeadingConstraint?.constant = contentInsets.left
            stackViewBottomConstraint?.constant = -contentInsets.bottom
            stackViewTrailingConstraint?.constant = -contentInsets.right
        }
    }

    // MARK: - 子视图组件

    /// 承载指示器的容器视图
    public let indicatorContainer = UIView()

    /// 主标题 Label
    public let label: UILabel = {
        let lbl = UILabel()
        lbl.textAlignment = .center
        lbl.textColor = .white
        lbl.font = JTHUDBezelView.defaultFont(size: 14, weight: .regular)
        lbl.numberOfLines = 0
        lbl.setContentCompressionResistancePriority(.required, for: .vertical)
        lbl.setContentHuggingPriority(.required, for: .vertical)
        lbl.translatesAutoresizingMaskIntoConstraints = false
        lbl.isHidden = true
        return lbl
    }()

    /// 详情/副标题 Label
    public let detailsLabel: UILabel = {
        let lbl = UILabel()
        lbl.textAlignment = .center
        lbl.textColor = UIColor.white.withAlphaComponent(0.85)
        lbl.font = JTHUDBezelView.defaultFont(size: 12, weight: .regular)
        lbl.numberOfLines = 0
        lbl.setContentCompressionResistancePriority(.required, for: .vertical)
        lbl.setContentHuggingPriority(.required, for: .vertical)
        lbl.translatesAutoresizingMaskIntoConstraints = false
        lbl.isHidden = true
        return lbl
    }()

    /// 底部操作按钮 (如 "取消" 等快捷按钮)
    public let actionButton: UIButton = {
        let btn = UIButton(type: .custom)
        btn.layer.cornerRadius = 6.0
        btn.layer.borderWidth = 1.0
        btn.layer.borderColor = UIColor.white.withAlphaComponent(0.6).cgColor
        var config = UIButton.Configuration.plain()
        config.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 14, bottom: 6, trailing: 14)
        config.baseForegroundColor = .white
        btn.configuration = config
        btn.titleLabel?.font = JTHUDBezelView.defaultFont(size: 13, weight: .medium)
        btn.translatesAutoresizingMaskIntoConstraints = false
        btn.isHidden = true
        return btn
    }()

    /// 垂直堆叠布局容器
    private let stackView = UIStackView()

    /// 毛玻璃特效视图
    private var effectView: UIVisualEffectView?

    // 布局约束句柄
    private var stackViewTopConstraint: NSLayoutConstraint?
    private var stackViewLeadingConstraint: NSLayoutConstraint?
    private var stackViewBottomConstraint: NSLayoutConstraint?
    private var stackViewTrailingConstraint: NSLayoutConstraint?

    // MARK: - 初始化

    public override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupViews()
    }

    private func setupViews() {
        translatesAutoresizingMaskIntoConstraints = false
        layer.cornerRadius = bezelCornerRadius
        layer.masksToBounds = true

        // 阴影
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.18
        layer.shadowOffset = CGSize(width: 0, height: 4)
        layer.shadowRadius = 8.0

        // 堆叠视图初始化
        stackView.axis = .vertical
        stackView.alignment = .center
        stackView.distribution = .fill
        stackView.spacing = 10.0
        stackView.translatesAutoresizingMaskIntoConstraints = false

        indicatorContainer.translatesAutoresizingMaskIntoConstraints = false
        indicatorContainer.backgroundColor = .clear

        stackView.addArrangedSubview(indicatorContainer)
        stackView.addArrangedSubview(label)
        stackView.addArrangedSubview(detailsLabel)
        stackView.addArrangedSubview(actionButton)

        addSubview(stackView)

        let top = stackView.topAnchor.constraint(equalTo: topAnchor, constant: contentInsets.top)
        let leading = stackView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: contentInsets.left)
        let bottom = stackView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -contentInsets.bottom)
        let trailing = stackView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -contentInsets.right)
        let labelWidth = label.widthAnchor.constraint(lessThanOrEqualTo: stackView.widthAnchor)
        let detailsWidth = detailsLabel.widthAnchor.constraint(lessThanOrEqualTo: stackView.widthAnchor)

        NSLayoutConstraint.activate([top, leading, bottom, trailing, labelWidth, detailsWidth])

        stackViewTopConstraint = top
        stackViewLeadingConstraint = leading
        stackViewBottomConstraint = bottom
        stackViewTrailingConstraint = trailing

        updateBackgroundStyle()

        if #available(iOS 17.0, *) {
            registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: JTHUDBezelView, _) in
                view.actionButton.layer.borderColor = view.contentColor.withAlphaComponent(0.6).cgColor
            }
        }
    }

    // MARK: - 布局与自适应
    
    public override func layoutSubviews() {
        super.layoutSubviews()
        let maxContentWidth = bounds.width - contentInsets.left - contentInsets.right
        if maxContentWidth > 0 {
            if label.preferredMaxLayoutWidth != maxContentWidth {
                label.preferredMaxLayoutWidth = maxContentWidth
            }
            if detailsLabel.preferredMaxLayoutWidth != maxContentWidth {
                detailsLabel.preferredMaxLayoutWidth = maxContentWidth
            }
        }
    }

    // MARK: - 样式刷新

    private func updateBackgroundStyle() {
        switch style {
        case .blur(let effectStyle):
            backgroundColor = .clear
            if effectView == nil {
                let blur = UIBlurEffect(style: effectStyle)
                let ev = UIVisualEffectView(effect: blur)
                ev.translatesAutoresizingMaskIntoConstraints = false
                ev.layer.cornerRadius = bezelCornerRadius
                ev.layer.masksToBounds = true
                insertSubview(ev, at: 0)
                NSLayoutConstraint.activate([
                    ev.topAnchor.constraint(equalTo: topAnchor),
                    ev.leadingAnchor.constraint(equalTo: leadingAnchor),
                    ev.bottomAnchor.constraint(equalTo: bottomAnchor),
                    ev.trailingAnchor.constraint(equalTo: trailingAnchor)
                ])
                effectView = ev
            } else {
                effectView?.effect = UIBlurEffect(style: effectStyle)
                effectView?.isHidden = false
            }
        case .solidColor(let bgColor):
            effectView?.isHidden = true
            backgroundColor = bgColor
        }
    }

    public override var intrinsicContentSize: CGSize {
        var size = stackView.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
        size.width += contentInsets.left + contentInsets.right
        size.height += contentInsets.top + contentInsets.bottom

        // 动态计算可用尺寸上限（横屏或小屏时防止尺寸超出视口）
        let availableWidth = superview?.bounds.width ?? 320
        let availableHeight = superview?.bounds.height ?? 480
        let maxAllowedWidth = max(80, availableWidth - 40)
        let maxAllowedHeight = max(80, availableHeight - 40)

        // 最小尺寸与安全边界约束
        size.width = min(max(size.width, minSize.width), maxAllowedWidth)
        size.height = min(max(size.height, minSize.height), maxAllowedHeight)

        // 正方形模式
        if isSquare {
            let maxDim = min(max(size.width, size.height), min(maxAllowedWidth, maxAllowedHeight))
            size = CGSize(width: maxDim, height: maxDim)
        }

        return size
    }
}
