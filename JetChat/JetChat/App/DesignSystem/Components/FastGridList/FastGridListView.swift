//
//  FastGridListView.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/8/18.
//  Copyright © 2019 Jett. All rights reserved.
//  快速实现列表栏组件（现代化流式配置封装）
//

import UIKit
import RxSwift
import RxCocoa
import SnapKit

/**
 用例 (Example):

 let language = FastGridListView().config { view in
     view.showArrow(true)
         .title("语言设置")
         .content("简体中文")
         .contentState(state: .highlight)
         .clickClosure { [weak self] in
             self?.showLanguageAction()
         }
         .last(isLine: true)
 }
 .adhere(toSuperView: self.view)
 .layout { make in
     make.top.equalTo(self.view.safeAreaLayoutGuide.snp.top)
     make.left.right.equalTo(self.view)
     make.height.equalTo(50)
 }
 */

/// 快捷网格列表项文本颜色状态类型
public enum CustomContentColorState {
    case normal
    case highlight

    public var themeTextColor: ThemeAttribute<UIColor> {
        switch self {
        case .normal:
            return themed { $0.mainTextColor2 }
        case .highlight:
            return themed { $0.mainTextColor12 }
        }
    }
}

/// 快速列表行流式配置协议
public protocol CustomContentProtocol {}

/// 兼容历史命名
public typealias CustomContentProtocal = CustomContentProtocol

public extension CustomContentProtocol where Self: FastGridListView {
    @discardableResult
    func config(_ config: (Self) -> Void) -> Self {
        config(self)
        return self
    }
}

/// 通用高复用设置/菜单行组件。
/// 基于 UIControl 构建，具备原生高响应触控高亮反馈、智能防重触机制、防文字碰撞自适应布局与流式链式 DSL。
open class FastGridListView: UIControl, CustomContentProtocol {

    // MARK: - 点击回调闭包

    fileprivate var didClickClosure: (() -> Void)?

    // MARK: - 触摸高亮遮罩层

    private lazy var highlightCoverView: UIView = {
        let view = UIView()
        view.isUserInteractionEnabled = false
        view.alpha = 0
        view.theme.backgroundColor = themed { $0.backgroundColor2.withAlphaComponent(0.6) }
        return view
    }()

    // MARK: - UI 控件

    /// 左侧图标（可选）
    public lazy var iconImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.clipsToBounds = true
        imageView.isHidden = true
        return imageView
    }()

    /// 主标题
    public lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.theme.textColor = themed { $0.mainTextColor1 }
        label.font = UIFont.PingFangRegular(15)
        label.numberOfLines = 1
        label.setContentCompressionResistancePriority(.defaultHigh, for: .horizontal)
        label.setContentHuggingPriority(.defaultLow, for: .horizontal)
        return label
    }()

    /// 副标题（可选）
    public lazy var subtitleLabel: UILabel = {
        let label = UILabel()
        label.theme.textColor = themed { $0.mainTextColor2 }
        label.font = UIFont.PingFangRegular(12)
        label.numberOfLines = 1
        label.isHidden = true
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        label.setContentHuggingPriority(.defaultLow, for: .horizontal)
        return label
    }()

    /// 右侧详情文本
    public lazy var contentLabel: UILabel = {
        let label = UILabel()
        label.theme.textColor = themed { $0.mainTextColor2 }
        label.font = UIFont.PingFangRegular(14)
        label.textAlignment = .right
        label.numberOfLines = 1
        label.lineBreakMode = .byTruncatingTail
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        label.setContentHuggingPriority(.required, for: .horizontal)
        return label
    }()

    /// 右侧指示图标（默认为向右箭头）
    public lazy var rightImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.image = R.image.icon_arrow_right()
        return imageView
    }()

    /// 底部分割线
    public lazy var lineView: UIView = {
        let view = UIView()
        view.theme.backgroundColor = themed { $0.borderColor2 }
        return view
    }()

    // MARK: - 内部布局状态

    private var hasArrow: Bool = true
    private var leftInset: CGFloat = 16

    // MARK: - 生命周期与初始化

    public override init(frame: CGRect) {
        super.init(frame: frame)
        makeUI()
    }

    public required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        makeUI()
    }

    open func makeUI() {
        self.theme.backgroundColor = themed { $0.backgroundColor5 }
        self.clipsToBounds = true

        addSubview(highlightCoverView)
        addSubview(iconImageView)
        addSubview(titleLabel)
        addSubview(subtitleLabel)
        addSubview(contentLabel)
        addSubview(rightImageView)
        addSubview(lineView)

        highlightCoverView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        rightImageView.snp.makeConstraints { make in
            make.centerY.equalToSuperview()
            make.right.equalToSuperview().offset(-16)
        }

        updateContentLayout()
        updateTitleLayout()

        lineView.snp.makeConstraints { make in
            make.bottom.equalToSuperview()
            make.height.equalTo(0.5)
            make.left.equalToSuperview().offset(14)
            make.right.equalToSuperview()
        }

        // 绑定标准 UIControl touchUpInside 点击响应，具备 300ms 智能防重触机制
        self.rx.controlEvent(.touchUpInside)
            .throttle(.milliseconds(300), scheduler: MainScheduler.instance)
            .subscribe(onNext: { [weak self] in
                self?.didClickClosure?()
            })
            .disposed(by: rx.disposeBag)
    }

    // MARK: - 触摸高亮视觉反馈

    open override var isHighlighted: Bool {
        didSet {
            guard didClickClosure != nil || allTargets.count > 0 else { return }
            UIView.animate(
                withDuration: 0.12,
                delay: 0,
                options: [.beginFromCurrentState, .allowUserInteraction]
            ) {
                self.highlightCoverView.alpha = self.isHighlighted ? 1.0 : 0.0
            }
        }
    }

    // MARK: - 布局自适应更新

    private func updateTitleLayout() {
        if subtitleLabel.isHidden {
            titleLabel.snp.remakeConstraints { make in
                make.centerY.equalToSuperview()
                if iconImageView.isHidden {
                    make.left.equalToSuperview().offset(16)
                } else {
                    make.left.equalTo(iconImageView.snp.right).offset(12)
                }
                make.right.lessThanOrEqualTo(contentLabel.snp.left).offset(-10)
            }
        } else {
            titleLabel.snp.remakeConstraints { make in
                make.bottom.equalTo(self.snp.centerY).offset(-2)
                if iconImageView.isHidden {
                    make.left.equalToSuperview().offset(16)
                } else {
                    make.left.equalTo(iconImageView.snp.right).offset(12)
                }
                make.right.lessThanOrEqualTo(contentLabel.snp.left).offset(-10)
            }
            subtitleLabel.snp.remakeConstraints { make in
                make.top.equalTo(self.snp.centerY).offset(2)
                make.left.equalTo(titleLabel)
                make.right.lessThanOrEqualTo(contentLabel.snp.left).offset(-10)
            }
        }
    }

    private func updateContentLayout() {
        contentLabel.snp.remakeConstraints { make in
            make.centerY.equalToSuperview()
            if hasArrow {
                make.right.equalTo(rightImageView.snp.left).offset(-8)
            } else {
                make.right.equalToSuperview().offset(-16)
            }
            make.left.greaterThanOrEqualTo(titleLabel.snp.right).offset(10)
        }
    }
}

// MARK: - 现代化链式 DSL API (Builder Pattern)

extension FastGridListView {

    /// 设置主标题
    @discardableResult
    public func title(_ text: String) -> Self {
        self.titleLabel.text = text
        return self
    }

    /// 兼容旧方法名
    @discardableResult
    public func title(text: String) -> Self {
        return title(text)
    }

    /// 设置副标题（自动切换为双行标题模式）
    @discardableResult
    public func subtitle(_ text: String?) -> Self {
        self.subtitleLabel.text = text
        self.subtitleLabel.isHidden = (text == nil || text?.isEmpty == true)
        updateTitleLayout()
        return self
    }

    /// 设置右侧内容文本
    @discardableResult
    public func content(_ text: String) -> Self {
        self.contentLabel.text = text
        return self
    }

    /// 兼容旧方法名
    @discardableResult
    public func content(text: String) -> Self {
        return content(text)
    }

    /// 设置左侧图标
    @discardableResult
    public func icon(_ image: UIImage?, size: CGSize = CGSize(width: 22, height: 22)) -> Self {
        self.iconImageView.image = image
        self.iconImageView.isHidden = (image == nil)
        if image != nil {
            iconImageView.snp.remakeConstraints { make in
                make.centerY.equalToSuperview()
                make.left.equalToSuperview().offset(16)
                make.size.equalTo(size)
            }
        }
        updateTitleLayout()
        return self
    }

    /// 自定义右侧指示图标（如勾选图标、自定义箭头等）
    @discardableResult
    public func rightImage(_ image: UIImage?, size: CGSize? = nil) -> Self {
        self.rightImageView.image = image
        if let size = size {
            self.rightImageView.snp.remakeConstraints { make in
                make.centerY.equalToSuperview()
                make.right.equalToSuperview().offset(-16)
                make.size.equalTo(size)
            }
        }
        return self
    }

    /// 设置主标题文本颜色
    @discardableResult
    public func titleColor(color: UIColor) -> Self {
        self.titleLabel.textColor = color
        return self
    }

    /// 设置右侧内容文本颜色
    @discardableResult
    public func contentColor(color: UIColor) -> Self {
        self.contentLabel.textColor = color
        return self
    }

    /// 设置内容文本状态颜色（遵循全局深浅色主题）
    @discardableResult
    public func contentState(state: CustomContentColorState) -> Self {
        self.contentLabel.theme.textColor = state.themeTextColor
        return self
    }

    /// 绑定整行点击事件
    @discardableResult
    public func clickClosure(_ closure: @escaping () -> Void) -> Self {
        self.didClickClosure = closure
        self.isUserInteractionEnabled = true
        return self
    }

    /// 显示/隐藏右侧指示图标（现代语法）
    @discardableResult
    public func showArrow(_ show: Bool = true) -> Self {
        return isHiddenArrow(isHidden: !show)
    }

    /// 显示/隐藏右侧箭头或图标（兼容旧方法名）
    @discardableResult
    public func isHiddenArrow(isHidden: Bool) -> Self {
        self.hasArrow = !isHidden
        self.rightImageView.isHidden = isHidden
        updateContentLayout()
        return self
    }

    /// 配置底部分割线是否可见（已修复返回值以支持无缝链式调用）
    @discardableResult
    public func last(isLine: Bool) -> Self {
        self.lineView.isHidden = !isLine
        return self
    }

    /// 现代底部分割线控制（支持自定义左侧内边距）
    @discardableResult
    public func showSeparator(_ show: Bool = true, leftInset: CGFloat = 14) -> Self {
        self.lineView.isHidden = !show
        self.lineView.snp.updateConstraints { make in
            make.left.equalToSuperview().offset(leftInset)
        }
        return self
    }
}
