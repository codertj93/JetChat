//
//  JTHUD.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/29.
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit

/// 纯 Swift 原生、企业级高扩展 HUD / Toast 核心容器视图 (JT 系列)
public class JTHUD: UIView {

    // MARK: - 公共属性

    /// 代理
    public weak var delegate: JTHUDDelegate?

    /// 隐藏动画完成后的闭包回调
    public var completionBlock: (() -> Void)?

    /// HUD 运行模式
    public var mode: JTHUDMode = .indeterminate {
        didSet { updateIndicators() }
    }

    /// 显隐动画类型
    public var animationType: JTHUDAnimation = .zoom

    /// 触控手势模式 (默认阻断，保护异步网络请求期间不被重复点击)
    public var interactionMode: JTHUDInteractionMode = .blockTouches

    /// 页面定位模式 (居中、靠顶、靠底、自定义)
    public var position: JTHUDPosition = .center {
        didSet { updatePositionConstraints() }
    }

    /// 屏幕边缘与安全区最小外边距 (默认 20pt)
    public var margin: CGFloat = 20.0 {
        didSet { updatePositionConstraints() }
    }

    /// 是否自适应规避软键盘遮挡 (默认 true)
    public var avoidsKeyboard: Bool = true

    /// 宽限等待时间 (秒): 若异步任务在此时间内提前结束，HUD 将根本不展示，防止突兀闪现
    public var graceTime: TimeInterval = 0.0

    /// 最短展示时间 (秒): 防止 HUD 刚弹出立即关闭产生的视觉闪烁
    public var minShowTime: TimeInterval = 0.0

    /// 隐藏动画是否已经触发或完成 (处于正在淡出或已完成隐藏状态)
    private(set) public var hasFinished: Bool = false

    /// 隐藏后是否自动从父视图移除 (默认 true)
    public var removeFromSuperViewOnHide: Bool = true

    /// 全局内容前景色 (字体、菊花、矢量图标)
    public var contentColor: UIColor = .white {
        didSet {
            bezelView.contentColor = contentColor
            updateIndicatorsColor()
        }
    }

    /// 居中卡片偏移量 (相对于定位基准点)
    public var offset: CGPoint = .zero {
        didSet { updatePositionConstraints() }
    }

    /// 最小尺寸
    public var minSize: CGSize {
        get { bezelView.minSize }
        set { bezelView.minSize = newValue }
    }

    /// 是否正方形
    public var isSquare: Bool {
        get { bezelView.isSquare }
        set { bezelView.isSquare = newValue }
    }

    /// 确定进度值 (0.0 ~ 1.0)
    public var progress: Float = 0.0 {
        didSet {
            if let annular = currentIndicator as? JTAnnularProgressView {
                annular.progress = progress
            } else if let round = currentIndicator as? JTRoundProgressView {
                round.progress = progress
            } else if let bar = currentIndicator as? JTBarProgressView {
                bar.progress = progress
            }
        }
    }

    /// 自定义视图
    public var customView: UIView? {
        didSet {
            if let view = customView {
                mode = .customView(view)
            } else if case .customView = mode {
                updateIndicators()
            }
        }
    }

    // MARK: - 子视图快捷访问

    /// 全屏蒙层视图
    public let backgroundView = UIView()

    /// 居中信息卡片视图
    public let bezelView = JTHUDBezelView()

    /// 主标题
    public var label: UILabel { bezelView.label }

    /// 副标题
    public var detailsLabel: UILabel { bezelView.detailsLabel }

    /// 操作按钮
    public var button: UIButton { bezelView.actionButton }

    // MARK: - 内部私有属性

    private var currentIndicator: UIView?
    private var showStarted: Date?
    private var graceTimer: Timer?
    private var minShowTimer: Timer?
    private var hideDelayTimer: Timer?
    private var keyboardHeight: CGFloat = 0.0

    // 约束引用
    private var bezelCenterXConstraint: NSLayoutConstraint?
    private var bezelCenterYConstraint: NSLayoutConstraint?
    private var bezelTopConstraint: NSLayoutConstraint?
    private var bezelBottomConstraint: NSLayoutConstraint?
    private var boundaryConstraints: [NSLayoutConstraint] = []

    // MARK: - 初始化与析构

    public convenience init(view: UIView) {
        self.init(frame: view.bounds)
    }

    public override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
        registerKeyboardNotifications()
        registerOrientationNotifications()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupViews()
        registerKeyboardNotifications()
        registerOrientationNotifications()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        graceTimer?.invalidate()
        minShowTimer?.invalidate()
        hideDelayTimer?.invalidate()
    }

    // MARK: - 生命周期与屏幕旋转适配

    public override func didMoveToSuperview() {
        super.didMoveToSuperview()
        if let superview = superview {
            frame = superview.bounds
            setNeedsLayout()
        }
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        if let superview = superview, frame != superview.bounds {
            frame = superview.bounds
        }
    }

    // MARK: - 视图装配与约束

    private func setupViews() {
        backgroundColor = .clear
        autoresizingMask = [.flexibleWidth, .flexibleHeight]

        // 1. 全屏蒙层 (默认完全透明)
        backgroundView.frame = bounds
        backgroundView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        backgroundView.backgroundColor = .clear
        backgroundView.alpha = 0.0
        addSubview(backgroundView)

        // 2. 信息卡片
        bezelView.alpha = 0.0
        addSubview(bezelView)

        // 3. 构建安全区自适应约束
        buildPositionConstraints()

        updateIndicators()
    }

    // MARK: - 布局与安全区适配约束

    private func buildPositionConstraints() {
        let centerX = bezelView.centerXAnchor.constraint(equalTo: centerXAnchor)
        let centerY = bezelView.centerYAnchor.constraint(equalTo: centerYAnchor)
        let top = bezelView.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor)
        let bottom = bezelView.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor)

        // 屏幕与安全区防溢出边界约束（保证横屏/分屏/各种机型下绝不超出视口）
        let safeLeading = bezelView.leadingAnchor.constraint(greaterThanOrEqualTo: safeAreaLayoutGuide.leadingAnchor, constant: margin)
        let safeTrailing = bezelView.trailingAnchor.constraint(lessThanOrEqualTo: safeAreaLayoutGuide.trailingAnchor, constant: -margin)
        let safeTop = bezelView.topAnchor.constraint(greaterThanOrEqualTo: safeAreaLayoutGuide.topAnchor, constant: margin)
        let safeBottom = bezelView.bottomAnchor.constraint(lessThanOrEqualTo: safeAreaLayoutGuide.bottomAnchor, constant: -margin)

        safeLeading.priority = UILayoutPriority(999)
        safeTrailing.priority = UILayoutPriority(999)
        safeTop.priority = UILayoutPriority(999)
        safeBottom.priority = UILayoutPriority(999)

        bezelCenterXConstraint = centerX
        bezelCenterYConstraint = centerY
        bezelTopConstraint = top
        bezelBottomConstraint = bottom
        boundaryConstraints = [safeLeading, safeTrailing, safeTop, safeBottom]

        NSLayoutConstraint.activate(boundaryConstraints)
        updatePositionConstraints()
    }

    private func updatePositionConstraints() {
        guard let centerX = bezelCenterXConstraint,
              let centerY = bezelCenterYConstraint,
              let top = bezelTopConstraint,
              let bottom = bezelBottomConstraint else { return }

        // 更新边界 Margin
        for (index, constraint) in boundaryConstraints.enumerated() {
            switch index {
            case 0, 2: constraint.constant = margin
            case 1, 3: constraint.constant = -margin
            default: break
            }
        }

        centerX.constant = offset.x

        switch position {
        case .center:
            top.isActive = false
            bottom.isActive = false
            centerX.isActive = true
            let effectiveKeyboardOffset = (avoidsKeyboard && keyboardHeight > 0) ? -(keyboardHeight * 0.4) : 0
            centerY.constant = offset.y + effectiveKeyboardOffset
            centerY.isActive = true

        case .top(let topOffset):
            centerY.isActive = false
            bottom.isActive = false
            centerX.isActive = true
            top.constant = topOffset + offset.y
            top.isActive = true

        case .bottom(let bottomOffset):
            centerY.isActive = false
            top.isActive = false
            centerX.isActive = true
            let effectiveKeyboardOffset = (avoidsKeyboard && keyboardHeight > 0) ? -keyboardHeight : 0
            bottom.constant = -(bottomOffset - offset.y) + effectiveKeyboardOffset
            bottom.isActive = true

        case .custom(let point):
            top.isActive = false
            bottom.isActive = false
            centerX.constant = point.x
            let effectiveKeyboardOffset = (avoidsKeyboard && keyboardHeight > 0) ? -(keyboardHeight * 0.4) : 0
            centerY.constant = point.y + effectiveKeyboardOffset
            centerX.isActive = true
            centerY.isActive = true
        }

        setNeedsLayout()
    }

    // MARK: - 软键盘自动适配与避让

    private func registerKeyboardNotifications() {
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(handleKeyboardWillChangeFrame(_:)),
                                               name: UIResponder.keyboardWillChangeFrameNotification,
                                               object: nil)
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(handleKeyboardWillHide(_:)),
                                               name: UIResponder.keyboardWillHideNotification,
                                               object: nil)
    }

    @objc private func handleKeyboardWillChangeFrame(_ notification: Notification) {
        guard avoidsKeyboard,
              let userInfo = notification.userInfo,
              let endFrameValue = userInfo[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue else { return }

        let endFrame = endFrameValue.cgRectValue
        let convertedFrame = convert(endFrame, from: nil)
        let intersection = bounds.intersection(convertedFrame)

        let newKeyboardHeight = intersection.isNull ? 0 : intersection.height
        guard abs(keyboardHeight - newKeyboardHeight) > 1.0 else { return }
        keyboardHeight = newKeyboardHeight

        let duration = (userInfo[UIResponder.keyboardAnimationDurationUserInfoKey] as? TimeInterval) ?? 0.25
        UIView.animate(withDuration: duration, delay: 0, options: [.beginFromCurrentState, .curveEaseInOut]) {
            self.updatePositionConstraints()
            self.layoutIfNeeded()
        }
    }

    @objc private func handleKeyboardWillHide(_ notification: Notification) {
        guard avoidsKeyboard, keyboardHeight > 0 else { return }
        keyboardHeight = 0

        let duration = (notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? TimeInterval) ?? 0.25
        UIView.animate(withDuration: duration, delay: 0, options: [.beginFromCurrentState, .curveEaseInOut]) {
            self.updatePositionConstraints()
            self.layoutIfNeeded()
        }
    }

    // MARK: - 横竖屏与屏幕旋转自适应通知

    private func registerOrientationNotifications() {
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(handleOrientationDidChange),
                                               name: UIDevice.orientationDidChangeNotification,
                                               object: nil)
    }

    @objc private func handleOrientationDidChange() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, let superview = self.superview else { return }
            self.frame = superview.bounds
            self.updatePositionConstraints()
            self.setNeedsLayout()
            self.layoutIfNeeded()
        }
    }

    // MARK: - 触控穿透事件拦截机制

    public override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        switch interactionMode {
        case .blockTouches:
            // 模态阻断：全区域捕获
            return true
        case .passThroughTouches:
            // 非模态穿透：除卡片自身区域外，其余全量穿透给下层视图
            guard !bezelView.isHidden, bezelView.alpha > 0.01 else { return false }
            return bezelView.frame.contains(point)
        }
    }

    // MARK: - 指示器与状态图片装配

    private func updateIndicators() {
        currentIndicator?.removeFromSuperview()
        currentIndicator = nil

        switch mode {
        case .indeterminate:
            let spinner = UIActivityIndicatorView(style: .large)
            spinner.color = contentColor
            spinner.startAnimating()
            currentIndicator = spinner

        case .determinate:
            let roundView = JTRoundProgressView(size: 38.0)
            roundView.progressTintColor = contentColor
            roundView.progress = progress
            currentIndicator = roundView

        case .annularDeterminate:
            let annularView = JTAnnularProgressView(size: 38.0)
            annularView.progressTintColor = contentColor
            annularView.progress = progress
            currentIndicator = annularView

        case .determinateHorizontalBar:
            let barView = JTBarProgressView()
            barView.progressTintColor = contentColor
            barView.lineColor = contentColor
            barView.progress = progress
            currentIndicator = barView

        case .success(let customImg):
            if let img = customImg ?? JTHUDAssetImage.success {
                currentIndicator = makeImageView(image: img, size: CGSize(width: 32, height: 32))
            } else {
                let vector = JTVectorIndicatorView(type: .success, size: 38.0)
                vector.strokeColor = contentColor
                currentIndicator = vector
            }

        case .failure(let customImg):
            if let img = customImg ?? JTHUDAssetImage.failure {
                currentIndicator = makeImageView(image: img, size: CGSize(width: 32, height: 32))
            } else {
                let vector = JTVectorIndicatorView(type: .error, size: 38.0)
                vector.strokeColor = contentColor
                currentIndicator = vector
            }

        case .error(let customImg):
            if let img = customImg ?? JTHUDAssetImage.error {
                currentIndicator = makeImageView(image: img, size: CGSize(width: 38, height: 38))
            } else {
                let vector = JTVectorIndicatorView(type: .error, size: 38.0)
                vector.strokeColor = contentColor
                currentIndicator = vector
            }

        case .warning(let customImg):
            if let img = customImg ?? JTHUDAssetImage.statusError {
                currentIndicator = makeImageView(image: img, size: CGSize(width: 28, height: 28))
            } else {
                let vector = JTVectorIndicatorView(type: .warning, size: 38.0)
                vector.strokeColor = contentColor
                currentIndicator = vector
            }

        case .customView(let view):
            currentIndicator = view

        case .text:
            currentIndicator = nil
        }

        if let indicator = currentIndicator {
            indicator.translatesAutoresizingMaskIntoConstraints = false
            bezelView.indicatorContainer.addSubview(indicator)
            NSLayoutConstraint.activate([
                indicator.topAnchor.constraint(equalTo: bezelView.indicatorContainer.topAnchor),
                indicator.leadingAnchor.constraint(equalTo: bezelView.indicatorContainer.leadingAnchor),
                indicator.bottomAnchor.constraint(equalTo: bezelView.indicatorContainer.bottomAnchor),
                indicator.trailingAnchor.constraint(equalTo: bezelView.indicatorContainer.trailingAnchor)
            ])
            bezelView.indicatorContainer.isHidden = false
        } else {
            bezelView.indicatorContainer.isHidden = true
        }

        bezelView.setNeedsLayout()
        bezelView.layoutIfNeeded()
    }

    private func makeImageView(image: UIImage, size: CGSize) -> UIImageView {
        let iv = UIImageView(image: image)
        iv.contentMode = .scaleAspectFit
        iv.clipsToBounds = true
        iv.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            iv.widthAnchor.constraint(equalToConstant: size.width),
            iv.heightAnchor.constraint(equalToConstant: size.height)
        ])
        return iv
    }

    private func updateIndicatorsColor() {
        if let spinner = currentIndicator as? UIActivityIndicatorView {
            spinner.color = contentColor
        } else if let vector = currentIndicator as? JTVectorIndicatorView {
            vector.strokeColor = contentColor
        } else if let annular = currentIndicator as? JTAnnularProgressView {
            annular.progressTintColor = contentColor
        } else if let round = currentIndicator as? JTRoundProgressView {
            round.progressTintColor = contentColor
        } else if let bar = currentIndicator as? JTBarProgressView {
            bar.progressTintColor = contentColor
            bar.lineColor = contentColor
        }
    }

    // MARK: - 显示与隐藏调度 (基于弱引用闭包 Timer，绝对零内存泄露)

    /// 展示 HUD
    public func show(animated: Bool = true) {
        assert(Thread.isMainThread, "JTHUD 必须在主线程调用")

        hasFinished = false
        graceTimer?.invalidate()
        graceTimer = nil

        if graceTime > 0.0 {
            let timer = Timer(timeInterval: graceTime, repeats: false) { [weak self] _ in
                guard let self = self else { return }
                self.showUsingAnimation(animated)
            }
            RunLoop.current.add(timer, forMode: .common)
            graceTimer = timer
        } else {
            showUsingAnimation(animated)
        }
    }

    private func showUsingAnimation(_ animated: Bool) {
        showStarted = Date()

        // 触发矢量动画（若当前使用的是矢量指示器）
        if let vector = currentIndicator as? JTVectorIndicatorView {
            vector.startStrokeAnimation()
        }

        // 无障碍支持: 播报辅助功能语音
        bezelView.isAccessibilityElement = true
        bezelView.accessibilityLabel = label.text ?? "HUD"
        UIAccessibility.post(notification: .screenChanged, argument: bezelView)

        if animated {
            animate(in: true, type: animationType) { [weak self] _ in
                guard let self = self else { return }
                self.delegate?.hudWasShown?(self)
            }
        } else {
            backgroundView.alpha = 1.0
            bezelView.alpha = 1.0
            delegate?.hudWasShown?(self)
        }
    }

    /// 隐藏 HUD
    public func hide(animated: Bool = true) {
        assert(Thread.isMainThread, "JTHUD 必须在主线程调用")

        graceTimer?.invalidate()
        graceTimer = nil

        if minShowTime > 0.0, let started = showStarted {
            let elapsed = Date().timeIntervalSince(started)
            if elapsed < minShowTime {
                let remaining = minShowTime - elapsed
                let timer = Timer(timeInterval: remaining, repeats: false) { [weak self] _ in
                    guard let self = self else { return }
                    self.hideUsingAnimation(animated)
                }
                RunLoop.current.add(timer, forMode: .common)
                minShowTimer = timer
                return
            }
        }

        hideUsingAnimation(animated)
    }

    /// 延迟指定时间隐藏
    public func hide(animated: Bool = true, afterDelay delay: TimeInterval) {
        hideDelayTimer?.invalidate()
        let timer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in
            guard let self = self else { return }
            self.hide(animated: animated)
        }
        RunLoop.current.add(timer, forMode: .common)
        hideDelayTimer = timer
    }

    private func hideUsingAnimation(_ animated: Bool) {
        hasFinished = true
        hideDelayTimer?.invalidate()
        hideDelayTimer = nil
        minShowTimer?.invalidate()
        minShowTimer = nil

        if animated && showStarted != nil {
            showStarted = nil
            animate(in: false, type: animationType) { [weak self] _ in
                self?.finishAndCleanup()
            }
        } else {
            showStarted = nil
            bezelView.alpha = 0.0
            backgroundView.alpha = 0.0
            finishAndCleanup()
        }
    }

    private func finishAndCleanup() {
        alpha = 0.0
        if removeFromSuperViewOnHide {
            removeFromSuperview()
        }
        UIAccessibility.post(notification: .screenChanged, argument: nil)
        completionBlock?()
        delegate?.hudWasHidden?(self)
    }

    // MARK: - 动画驱动引擎

    private func animate(in animatingIn: Bool, type: JTHUDAnimation, completion: ((Bool) -> Void)?) {
        var resolvedType = type
        if resolvedType == .zoom {
            resolvedType = animatingIn ? .zoomIn : .zoomOut
        }

        let smallScale = CGAffineTransform(scaleX: 0.65, y: 0.65)
        let largeScale = CGAffineTransform(scaleX: 1.35, y: 1.35)

        if animatingIn {
            bezelView.alpha = 0.0
            backgroundView.alpha = 0.0
            switch resolvedType {
            case .zoomIn:
                bezelView.transform = smallScale
            case .zoomOut:
                bezelView.transform = largeScale
            case .spring:
                bezelView.transform = smallScale
            case .fade, .zoom:
                bezelView.transform = .identity
            }
        }

        let duration: TimeInterval = animatingIn ? 0.28 : 0.22
        let damping: CGFloat = (resolvedType == .spring || resolvedType == .zoomIn) ? 0.82 : 1.0

        UIView.animate(withDuration: duration,
                       delay: 0,
                       usingSpringWithDamping: damping,
                       initialSpringVelocity: 0,
                       options: [.beginFromCurrentState, .curveEaseInOut],
                       animations: {
            if animatingIn {
                self.bezelView.transform = .identity
                self.bezelView.alpha = 1.0
                self.backgroundView.alpha = 1.0
            } else {
                switch resolvedType {
                case .zoomIn:
                    self.bezelView.transform = largeScale
                case .zoomOut:
                    self.bezelView.transform = smallScale
                case .spring, .fade, .zoom:
                    self.bezelView.transform = smallScale
                }
                self.bezelView.alpha = 0.0
                self.backgroundView.alpha = 0.0
            }
        }, completion: completion)
    }

    // MARK: - 静态快捷类方法

    /// 向指定视图添加并展示 HUD
    @discardableResult
    public static func show(addedTo view: UIView, animated: Bool = true) -> JTHUD {
        let hud = JTHUD(view: view)
        hud.removeFromSuperViewOnHide = true
        view.addSubview(hud)
        hud.show(animated: animated)
        return hud
    }

    /// 在指定视图中查找顶层正在展示的 HUD 并隐藏
    @discardableResult
    public static func hide(for view: UIView, animated: Bool = true) -> Bool {
        guard let hud = hud(for: view) else { return false }
        hud.removeFromSuperViewOnHide = true
        hud.hide(animated: animated)
        return true
    }

    /// 获取指定视图上挂载的最顶层有效 JTHUD 实例 (排除正在淡出/已隐藏的实例)
    public static func hud(for view: UIView) -> JTHUD? {
        for subview in view.subviews.reversed() {
            if let hud = subview as? JTHUD, !hud.hasFinished {
                return hud
            }
        }
        return nil
    }
}
