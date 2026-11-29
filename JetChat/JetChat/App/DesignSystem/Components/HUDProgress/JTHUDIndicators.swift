//
//  JTHUDIndicators.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/29.
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit

// MARK: - HUD 规范化图片资源加载与配置器

/// 负责从 HUDAssets 资源文件夹、Asset Catalog 或宿主工程中精确加载各状态的图片资源（完全扁平化、支持外部自由替换与全局配置）
public enum JTHUDAssetImage {

    // MARK: - 全局自定义图片覆盖（供外部工程一行代码替换 HUD 图标）

    public static var customSuccessImage: UIImage?
    public static var customFailureImage: UIImage?
    public static var customErrorImage: UIImage?
    public static var customWarningImage: UIImage?

    /// 缓存历史或动态资源 Bundle（兼容历史 bundle 引入方式）
    private static let bundle: Bundle? = {
        if let bundleURL = Bundle.main.url(forResource: "HUDAssets", withExtension: "bundle"),
           let b = Bundle(url: bundleURL) {
            return b
        }
        let currentBundle = Bundle(for: JTHUD.self)
        if let bundleURL = currentBundle.url(forResource: "HUDAssets", withExtension: "bundle"),
           let b = Bundle(url: bundleURL) {
            return b
        }
        return nil
    }()

    /// 精确加载指定名称的图片（原生支持文件夹直接配置、Asset Catalog、@2x/@3x 自适应以及 Apple CgBI 优化格式）
    public static func image(named name: String) -> UIImage? {
        // 1. 优先从主工程资源与 Asset Catalog 加载（文件夹内的 PNG 在 Copy Bundle Resources 时自动扁平化）
        if let img = UIImage(named: name) {
            return img
        }
        // 2. 尝试从子路径 HUDAssets/ 加载
        if let img = UIImage(named: "HUDAssets/\(name)") {
            return img
        }
        // 3. 尝试通过 Bundle 物理文件路径直接加载 (@3x -> @2x -> 原始)
        let bundles = [Bundle.main, Bundle(for: JTHUD.self)]
        for b in bundles {
            if let path = b.path(forResource: "\(name)@3x", ofType: "png"),
               let img = UIImage(contentsOfFile: path),
               let cgImage = img.cgImage {
                return UIImage(cgImage: cgImage, scale: 3.0, orientation: .up)
            }
            if let path = b.path(forResource: "\(name)@2x", ofType: "png"),
               let img = UIImage(contentsOfFile: path),
               let cgImage = img.cgImage {
                return UIImage(cgImage: cgImage, scale: 2.0, orientation: .up)
            }
            if let path = b.path(forResource: name, ofType: "png"),
               let img = UIImage(contentsOfFile: path) {
                return img
            }
        }
        // 4. 兼容 Bundle 包形式 (若外部仍按 bundle 接入)
        if let bundle = bundle, let img = UIImage(named: name, in: bundle, compatibleWith: nil) {
            return img
        }
        return nil
    }

    /// 成功状态图标 (icon_hud_success, 30x30pt)
    public static var success: UIImage? {
        return customSuccessImage ?? image(named: "icon_hud_success")
    }

    /// 失败状态图标 (icon_hud_failure, 30x30pt)
    public static var failure: UIImage? {
        return customFailureImage ?? image(named: "icon_hud_failure")
    }

    /// 异常/错误状态图标 (icon_hud_error, 38x38pt)
    public static var error: UIImage? {
        return customErrorImage ?? image(named: "icon_hud_error")
    }

    /// 警告/小感叹号状态图标 (icon_status_error, 13x13pt)
    public static var statusError: UIImage? {
        return customWarningImage ?? image(named: "icon_status_error")
    }
}

// MARK: - 矢量动态图标类型

public enum JTVectorType {
    case success
    case error
    case warning
}

// MARK: - 矢量动态指示器 (CAShapeLayer 贝塞尔曲线描边动效)

public class JTVectorIndicatorView: UIView {

    public let type: JTVectorType
    public var strokeColor: UIColor = .white {
        didSet {
            circleLayer.strokeColor = strokeColor.cgColor
            contentLayer.strokeColor = strokeColor.cgColor
            dotLayer?.fillColor = strokeColor.cgColor
        }
    }

    public var lineWidth: CGFloat = 3.0 {
        didSet {
            circleLayer.lineWidth = lineWidth
            contentLayer.lineWidth = lineWidth
        }
    }

    private let circleLayer = CAShapeLayer()
    private let contentLayer = CAShapeLayer()
    private var dotLayer: CAShapeLayer?

    public init(type: JTVectorType, size: CGFloat = 38.0) {
        self.type = type
        super.init(frame: CGRect(x: 0, y: 0, width: size, height: size))
        backgroundColor = .clear
        translatesAutoresizingMaskIntoConstraints = false
        setupLayers()
    }

    required init?(coder: NSCoder) {
        self.type = .success
        super.init(coder: coder)
        setupLayers()
    }

    public override var intrinsicContentSize: CGSize {
        return bounds.size
    }

    private func setupLayers() {
        let size = bounds.size.width
        let center = CGPoint(x: size / 2.0, y: size / 2.0)
        let radius = (size - lineWidth) / 2.0

        // 外圆环
        let circlePath = UIBezierPath(arcCenter: center,
                                      radius: radius,
                                      startAngle: -CGFloat.pi / 2.0,
                                      endAngle: CGFloat.pi * 1.5,
                                      clockwise: true)
        circleLayer.path = circlePath.cgPath
        circleLayer.strokeColor = strokeColor.cgColor
        circleLayer.fillColor = UIColor.clear.cgColor
        circleLayer.lineWidth = lineWidth
        circleLayer.lineCap = .round
        circleLayer.strokeEnd = 1.0
        layer.addSublayer(circleLayer)

        // 内部符号
        contentLayer.strokeColor = strokeColor.cgColor
        contentLayer.fillColor = UIColor.clear.cgColor
        contentLayer.lineWidth = lineWidth
        contentLayer.lineCap = .round
        contentLayer.lineJoin = .round
        contentLayer.strokeEnd = 1.0
        layer.addSublayer(contentLayer)

        let contentPath = UIBezierPath()

        switch type {
        case .success:
            // 对勾路径: (左 -> 底部拐角 -> 右上)
            let start = CGPoint(x: size * 0.28, y: size * 0.52)
            let mid = CGPoint(x: size * 0.44, y: size * 0.68)
            let end = CGPoint(x: size * 0.72, y: size * 0.36)
            contentPath.move(to: start)
            contentPath.addLine(to: mid)
            contentPath.addLine(to: end)

        case .error:
            // 交叉叉号路径
            let padding = size * 0.32
            contentPath.move(to: CGPoint(x: padding, y: padding))
            contentPath.addLine(to: CGPoint(x: size - padding, y: size - padding))
            contentPath.move(to: CGPoint(x: size - padding, y: padding))
            contentPath.addLine(to: CGPoint(x: padding, y: size - padding))

        case .warning:
            // 感叹号上半段直线
            contentPath.move(to: CGPoint(x: size / 2.0, y: size * 0.28))
            contentPath.addLine(to: CGPoint(x: size / 2.0, y: size * 0.58))

            // 感叹号下半段实心圆点
            let dot = CAShapeLayer()
            let dotSize = lineWidth * 1.2
            let dotRect = CGRect(x: (size - dotSize) / 2.0, y: size * 0.68, width: dotSize, height: dotSize)
            dot.path = UIBezierPath(ovalIn: dotRect).cgPath
            dot.fillColor = strokeColor.cgColor
            layer.addSublayer(dot)
            self.dotLayer = dot
        }

        contentLayer.path = contentPath.cgPath
    }

    /// 触发优雅的动态描边入场动画
    public func startStrokeAnimation(duration: TimeInterval = 0.35) {
        circleLayer.strokeEnd = 0.0
        contentLayer.strokeEnd = 0.0
        dotLayer?.opacity = 0.0

        CATransaction.begin()
        CATransaction.setAnimationDuration(duration)
        CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(name: .easeInEaseOut))

        let circleAnim = CABasicAnimation(keyPath: "strokeEnd")
        circleAnim.fromValue = 0.0
        circleAnim.toValue = 1.0
        circleAnim.duration = duration * 0.6
        circleAnim.fillMode = .forwards
        circleAnim.isRemovedOnCompletion = false
        circleLayer.add(circleAnim, forKey: "circleStroke")

        let contentAnim = CABasicAnimation(keyPath: "strokeEnd")
        contentAnim.fromValue = 0.0
        contentAnim.toValue = 1.0
        contentAnim.beginTime = CACurrentMediaTime() + duration * 0.4
        contentAnim.duration = duration * 0.6
        contentAnim.fillMode = .forwards
        contentAnim.isRemovedOnCompletion = false
        contentLayer.add(contentAnim, forKey: "contentStroke")

        if let dot = dotLayer {
            let dotAnim = CABasicAnimation(keyPath: "opacity")
            dotAnim.fromValue = 0.0
            dotAnim.toValue = 1.0
            dotAnim.beginTime = CACurrentMediaTime() + duration * 0.7
            dotAnim.duration = duration * 0.3
            dotAnim.fillMode = .forwards
            dotAnim.isRemovedOnCompletion = false
            dot.add(dotAnim, forKey: "dotOpacity")
        }

        CATransaction.commit()
    }
}

// MARK: - 环形进度指示器 (Annular Progress Ring)

public class JTAnnularProgressView: UIView {

    public var progress: Float = 0.0 {
        didSet {
            let clamped = max(0.0, min(1.0, progress))
            progressLayer.strokeEnd = CGFloat(clamped)
        }
    }

    public var progressTintColor: UIColor = .white {
        didSet {
            progressLayer.strokeColor = progressTintColor.cgColor
        }
    }

    public var backgroundTintColor: UIColor = UIColor.white.withAlphaComponent(0.2) {
        didSet {
            backgroundLayer.strokeColor = backgroundTintColor.cgColor
        }
    }

    public var lineWidth: CGFloat = 3.0 {
        didSet {
            backgroundLayer.lineWidth = lineWidth
            progressLayer.lineWidth = lineWidth
        }
    }

    private let backgroundLayer = CAShapeLayer()
    private let progressLayer = CAShapeLayer()

    public init(size: CGFloat = 38.0) {
        super.init(frame: CGRect(x: 0, y: 0, width: size, height: size))
        backgroundColor = .clear
        translatesAutoresizingMaskIntoConstraints = false
        setupLayers()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupLayers()
    }

    public override var intrinsicContentSize: CGSize {
        return bounds.size
    }

    private func setupLayers() {
        let size = bounds.size.width
        let center = CGPoint(x: size / 2.0, y: size / 2.0)
        let radius = (size - lineWidth) / 2.0

        let path = UIBezierPath(arcCenter: center,
                                radius: radius,
                                startAngle: -CGFloat.pi / 2.0,
                                endAngle: CGFloat.pi * 1.5,
                                clockwise: true)

        backgroundLayer.path = path.cgPath
        backgroundLayer.strokeColor = backgroundTintColor.cgColor
        backgroundLayer.fillColor = UIColor.clear.cgColor
        backgroundLayer.lineWidth = lineWidth
        layer.addSublayer(backgroundLayer)

        progressLayer.path = path.cgPath
        progressLayer.strokeColor = progressTintColor.cgColor
        progressLayer.fillColor = UIColor.clear.cgColor
        progressLayer.lineWidth = lineWidth
        progressLayer.lineCap = .round
        progressLayer.strokeEnd = 0.0
        layer.addSublayer(progressLayer)
    }
}

// MARK: - 扇形饼图进度指示器 (Determinate Round Pie View)

public class JTRoundProgressView: UIView {

    public var progress: Float = 0.0 {
        didSet {
            setNeedsDisplay()
        }
    }

    public var progressTintColor: UIColor = .white {
        didSet { setNeedsDisplay() }
    }

    public var backgroundTintColor: UIColor = UIColor.white.withAlphaComponent(0.2) {
        didSet { setNeedsDisplay() }
    }

    public init(size: CGFloat = 38.0) {
        super.init(frame: CGRect(x: 0, y: 0, width: size, height: size))
        backgroundColor = .clear
        isOpaque = false
        translatesAutoresizingMaskIntoConstraints = false
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        backgroundColor = .clear
        isOpaque = false
    }

    public override var intrinsicContentSize: CGSize {
        return CGSize(width: 38.0, height: 38.0)
    }

    public override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }

        let lineWidth: CGFloat = 2.0
        let allRect = bounds
        let circleRect = allRect.insetBy(dx: lineWidth / 2.0, dy: lineWidth / 2.0)
        let center = CGPoint(x: bounds.midX, y: bounds.midY)

        // 绘制外层边框圆环
        progressTintColor.setStroke()
        backgroundTintColor.setFill()
        context.setLineWidth(lineWidth)
        context.strokeEllipse(in: circleRect)

        // 绘制底色圆盘
        let radius = (allRect.width - 4.0) / 2.0
        let fillRadius = radius - lineWidth
        if fillRadius > 0 {
            // 扇形填充
            let clamped = CGFloat(max(0.0, min(1.0, progress)))
            let startAngle = -CGFloat.pi / 2.0
            let endAngle = startAngle + (2.0 * CGFloat.pi * clamped)

            let path = UIBezierPath()
            path.move(to: center)
            path.addArc(withCenter: center, radius: fillRadius, startAngle: startAngle, endAngle: endAngle, clockwise: true)
            path.close()

            progressTintColor.setFill()
            path.fill()
        }
    }
}

// MARK: - 水平条形进度指示器 (Horizontal Bar Progress View)

public class JTBarProgressView: UIView {

    public var progress: Float = 0.0 {
        didSet {
            setNeedsDisplay()
        }
    }

    public var progressTintColor: UIColor = .white {
        didSet { setNeedsDisplay() }
    }

    public var lineColor: UIColor = .white {
        didSet { setNeedsDisplay() }
    }

    public var progressRemainingColor: UIColor = .clear {
        didSet { setNeedsDisplay() }
    }

    public init() {
        super.init(frame: CGRect(x: 0, y: 0, width: 120.0, height: 10.0))
        backgroundColor = .clear
        isOpaque = false
        translatesAutoresizingMaskIntoConstraints = false
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        backgroundColor = .clear
        isOpaque = false
    }

    public override var intrinsicContentSize: CGSize {
        return CGSize(width: 120.0, height: 10.0)
    }

    public override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }

        let lineWidth: CGFloat = 2.0
        let radius = bounds.height / 2.0

        // 绘制边框
        context.setLineWidth(lineWidth)
        context.setStrokeColor(lineColor.cgColor)
        context.setFillColor(progressRemainingColor.cgColor)

        let borderRect = bounds.insetBy(dx: lineWidth / 2.0, dy: lineWidth / 2.0)
        let borderPath = UIBezierPath(roundedRect: borderRect, cornerRadius: radius)
        borderPath.stroke()

        // 绘制内部进度条
        let clamped = CGFloat(max(0.0, min(1.0, progress)))
        let innerPadding: CGFloat = 2.0
        let maxWidth = bounds.width - (innerPadding * 2.0)
        let progressWidth = maxWidth * clamped

        if progressWidth > 0 {
            let innerRect = CGRect(x: innerPadding,
                                   y: innerPadding,
                                   width: progressWidth,
                                   height: bounds.height - (innerPadding * 2.0))
            let innerRadius = innerRect.height / 2.0
            let innerPath = UIBezierPath(roundedRect: innerRect, cornerRadius: innerRadius)
            context.setFillColor(progressTintColor.cgColor)
            innerPath.fill()
        }
    }
}
