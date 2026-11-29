//
//  UIView+Extension.swift
//  JetChat
//
//  Created by Mac on 2018/8/16.
//  Copyright © 2018年 iOS. All rights reserved.
//

import UIKit
import SnapKit
import RxSwift
import RxCocoa
import NSObject_Rx

extension UIView {

    /// x
    public var x: CGFloat {
        get { frame.origin.x }
        set { frame.origin.x = newValue }
    }

    /// y
    public var y: CGFloat {
        get { frame.origin.y }
        set { frame.origin.y = newValue }
    }

    /// maxX
    public var maxX: CGFloat {
        get { frame.maxX }
        set { frame.origin.x = newValue - frame.size.width }
    }

    /// maxY
    public var maxY: CGFloat {
        get { frame.maxY }
        set { frame.origin.y = newValue - frame.size.height }
    }

    /// width
    public var width: CGFloat {
        get { frame.size.width }
        set { frame.size.width = newValue }
    }

    /// height
    public var height: CGFloat {
        get { frame.size.height }
        set { frame.size.height = newValue }
    }

    /// centerX
    public var centerX: CGFloat {
        get { center.x }
        set { center.x = newValue }
    }

    /// centerY
    public var centerY: CGFloat {
        get { center.y }
        set { center.y = newValue }
    }

    /// size
    public var size: CGSize {
        get { frame.size }
        set { frame.size = newValue }
    }

    /// origin
    public var origin: CGPoint {
        get { frame.origin }
        set { frame.origin = newValue }
    }

    /// cornerRadius
    public var radius: CGFloat {
        get { layer.cornerRadius }
        set {
            layer.cornerRadius = newValue
            guard layer.masksToBounds else { return }
            layer.masksToBounds = true
        }
    }

    /// borderWidth
    public var borderWidth: CGFloat {
        get { layer.borderWidth }
        set {
            layer.borderWidth = newValue
            guard layer.masksToBounds else { return }
            layer.masksToBounds = true
        }
    }

    /// 设置视图阴影与圆角
    public func makeLayerShadowCorner(size: CGSize = CGSize(width: 0, height: 3),
                                      radius: CGFloat = 4,
                                      color: UIColor = UIColor(red: 0, green: 0, blue: 0, alpha: 0.5),
                                      opacity: Float = 1,
                                      corner: CGFloat = 18) {
        layer.shadowColor = color.cgColor
        layer.shadowOffset = size
        layer.shadowRadius = radius
        layer.shadowOpacity = opacity
        layer.cornerRadius = corner
    }
}

// MARK: - 链式布局协议

protocol ViewChainable {}
extension ViewChainable where Self: UIView {
    @discardableResult
    func config(_ config: (Self) -> Void) -> Self {
        config(self)
        return self
    }
}

extension UIView: ViewChainable {

    @discardableResult
    func adhere(toSuperView: UIView) -> Self {
        toSuperView.addSubview(self)
        return self
    }

    @discardableResult
    func layout(snapKitMaker: (ConstraintMaker) -> Void) -> Self {
        snp.makeConstraints { make in
            snapKitMaker(make)
        }
        return self
    }
}

// MARK: - 响应者链与手势绑定

extension UIView {

    /// 沿响应者链向上查找所属的 UIViewController
    public func findViewController() -> UIViewController? {
        var nextResponder: UIResponder? = next
        while let responder = nextResponder {
            if let vc = responder as? UIViewController {
                return vc
            }
            nextResponder = responder.next
        }
        return nil
    }

    func tapClosure(callback: @escaping () -> Void) {
        let tapGesture = UITapGestureRecognizer()
        isUserInteractionEnabled = true
        addGestureRecognizer(tapGesture)

        tapGesture.rx.event.bind { _ in
            callback()
        }.disposed(by: rx.disposeBag)
    }
}
