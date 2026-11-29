//
//  ChatEmojiListView.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/11/14.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit

/// 每页表情行数
private let kRowNumber = 3
/// 每页表情列数
private let kColumnNumber = 8
/// 单页表情容量
private let kEmotionCellNumberOfOnePage = kRowNumber * kColumnNumber

/// 表情选择面板代理协议
protocol ChatEmojiListViewDelegate: AnyObject {
    /// 点击选中单个表情
    func emojiView(_ emojiView: ChatEmojiListView, DidFinish emotion: ChatEmoticon)
    /// 点击右下角发送按钮
    func emojiView(_ emojiView: ChatEmojiListView, DidFinish isSend: Bool)
    /// 点击删除键回删一个字符/表情
    func emojiView(_ emojiView: ChatEmojiListView, DidDelete backward: Bool)
}

extension ChatEmojiListViewDelegate {
    func emojiView(_ emojiView: ChatEmojiListView, DidFinish emotion: ChatEmoticon) {}
    func emojiView(_ emojiView: ChatEmojiListView, DidFinish isSend: Bool) {}
    func emojiView(_ emojiView: ChatEmojiListView, DidDelete backward: Bool) {}
}

/// 聊天表情面板视图（支持 Apple Emoji 与微信经典表情双数据源切换）
final class ChatEmojiListView: UIView {

    // MARK: - Properties

    private var selectedIndex: Int = 0
    private let kBottomHeight: CGFloat = 44

    weak var delegate: ChatEmojiListViewDelegate?

    /// 控制分页指示器与底部栏显隐
    var hidePageController: Bool = false {
        didSet {
            sendButton.alpha = hidePageController ? 0.0 : 1.0
            pageControl.alpha = hidePageController ? 0.0 : 1.0
            bottomView.alpha = hidePageController ? 0.0 : 1.0
            UIView.animate(withDuration: 0.15, delay: 0, options: .curveEaseOut) {
                self.sendButton.isHidden = self.hidePageController
                self.pageControl.isHidden = self.hidePageController
                self.bottomView.isHidden = self.hidePageController
            }
            scrollToLeft()
        }
    }

    var pageIndicatorTintColor: UIColor? {
        didSet {
            guard let color = pageIndicatorTintColor else { return }
            pageControl.pageIndicatorTintColor = color
        }
    }

    var currentPageIndicatorTintColor: UIColor? {
        didSet {
            guard let color = currentPageIndicatorTintColor else { return }
            pageControl.currentPageIndicatorTintColor = color
        }
    }

    lazy var dataSource: [ChatEmoticon] = {
        return ChatEmotionHelper.getAppleAllEmotions()
    }()

    // MARK: - UI Components

    lazy var collectionView: UICollectionView = {
        let layout = ChatKeyboardFlowLayout(column: kColumnNumber, row: kRowNumber)
        let collection = UICollectionView(frame: self.bounds, collectionViewLayout: layout)
        collection.theme.backgroundColor = themed { $0.backgroundColor14 }
        collection.register(cellWithClass: ChatAppleEmojiCell.self)
        collection.showsHorizontalScrollIndicator = false
        collection.showsVerticalScrollIndicator = false
        collection.dataSource = self
        collection.delegate = self
        collection.isPagingEnabled = true
        return collection
    }()

    lazy var pageControl: UIPageControl = {
        let pager = UIPageControl()
        pager.backgroundColor = .clear
        pager.theme.pageIndicatorTintColor = themed { $0.borderColor1 }
        pager.theme.currentPageIndicatorTintColor = themed { $0.mainTextColor3 }
        pager.currentPage = 0
        pager.numberOfPages = calculatePageCount(for: self.dataSource.count)
        pager.isUserInteractionEnabled = false
        pager.isHidden = true
        return pager
    }()

    lazy var sendButton: UIButton = {
        let button = UIButton(type: .custom)
        button.setTitle(AppStrings.commonSend, for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .medium)
        button.setTitleColor(.white, for: .normal)
        button.theme.titleColor(from: themed { $0.placeholderColor3 }, for: .disabled)
        button.theme.backgroundColor = themed { $0.backgroundColor13 }
        button.isEnabled = false
        button.addTarget(self, action: #selector(sendContent), for: .touchUpInside)
        return button
    }()

    lazy var bottomView: UIView = {
        let toolBar = UIView()
        toolBar.theme.backgroundColor = themed { $0.backgroundColor14 }
        toolBar.isUserInteractionEnabled = true
        return toolBar
    }()

    lazy var appleEmojiBtn: UIButton = {
        let button = UIButton(type: .custom)
        button.setTitle("😊", for: .normal)
        button.addTarget(self, action: #selector(emojiAction(_:)), for: .touchUpInside)
        button.backgroundColor = .clear
        button.tag = 1000
        return button
    }()

    lazy var weChatEmojiBtn: UIButton = {
        let button = UIButton(type: .custom)
        button.setImage(UIImage(named: "icon_emoji_expression"), for: .normal)
        button.addTarget(self, action: #selector(emojiAction(_:)), for: .touchUpInside)
        button.backgroundColor = .clear
        button.tag = 1001
        return button
    }()

    lazy var emojiSelectView: UIView = {
        let v = UIView()
        v.theme.backgroundColor = themed { $0.backgroundColor15 }
        return v
    }()

    // MARK: - Life Cycle

    override init(frame: CGRect) {
        super.init(frame: frame)
        makeUI()
        reloadData()
        registerNotification()
    }

    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        makeUI()
        reloadData()
        registerNotification()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Setup

    private func makeUI() {
        theme.backgroundColor = themed { $0.backgroundColor14 }

        bottomView.addSubview(emojiSelectView)
        bottomView.addSubview(appleEmojiBtn)
        bottomView.addSubview(weChatEmojiBtn)
        bottomView.addSubview(sendButton)

        addSubview(bottomView)
        bringSubviewToFront(bottomView)
        addSubview(pageControl)
        addSubview(collectionView)

        bottomView.snp.makeConstraints { make in
            make.left.right.equalToSuperview()
            make.bottom.equalTo(safeAreaLayoutGuide.snp.bottom)
            make.height.equalTo(kBottomHeight)
        }

        emojiSelectView.snp.makeConstraints { make in
            make.left.equalToSuperview()
            make.height.equalToSuperview()
            make.width.equalTo(70)
        }

        appleEmojiBtn.snp.makeConstraints { make in
            make.left.equalToSuperview()
            make.height.equalToSuperview()
            make.width.equalTo(emojiSelectView)
        }

        weChatEmojiBtn.snp.makeConstraints { make in
            make.left.equalTo(appleEmojiBtn.snp.right)
            make.height.equalToSuperview()
            make.width.equalTo(emojiSelectView)
        }

        sendButton.snp.makeConstraints { make in
            make.right.equalToSuperview()
            make.height.equalToSuperview()
            make.width.equalTo(70)
        }

        pageControl.snp.makeConstraints { make in
            make.bottom.equalTo(bottomView.snp.top)
            make.centerX.equalToSuperview()
            make.height.equalTo(20)
        }

        collectionView.snp.makeConstraints { make in
            make.top.left.right.equalToSuperview()
            make.bottom.equalTo(pageControl.snp.top)
        }
    }

    private func registerNotification() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(contentDidChanged(_:)),
            name: .chatKeyboardChanged,
            object: nil
        )
    }

    private func calculatePageCount(for totalItems: Int) -> Int {
        guard totalItems > 0 else { return 0 }
        return (totalItems + kEmotionCellNumberOfOnePage - 1) / kEmotionCellNumberOfOnePage
    }

    // MARK: - Public Reload

    func reloadData() {
        setNeedsUpdateConstraints()
        layoutIfNeeded()

        pageControl.numberOfPages = calculatePageCount(for: dataSource.count)
        pageControl.currentPage = 0

        sendButton.alpha = 1.0
        pageControl.alpha = 1.0
        bottomView.alpha = 1.0
        sendButton.isHidden = false
        pageControl.isHidden = false
        bottomView.isHidden = false

        collectionView.reloadData()
        scrollToLeft()
    }

    // MARK: - Actions

    @objc private func sendContent() {
        delegate?.emojiView(self, DidFinish: true)
    }

    @objc private func emojiAction(_ button: UIButton) {
        let targetIndex = button.tag - 1000
        guard selectedIndex != targetIndex else { return }

        switch button.tag {
        case 1000:
            dataSource = ChatEmotionHelper.getAppleAllEmotions()
        default:
            dataSource = ChatEmotionHelper.getWeChatAllEmotions()
        }

        selectedIndex = targetIndex
        emojiSelection(index: selectedIndex)
        reloadData()
    }

    @objc private func emojiSelection(index: Int) {
        UIView.animate(withDuration: 0.25) {
            self.emojiSelectView.snp.updateConstraints { make in
                make.left.equalToSuperview().offset(70 * index)
            }
            self.emojiSelectView.superview?.layoutIfNeeded()
        }
    }

    @objc func scrollToLeft(_ animated: Bool = false) {
        guard !dataSource.isEmpty, collectionView.numberOfItems(inSection: 0) > 0 else { return }
        collectionView.setContentOffset(.zero, animated: animated)
        pageControl.currentPage = 0
    }

    @objc private func contentDidChanged(_ noti: Notification) {
        let enabled: Bool
        if let insertText = noti.object as? String {
            enabled = !insertText.isBlank
        } else if let insertAttrs = noti.object as? NSAttributedString {
            enabled = insertAttrs.length > 0
        } else {
            return
        }
        updateSendButtonAppearance(isEnabled: enabled)
    }

    private func updateSendButtonAppearance(isEnabled: Bool) {
        sendButton.isEnabled = isEnabled
        if isEnabled {
            sendButton.theme.backgroundColor = themed { $0.mainTextColor12 }
        } else {
            sendButton.theme.backgroundColor = themed { $0.backgroundColor13 }
        }
    }
}

// MARK: - UICollectionViewDataSource & Delegate

extension ChatEmojiListView: UICollectionViewDataSource, UICollectionViewDelegate {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return dataSource.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withClass: ChatAppleEmojiCell.self, for: indexPath)
        if let model = dataSource[safe: indexPath.row] {
            cell.model = model
        }
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard let emojiModel = dataSource[safe: indexPath.row] else { return }
        if emojiModel.isDelete {
            delegate?.emojiView(self, DidDelete: true)
        } else if !emojiModel.isSpace {
            delegate?.emojiView(self, DidFinish: emojiModel)
        }
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        guard scrollView == collectionView else { return }
        let pageWidth = scrollView.bounds.width > 0 ? scrollView.bounds.width : kScreenW
        let page = Int(round(scrollView.contentOffset.x / pageWidth))
        pageControl.currentPage = max(0, min(page, pageControl.numberOfPages - 1))
    }
}
