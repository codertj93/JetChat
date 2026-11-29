//
//  CommentInputView.swift
//  JetChat
//
//  Created by Jett on 2020/5/12.
//  Copyright © 2022 Jett. All rights reserved.
//

import Foundation
import UIKit

protocol CommentInputViewDelegate: NSObjectProtocol {
    /// 容器高度变化通知
    func onTopChanged(_ top: CGFloat) -> Void
    /// 输入文本
    func onTextChanged(_ text: String) -> Void
    /// 点击发送
    func onSend(_ text: String) -> Void
}

class CommentInputView: UIView {
    fileprivate(set) lazy var contentView: UIView = {
        let v = UIView()
        v.theme.backgroundColor = themed { $0.backgroundColor13 }

        let separator = UIView()
        separator.theme.backgroundColor = themed { $0.borderColor9 }
        separator.tag = 1001
        v.addSubview(separator)
        return v
    }()

    /// 容器的最小高度
    fileprivate let contentMinHeight: CGFloat = 50
    /// 容器最大高度
    fileprivate let contentMaxHeight: CGFloat = 120
    /// 容器减去输入框的高度
    fileprivate let surplusHeight: CGFloat = 15
    /// 记录上一次容器高度
    fileprivate var previousCtHeight: CGFloat = 0
    /// 记录容器高度
    fileprivate var ctHeight: CGFloat = 0
    fileprivate(set) var keyboardHeight: CGFloat = 0
    /// 容器高度
    fileprivate(set) var ctTop: CGFloat = 0 {
        didSet {
            delegate?.onTopChanged(ctTop)
        }
    }
    weak var delegate: CommentInputViewDelegate?

    fileprivate(set) lazy var textView: MomentTextView = {
        let v = MomentTextView()
        v.theme.backgroundColor = themed { $0.backgroundColor12 }
        v.theme.textColor = themed { $0.mainTextColor1 }
        v.placeholder = AppStrings.momentsComment
        v.lineBreak = false
        v.returnKeyType = .send
        v.enablesReturnKeyAutomatically = true
        v.showsVerticalScrollIndicator = false
        v.showsHorizontalScrollIndicator = false
        v.layer.cornerRadius = 6
        v.layer.cornerCurve = .continuous
        v.layer.masksToBounds = true
        v.font = UIFont.systemFont(ofSize: 16)
        return v
    }()

    init() {
        super.init(frame: UIScreen.main.bounds)
        setup()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let width = bounds.width > 0 ? bounds.width : UIScreen.main.bounds.width
        let activeHeight = ctHeight > 0 ? ctHeight : contentMinHeight
        contentView.frame.size.width = width
        if let separator = contentView.viewWithTag(1001) {
            separator.frame = CGRect(x: 0, y: 0, width: width, height: 0.5)
        }
        let horizontalPadding: CGFloat = 15
        textView.frame = CGRect(
            x: horizontalPadding,
            y: surplusHeight / 2,
            width: max(100, width - horizontalPadding * 2),
            height: activeHeight - surplusHeight
        )
    }

    func show() {
        let targetWindow = kActiveWindow ?? UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
        guard let window = targetWindow else { return }

        self.frame = window.bounds
        self.backgroundColor = UIColor.black.withAlphaComponent(0.25)
        self.alpha = 0
        window.addSubview(self)

        let initialHeight = contentMinHeight
        contentView.frame = CGRect(x: 0, y: bounds.height, width: bounds.width, height: initialHeight)
        setNeedsLayout()
        layoutIfNeeded()

        textView.becomeFirstResponder()

        UIView.animate(withDuration: 0.25) {
            self.alpha = 1.0
        }
    }

    func dismiss() {
        textView.resignFirstResponder()
        UIView.animate(withDuration: 0.25, animations: {
            self.alpha = 0
            self.contentView.frame.origin.y = self.bounds.height
        }) { _ in
            self.textView.text = nil
            self.removeFromSuperview()
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let point = touches.first?.location(in: self) else {
            return
        }
        if !contentView.frame.contains(point) {
            dismiss()
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// 滚动collectionview
    func scrollForComment(_ rect: CGRect) {
        if keyboardHeight > 0 {
            let offset = rect.maxY - ctTop
            NotificationCenter.default.post(name: NSNotification.Name.list.contentOffset, object: offset)
        }
    }
}


fileprivate extension CommentInputView {

    func setup() {
        addSubview(contentView)
        contentView.addSubview(textView)

        textView.onKeyAction = { [weak self] action in
            guard let self = self else { return }

            switch action {
            case .keyboard(let rect, let duration):
                self.updateTop(rect: rect, duration: duration)
            case .change(_):
                self.updateHeight(self.textView.autoHeight)
                self.delegate?.onTextChanged(self.textView.text)
            case .done:
                let content = self.textView.text.trimmingCharacters(in: .whitespacesAndNewlines)
                self.dismiss()
                if !content.isEmpty {
                    self.delegate?.onSend(content)
                }
            default:
                break
            }
        }
    }

    func updateTop(rect: CGRect, duration: Double) {
        guard window != nil else { return }
        let screenHeight = bounds.height > 0 ? bounds.height : kScreenH
        var keyboardH: CGFloat = 0
        if rect.origin.y >= screenHeight - 0.5 {
            keyboardH = 0
        } else {
            keyboardH = rect.size.height
        }
        keyboardHeight = keyboardH

        let currentContentH = contentView.frame.height > 0 ? contentView.frame.height : contentMinHeight
        let top: CGFloat
        if keyboardH > 0 {
            top = max(0, screenHeight - currentContentH - keyboardHeight)
        } else {
            top = screenHeight
        }
        if ctTop == top { return }
        ctTop = top

        UIView.animate(withDuration: duration, delay: 0, options: [.curveEaseOut, .beginFromCurrentState], animations: {
            self.contentView.frame.origin.y = top
        }) { finished in
            if keyboardH == 0 {
                self.textView.text = nil
                self.updateHeight(self.textView.autoHeight)
                self.removeFromSuperview()
            }
        }
    }

    func updateHeight(_ height: CGFloat) {
        var newHeight = height + surplusHeight
        if newHeight < contentMinHeight || (textView.text ?? "").isEmpty {
            newHeight = contentMinHeight
        }
        if newHeight > contentMaxHeight {
            newHeight = contentMaxHeight
        }
        if newHeight == previousCtHeight {
            return
        }
        previousCtHeight = newHeight
        self.ctHeight = newHeight
        let screenHeight = bounds.height > 0 ? bounds.height : kScreenH
        ctTop = max(0, screenHeight - newHeight - keyboardHeight)

        UIView.animate(withDuration: 0.25) {
            self.contentView.frame.size.height = newHeight
            self.contentView.frame.origin.y = self.ctTop
            self.textView.frame.size.height = newHeight - self.surplusHeight
        }
    }
}
