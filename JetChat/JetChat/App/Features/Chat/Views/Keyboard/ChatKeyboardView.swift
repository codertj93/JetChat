//
//  ChatKeyboardView.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/11/14.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit

/// 聊天输入键盘核心代理协议
protocol ChatKeyboardViewDelegate: AnyObject {
    /// 完成文本/表情消息输入并点击发送
    func keyboard(_ keyboard: ChatKeyboardView, DidFinish content: String)
    /// 键盘或底部功能面板展开/收起状态变更
    func keyboard(_ keyboard: ChatKeyboardView, DidBecome isBecome: Bool)
    /// 键盘顶部 y 坐标实时变更回调（用于驱动聊天列表高度与底部滚动同步）
    func keyboard(_ keyboard: ChatKeyboardView, DidObserver offsetY: CGFloat)
    /// 底部更多功能菜单项点击回调
    func keyboard(_ keyboard: ChatKeyboardView, DidMoreMenu type: ChatMoreMenuType)
}

extension ChatKeyboardViewDelegate {
    func keyboard(_ keyboard: ChatKeyboardView, DidFinish content: String) {}
    func keyboard(_ keyboard: ChatKeyboardView, DidBecome isBecome: Bool) {}
    func keyboard(_ keyboard: ChatKeyboardView, DidObserver offsetY: CGFloat) {}
    func keyboard(_ keyboard: ChatKeyboardView, DidMoreMenu type: ChatMoreMenuType) {}
}

/// 聊天底部多功能输入面板组件
/// - Note: 集成自适应多行增长输入框 (`ChatGrowingTextView`)、双源表情面板 (`ChatEmojiListView`) 与更多菜单 (`ChatMoreMenuView`)。
///         全面适配 iOS 17.6 ~ iOS 26 键盘通知动画曲线及 iPhone Duo 折叠屏动态容器尺寸。
final class ChatKeyboardView: UIView {

    // MARK: - Constants

    private let kSpace: CGFloat = 8.0
    private let kViewWH: CGFloat = 36.0
    private let kLineHeight: CGFloat = 0.5
    private let kDefaultTextHeight: CGFloat = 36.0
    private let kPanelContentHeight: CGFloat = 250.0

    // MARK: - Properties

    weak var delegate: ChatKeyboardViewDelegate?

    /// 工具栏当前高度（随多行文本动态伸缩，默认 52pt）
    private(set) var toolBarHeight: CGFloat = 52.0
    /// 当前系统键盘高度
    private var keyboardHeight: CGFloat = 0.0
    /// 底部表情/更多功能面板容器高度
    private var contentHeight: CGFloat = 0.0

    /// 是否正在展示表情面板
    private var isShowEmoji = false
    /// 是否正在展示更多功能面板
    private var isShowMore = false
    /// 是否正在展示系统软键盘
    private var isShowKeyboard = false

    /// 父容器实时宽度（优先取 superview.bounds.width，回退至 kScreenW）
    private var containerWidth: CGFloat {
        if let w = superview?.bounds.width, w > 0 {
            return w
        }
        return bounds.width > 0 ? bounds.width : kScreenW
    }

    /// 父容器实时高度（优先取 superview.bounds.height，回退至 kScreenH - kNavigaH）
    private var containerHeight: CGFloat {
        if let h = superview?.bounds.height, h > 0 {
            return h
        }
        return kScreenH - kNavigaH
    }

    // MARK: - UI Components

    /// 表情 & 键盘切换按钮
    private lazy var emojiButton: UIButton = {
        let button = UIButton(type: .custom)
        let x: CGFloat = kScreenW - self.kViewWH * 2 - self.kSpace * 2
        button.frame = CGRect(x: x, y: self.kSpace, width: self.kViewWH, height: self.kViewWH)
        button.setImage(UIImage(named: "ToolViewEmotion"), for: .normal)
        button.setImage(UIImage(named: "ToolViewEmotionHL"), for: .highlighted)
        button.setImage(UIImage(named: "ToolViewKeyboard"), for: .selected)
        button.isSelected = false
        button.addTarget(self, action: #selector(emojiDidAction(_:)), for: .touchUpInside)
        return button
    }()

    /// 更多功能面板切换按钮
    private lazy var moreButton: UIButton = {
        let button = UIButton(type: .custom)
        let x: CGFloat = kScreenW - self.kViewWH - self.kSpace
        button.frame = CGRect(x: x, y: self.kSpace, width: self.kViewWH, height: self.kViewWH)
        button.setImage(UIImage(named: "TypeSelectorBtn_Black"), for: .normal)
        button.setImage(UIImage(named: "TypeSelectorBtnHL_Black"), for: .highlighted)
        button.addTarget(self, action: #selector(moreDidAction(_:)), for: .touchUpInside)
        return button
    }()

    /// 多行自适应文本输入框
    private lazy var chatTextView: ChatGrowingTextView = {
        let w: CGFloat = kScreenW - self.kViewWH * 2 - self.kSpace * 4
        let textView = ChatGrowingTextView(frame: CGRect(x: self.kSpace, y: self.kSpace, width: w, height: self.kViewWH))
        textView.placeholder = AppStrings.commonInputPlaceholder
        textView.theme.textColor = themed { $0.mainTextColor1 }
        textView.maxNumberOfLines = 5
        textView.delegate = self
        textView.didTextChangedHeightClosure = { [weak self] height in
            self?.changeKeyboardHeight(height: height)
        }
        return textView
    }()

    /// 顶部分割线
    private lazy var topLineView: UIView = {
        let lineView = UIView(frame: CGRect(x: 0, y: 0, width: kScreenW, height: kLineHeight))
        lineView.theme.backgroundColor = themed { $0.borderColor9 }
        return lineView
    }()

    /// 底部分割线
    private lazy var bottomLineView: UIView = {
        let lineView = UIView(frame: CGRect(x: 0, y: self.toolBarHeight - kLineHeight, width: kScreenW, height: kLineHeight))
        lineView.theme.backgroundColor = themed { $0.borderColor9 }
        return lineView
    }()

    /// 输入工具栏容器
    private lazy var toolBarView: UIView = {
        let view = UIView(frame: CGRect(x: 0, y: 0, width: kScreenW, height: self.toolBarHeight))
        view.theme.backgroundColor = themed { $0.backgroundColor13 }
        return view
    }()

    /// 底部功能面板（表情/更多）承载容器
    private lazy var contentView: UIView = {
        let y = self.toolBarView.maxY
        let view = UIView(frame: CGRect(x: 0, y: y, width: kScreenW, height: self.contentHeight))
        view.theme.backgroundColor = themed { $0.backgroundColor14 }
        return view
    }()

    /// 表情选择面板
    private lazy var emojiListView: ChatEmojiListView = {
        let view = ChatEmojiListView(frame: self.contentView.bounds)
        view.delegate = self
        view.theme.backgroundColor = themed { $0.backgroundColor14 }
        view.isHidden = true
        return view
    }()

    /// 更多菜单面板
    private lazy var moreMenuView: ChatMoreMenuView = {
        let view = ChatMoreMenuView(frame: self.contentView.bounds)
        view.isHidden = true
        view.delegate = self
        return view
    }()

    // MARK: - Life Cycle

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupKeyboardView()
        registerNotifications()
    }

    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        setupKeyboardView()
        registerNotifications()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let width = bounds.width > 0 ? bounds.width : containerWidth
        guard width > 0 else { return }

        toolBarView.frame = CGRect(x: 0, y: 0, width: width, height: toolBarHeight)

        let spaceY = toolBarView.height - kSpace - kViewWH
        let textW = width - kViewWH * 2 - kSpace * 4
        chatTextView.frame = CGRect(x: kSpace, y: kSpace, width: max(120, textW), height: toolBarHeight - kSpace * 2)
        emojiButton.frame = CGRect(x: width - kViewWH * 2 - kSpace * 2, y: spaceY, width: kViewWH, height: kViewWH)
        moreButton.frame = CGRect(x: width - kViewWH - kSpace, y: spaceY, width: kViewWH, height: kViewWH)

        topLineView.frame = CGRect(x: 0, y: 0, width: width, height: kLineHeight)
        bottomLineView.frame = CGRect(x: 0, y: toolBarView.height - kLineHeight, width: width, height: kLineHeight)

        contentView.frame = CGRect(x: 0, y: toolBarView.maxY, width: width, height: contentHeight)
        if !emojiListView.isHidden {
            emojiListView.frame = contentView.bounds
        }
        if !moreMenuView.isHidden {
            moreMenuView.frame = contentView.bounds
        }
    }

    // MARK: - Setup

    private func setupKeyboardView() {
        theme.backgroundColor = themed { $0.backgroundColor13 }
        isUserInteractionEnabled = true

        addSubview(toolBarView)
        toolBarView.addSubview(moreButton)
        toolBarView.addSubview(emojiButton)
        toolBarView.addSubview(chatTextView)
        toolBarView.addSubview(topLineView)
        toolBarView.addSubview(bottomLineView)

        addSubview(contentView)
        contentView.addSubview(moreMenuView)
        contentView.addSubview(emojiListView)
    }

    /// 注册系统键盘及收起通知（采用确定性方法通知代理，替代脆弱的 self.frame KVO）
    private func registerNotifications() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillShow(_:)),
            name: UIResponder.keyboardWillShowNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillHide(_:)),
            name: UIResponder.keyboardWillHideNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardNeedHide(_:)),
            name: .chatKeyboardNeedHide,
            object: nil
        )
    }

    /// 统一更新键盘 frame 并同步通知代理（消除 KVO 重入风险）
    private func applyKeyboardFrame(_ newFrame: CGRect) {
        let didChangeY = abs(self.frame.origin.y - newFrame.origin.y) > 0.1 || abs(self.frame.height - newFrame.height) > 0.1
        self.frame = newFrame
        if didChangeY {
            delegate?.keyboard(self, DidObserver: newFrame.origin.y)
        }
    }
}

// MARK: - ChatEmojiListViewDelegate

extension ChatKeyboardView: ChatEmojiListViewDelegate {

    func emojiView(_ emojiView: ChatEmojiListView, DidFinish emotion: ChatEmoticon) {
        if let emojiCode = emotion.emojiCode, !emojiCode.isEmpty {
            chatTextView.insertText(emojiCode)
        } else if let imgPath = emotion.imgPath, !imgPath.isEmpty {
            chatTextView.insertEmotion(emotion: emotion)
        }
    }

    func emojiView(_ emojiView: ChatEmojiListView, DidDelete backward: Bool) {
        chatTextView.deleteBackward()
    }

    func emojiView(_ emojiView: ChatEmojiListView, DidFinish isSend: Bool) {
        if isSend && !chatTextView.getEmotionString().isBlank {
            sendChatMessage()
        }
    }
}

// MARK: - ChatMoreMenuViewDelegate

extension ChatKeyboardView: ChatMoreMenuViewDelegate {

    func menu(_ view: ChatMoreMenuView, DidSelected type: ChatMoreMenuType) {
        delegate?.keyboard(self, DidMoreMenu: type)
    }
}

// MARK: - UITextViewDelegate

extension ChatKeyboardView: UITextViewDelegate {

    func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
        if text == "\n" {
            sendChatMessage()
            return false
        }
        return true
    }

    /// 提取文本与自定义表情富文本并触发发送回调
    private func sendChatMessage() {
        let content = chatTextView.getEmotionString()
        guard !content.isBlank else { return }
        delegate?.keyboard(self, DidFinish: content)

        chatTextView.resetInput()
        changeKeyboardHeight(height: kDefaultTextHeight)
    }
}

// MARK: - Keyboard Notification Handling

extension ChatKeyboardView {

    /// 系统软键盘即将弹出或高度变更
    @objc private func keyboardWillShow(_ noti: NSNotification) {
        guard let userInfo = noti.userInfo else { return }

        let duration = (userInfo[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double) ?? 0.25
        let endFrame = (userInfo[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue ?? .zero
        let curveRaw = (userInfo[UIResponder.keyboardAnimationCurveUserInfoKey] as? Int) ?? 7
        let animationOptions = UIView.AnimationOptions(rawValue: UInt(curveRaw) << 16)

        keyboardHeight = endFrame.height
        isShowKeyboard = true
        contentHeight = 0
        emojiButton.isSelected = false

        let wasShowingPanel = isShowEmoji || isShowMore
        isShowMore = false
        isShowEmoji = false

        delegate?.keyboard(self, DidBecome: true)

        let width = containerWidth
        let targetY = max(0, containerHeight - toolBarHeight - keyboardHeight)

        // 采用系统键盘原生曲线执行无缝接力过渡，动画完成后再隐藏底层表情/更多面板，彻底消除掉底闪跳
        UIView.animate(withDuration: duration, delay: 0, options: [animationOptions, .beginFromCurrentState]) {
            self.applyKeyboardFrame(CGRect(x: 0, y: targetY, width: width, height: self.toolBarHeight))
        } completion: { _ in
            if wasShowingPanel && self.isShowKeyboard {
                self.contentView.frame = CGRect(x: 0, y: self.toolBarView.maxY, width: width, height: 0)
                self.emojiListView.isHidden = true
                self.moreMenuView.isHidden = true
            }
        }
    }

    /// 系统软键盘即将收起
    @objc private func keyboardWillHide(_ noti: NSNotification) {
        guard let userInfo = noti.userInfo else { return }

        let duration = (userInfo[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double) ?? 0.25
        let curveRaw = (userInfo[UIResponder.keyboardAnimationCurveUserInfoKey] as? Int) ?? 7
        let animationOptions = UIView.AnimationOptions(rawValue: UInt(curveRaw) << 16)

        keyboardHeight = 0
        isShowKeyboard = false

        // 若当前是因为切换到了表情或更多面板而收起系统键盘，则由面板切换逻辑接管高度，不退回底部
        if isShowEmoji || isShowMore {
            return
        }

        delegate?.keyboard(self, DidBecome: false)

        let width = containerWidth
        let targetY = max(0, containerHeight - toolBarHeight - kSafeAreaBottom)

        UIView.animate(withDuration: duration, delay: 0, options: [animationOptions, .beginFromCurrentState]) {
            self.applyKeyboardFrame(CGRect(x: 0, y: targetY, width: width, height: self.toolBarHeight))
        }
    }

    /// 外部触发收起键盘与所有底部功能面板（如点击聊天列表空白处或向下滚动消息）
    @objc private func keyboardNeedHide(_ noti: NSNotification) {
        guard isShowKeyboard || isShowEmoji || isShowMore else { return }

        let wasShowingPanel = isShowEmoji || isShowMore
        isShowEmoji = false
        isShowMore = false
        emojiButton.isSelected = false

        if isShowKeyboard {
            chatTextView.resignFirstResponder()
        }

        if wasShowingPanel {
            contentHeight = 0.0
            restToolbarContentHeight(true)
        }
        delegate?.keyboard(self, DidBecome: false)
    }
}

// MARK: - Panel Actions (Emoji & More Menu)

extension ChatKeyboardView {

    /// 表情按钮点击切换（系统键盘 ⇄ 表情面板）
    @objc private func emojiDidAction(_ button: UIButton) {
        button.isSelected.toggle()

        if button.isSelected {
            isShowEmoji = true
            if isShowMore {
                isShowMore = false
                moreMenuView.isHidden = true
            }
            showEmojiView()
        } else {
            // 从表情面板切回系统键盘：保持当前面板占位直至系统键盘动画接管，杜绝瞬间塌陷闪跳
            chatTextView.becomeFirstResponder()
        }
    }

    /// 展开表情面板
    private func showEmojiView() {
        contentHeight = kPanelContentHeight + kSafeAreaBottom
        contentView.isHidden = false
        emojiListView.isHidden = false
        moreMenuView.isHidden = true
        emojiListView.reloadData()
        chatTextView.resignFirstResponder()

        restToolbarContentHeight()
        delegate?.keyboard(self, DidBecome: true)
    }

    /// 更多按钮点击切换（系统键盘/表情面板 ⇄ 更多面板）
    @objc private func moreDidAction(_ button: UIButton) {
        if isShowMore {
            // 再次点击更多按钮时无缝切换回系统键盘输入
            chatTextView.becomeFirstResponder()
            return
        }

        isShowMore = true
        isShowEmoji = false
        emojiButton.isSelected = false

        contentHeight = kPanelContentHeight + kSafeAreaBottom
        contentView.isHidden = false
        moreMenuView.isHidden = false
        emojiListView.isHidden = true
        moreMenuView.reloadData()
        chatTextView.resignFirstResponder()

        restToolbarContentHeight()
        delegate?.keyboard(self, DidBecome: true)
    }

    /// 重新计算并动画更新底部功能面板容器高度与纵坐标（对齐 iOS 原生键盘动画曲线 curve = 7）
    private func restToolbarContentHeight(_ isReset: Bool = false) {
        let width = containerWidth
        let totalH = toolBarHeight + contentHeight
        let targetY: CGFloat

        if isReset {
            isShowEmoji = false
            isShowMore = false
            targetY = max(0, containerHeight - toolBarHeight - kSafeAreaBottom)
        } else {
            targetY = max(0, containerHeight - totalH)
        }

        let keyboardCurveOptions = UIView.AnimationOptions(rawValue: 7 << 16)
        UIView.animate(withDuration: 0.25, delay: 0, options: [keyboardCurveOptions, .beginFromCurrentState]) {
            self.contentView.frame = CGRect(x: 0, y: self.toolBarView.maxY, width: width, height: self.contentHeight)
            self.emojiListView.frame = self.contentView.bounds
            self.moreMenuView.frame = self.contentView.bounds
            self.applyKeyboardFrame(CGRect(x: 0, y: targetY, width: width, height: totalH))
        } completion: { _ in
            if isReset {
                self.emojiListView.isHidden = true
                self.moreMenuView.isHidden = true
            }
        }
    }
}

// MARK: - Dynamic Height & Foldable Screen Adaptation

extension ChatKeyboardView {

    /// 适配 iPhone Duo 折叠/展开及屏幕旋转时的容器宽度与纵坐标重排
    func adaptToContainerSize(_ containerSize: CGSize) {
        let width = containerSize.width > 0 ? containerSize.width : kScreenW
        let containerH = containerSize.height > 0 ? containerSize.height : (kScreenH - kNavigaH)
        let activeBottomOffset: CGFloat = isShowKeyboard ? keyboardHeight : (contentHeight > 0 ? contentHeight : kSafeAreaBottom)
        let totalHeight = toolBarHeight + contentHeight
        let targetY = max(0, containerH - toolBarHeight - activeBottomOffset)

        toolBarView.frame = CGRect(x: 0, y: 0, width: width, height: toolBarHeight)

        let spaceY = toolBarView.height - kSpace - kViewWH
        let textW = width - kViewWH * 2 - kSpace * 4
        chatTextView.frame = CGRect(x: kSpace, y: kSpace, width: max(120, textW), height: toolBarHeight - kSpace * 2)
        emojiButton.frame = CGRect(x: width - kViewWH * 2 - kSpace * 2, y: spaceY, width: kViewWH, height: kViewWH)
        moreButton.frame = CGRect(x: width - kViewWH - kSpace, y: spaceY, width: kViewWH, height: kViewWH)

        topLineView.frame = CGRect(x: 0, y: 0, width: width, height: kLineHeight)
        bottomLineView.frame = CGRect(x: 0, y: toolBarView.height - kLineHeight, width: width, height: kLineHeight)

        contentView.frame = CGRect(x: 0, y: toolBarView.maxY, width: width, height: contentHeight)
        emojiListView.frame = contentView.bounds
        moreMenuView.frame = contentView.bounds
        emojiListView.collectionView.collectionViewLayout.invalidateLayout()
        moreMenuView.collectionView.collectionViewLayout.invalidateLayout()

        applyKeyboardFrame(CGRect(x: 0, y: targetY, width: width, height: totalHeight))
    }

    /// 响应多行输入框内容高度动态伸缩
    func changeKeyboardHeight(_ isClear: Bool = false, height: CGFloat) {
        let clampedTextHeight = max(kDefaultTextHeight, height)
        let width = containerWidth
        let containerH = containerHeight

        toolBarHeight = clampedTextHeight + kSpace * 2
        toolBarView.frame = CGRect(x: 0, y: 0, width: width, height: toolBarHeight)

        let spaceY = toolBarView.height - kSpace - kViewWH
        let textW = width - kViewWH * 2 - kSpace * 4
        chatTextView.frame = CGRect(x: kSpace, y: kSpace, width: max(120, textW), height: clampedTextHeight)
        moreButton.frame = CGRect(x: width - kViewWH - kSpace, y: spaceY, width: kViewWH, height: kViewWH)
        emojiButton.frame = CGRect(x: width - kViewWH * 2 - kSpace * 2, y: spaceY, width: kViewWH, height: kViewWH)

        contentView.frame = CGRect(x: 0, y: toolBarView.maxY, width: width, height: contentHeight)
        topLineView.frame = CGRect(x: 0, y: 0, width: width, height: kLineHeight)
        bottomLineView.frame = CGRect(x: 0, y: toolBarView.height - kLineHeight, width: width, height: kLineHeight)

        if isShowKeyboard {
            isShowEmoji = false
            isShowMore = false
            let changedY = max(0, containerH - keyboardHeight - toolBarHeight)
            applyKeyboardFrame(CGRect(x: 0, y: changedY, width: width, height: toolBarView.height + contentView.height))
        } else {
            let bottomSafe = contentHeight > 0 ? 0 : kSafeAreaBottom
            let changedY = max(0, containerH - (toolBarView.height + contentView.height) - bottomSafe)
            applyKeyboardFrame(CGRect(x: 0, y: changedY, width: width, height: toolBarView.height + contentView.height))
        }
    }
}
