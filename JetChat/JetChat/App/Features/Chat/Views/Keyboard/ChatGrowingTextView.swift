//
//  ChatGrowingTextView.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/11/14.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit

/// 聊天输入框自适应多行伸缩 TextView
/// - Note: 支持占位文本 (`placeholder`)、最大行数封顶自动切换内部滚动、以及图文表情混排实时高度回调。
final class ChatGrowingTextView: UITextView {

    // MARK: - Constants

    /// 单行最小高度
    private let kMinTextViewHeight: CGFloat = 36.0
    /// 默认字体大小
    private let kDefaultFontSize: CGFloat = 15.0

    // MARK: - Properties

    /// 最大允许高度（由 `maxNumberOfLines` 动态计算）
    private var maxTextViewHeight: CGFloat = 100.0
    /// 上一次回调的高度（防止相同高度重复触发父视图重排）
    private var lastReportedHeight: CGFloat = 36.0

    /// 占位提示文本
    var placeholder: String? = "" {
        didSet {
            placeholderLabel.text = placeholder
        }
    }

    /// 占位文本颜色
    var placeholderColor: UIColor? = .black {
        didSet {
            placeholderLabel.textColor = placeholderColor
        }
    }

    /// 最大展示行数（超过该行数后固定高度并开启内部滚动）
    var maxNumberOfLines: Int = 5 {
        didSet {
            let lineHeight = (self.font ?? UIFont.systemFont(ofSize: kDefaultFontSize)).lineHeight
            let verticalInset = textContainerInset.top + textContainerInset.bottom
            maxTextViewHeight = ceil(lineHeight * CGFloat(max(1, maxNumberOfLines)) + verticalInset)
        }
    }

    /// 输入框高度变更回调
    var didTextChangedHeightClosure: ((CGFloat) -> Void)?

    /// 占位标签
    private lazy var placeholderLabel: UILabel = {
        let label = UILabel(frame: CGRect(x: 8, y: 7, width: 220, height: 22))
        label.numberOfLines = 1
        label.text = AppStrings.commonInputPlaceholder
        label.theme.textColor = themed { $0.placeholderColor3 }
        label.font = UIFont.systemFont(ofSize: self.kDefaultFontSize)
        label.isUserInteractionEnabled = false
        label.isAccessibilityElement = false
        return label
    }()

    // MARK: - Life Cycle

    override init(frame: CGRect, textContainer: NSTextContainer?) {
        super.init(frame: frame, textContainer: textContainer)
        setup()
    }

    required public init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let horizontalPadding = textContainerInset.left + textContainer.lineFragmentPadding
        placeholderLabel.frame = CGRect(
            x: horizontalPadding,
            y: textContainerInset.top,
            width: max(60, bounds.width - horizontalPadding * 2),
            height: (font ?? UIFont.systemFont(ofSize: kDefaultFontSize)).lineHeight
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        removeObserver(self, forKeyPath: "attributedText")
    }

    // MARK: - Setup

    private func setup() {
        theme.backgroundColor = themed { $0.backgroundColor12 }

        isScrollEnabled = false
        scrollsToTop = false
        showsHorizontalScrollIndicator = false
        showsVerticalScrollIndicator = false
        enablesReturnKeyAutomatically = true
        font = UIFont.systemFont(ofSize: kDefaultFontSize)
        textContainerInset = UIEdgeInsets(top: 8, left: 4, bottom: 8, right: 4)
        returnKeyType = .send

        layer.cornerRadius = 8
        layer.cornerCurve = .continuous
        layer.borderWidth = 0.5
        layer.theme.borderColor = themed { $0.borderColor9.cgColor }
        layer.masksToBounds = true
        accessibilityIdentifier = "chat_input_text_view"

        addSubview(placeholderLabel)
        registerChangeNotification()
    }

    private func registerChangeNotification() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(textDidChanged),
            name: UITextView.textDidChangeNotification,
            object: self
        )
        addObserver(self, forKeyPath: "attributedText", options: .new, context: nil)
    }

    override func observeValue(
        forKeyPath keyPath: String?,
        of object: Any?,
        change: [NSKeyValueChangeKey: Any]?,
        context: UnsafeMutableRawPointer?
    ) {
        if keyPath == "attributedText" {
            textDidChanged()
        } else {
            super.observeValue(forKeyPath: keyPath, of: object, change: change, context: context)
        }
    }
}

// MARK: - Height Calculation & Notification

extension ChatGrowingTextView {

    /// 文本或图文混排内容发生改变时重新度量高度
    @objc func textDidChanged() {
        let hasContent = hasText || attributedText.length > 0
        placeholderLabel.isHidden = hasContent

        let fallbackWidth = (superview?.bounds.width ?? UIScreen.main.bounds.width) - 104
        let targetWidth = bounds.width > 0 ? bounds.width : max(100, fallbackWidth)
        let constrainSize = CGSize(width: targetWidth, height: .greatestFiniteMagnitude)
        let fittedHeight = ceil(sizeThatFits(constrainSize).height)

        let targetHeight: CGFloat
        if !hasContent {
            isScrollEnabled = false
            targetHeight = kMinTextViewHeight
        } else if fittedHeight >= maxTextViewHeight {
            isScrollEnabled = true
            targetHeight = maxTextViewHeight
        } else {
            isScrollEnabled = false
            targetHeight = max(kMinTextViewHeight, fittedHeight)
        }

        if abs(targetHeight - lastReportedHeight) > 0.5 {
            lastReportedHeight = targetHeight
            var nowFrame = self.frame
            nowFrame.size.height = targetHeight
            self.frame = nowFrame
            didTextChangedHeightClosure?(targetHeight)
        }

        if isScrollEnabled {
            scrollRangeToVisible(selectedRange)
        }

        sendChangedNoti()
    }

    /// 发送完成后确定性重置输入框文本、占位符与单行高度状态
    func resetInput() {
        text = ""
        attributedText = NSAttributedString(string: "")
        isScrollEnabled = false
        placeholderLabel.isHidden = false
        lastReportedHeight = kMinTextViewHeight
        var nowFrame = self.frame
        nowFrame.size.height = kMinTextViewHeight
        self.frame = nowFrame
        sendChangedNoti()
    }

    /// 广播输入框内容变更通知（用于更新表情面板发送按钮可用状态）
    func sendChangedNoti() {
        NotificationCenter.default.post(
            name: .chatKeyboardChanged,
            object: getEmotionString(),
            userInfo: nil
        )
    }
}
