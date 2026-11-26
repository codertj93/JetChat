//
//  FYChatBaseViewController.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2019/11/13.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import FDFullscreenPopGesture
import IQKeyboardManagerSwift
import JXPhotoBrowser
import RxSwift

/// 聊天会话类型枚举
public enum ChatType: Int {
    /// 单聊
    case singleChat  = 1
    /// 群聊
    case groupedChat = 2
}

private let kTextMessageCellIdentifier  = "kTextMessageCellIdentifier"
private let kImageMessageCellIdentifier = "kImageMessageCellIdentifier"
private let kVideoMessageCellIdentifier = "kVideoMessageCellIdentifier"

/// 聊天会话核心控制器（支持单聊、群聊自动消息模拟、图文/视频收发、消息转发及 iPhone Duo 动态折展适配）
class FYChatBaseViewController: FYBaseViewController {

    // MARK: - Private State

    /// 键盘或底部功能面板是否处于展开状态
    private var isBecome: Bool = false
    /// 是否刚刚触发过消息发送或键盘切换（防止滚动回调误触发收起）
    private var isSended: Bool = true
    /// 群聊自动发言定时器是否已启动
    private var isTimered: Bool = false
    /// 工具栏初始高度
    private let kToolBarDefaultH: CGFloat = 52.0
    /// 记录上一次布局容器尺寸（避免无意义的重复重排）
    private var lastLayoutSize: CGSize = .zero
    /// 相册图片与视频选择服务
    private let mediaPicker = FYMediaPickerService()

    // MARK: - Public Properties

    /// 当前聊天实体模型（单聊好友或群组）
    var chatModel: FYMessageChatModel? = FYMessageChatModel()

    /// 是否由消息转发页面进入
    var isForward: Bool = false
    /// 待转发的消息对象
    var forwardData: FYMessageItem?

    /// 群聊模拟自动消息定时器
    var timer: Timer?
    /// 聊天消息视图模型
    var viewModel: FYMessageViewModel?
    /// 当前会话的消息数据源
    var dataSource: [FYMessageItem] = []

    /// 底部多功能聊天输入键盘
    private lazy var keyboardView: ChatKeyboardView = {
        let toolBarY = kScreenH - kNavigaH - kToolBarDefaultH - kSafeAreaBottom
        let view = ChatKeyboardView(frame: CGRect(x: 0, y: toolBarY, width: kScreenW, height: kToolBarDefaultH))
        view.delegate = self
        return view
    }()

    // MARK: - Life Cycle

    /// 构造聊天会话控制器
    /// - Parameters:
    ///   - chatModel: 聊天会话实体（单聊/群聊）
    ///   - isForward: 是否为消息转发场景
    convenience init(chatModel: FYMessageChatModel, isForward: Bool = false) {
        self.init()
        self.chatModel = chatModel
        self.isForward = isForward
        self.viewModel = FYMessageViewModel(chatModel: chatModel)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        IQKeyboardManager.shared.enable = false
        IQKeyboardManager.shared.enableAutoToolbar = false
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // 聊天室内禁用侧滑返回手势以防止与文本选择/横向滑动冲突
        navigationController?.interactivePopGestureRecognizer?.isEnabled = false
        navigationController?.fd_fullscreenPopGestureRecognizer.isEnabled = false
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        IQKeyboardManager.shared.enable = true
        IQKeyboardManager.shared.enableAutoToolbar = true
        stopChatTimer()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.theme.backgroundColor = themed { $0.FYColor_BackgroundColor_V2 }

        configNavBar()
        loadCacheData()
    }

    deinit {
        stopChatTimer()
    }

    // MARK: - UI Setup & Layout

    private func configNavBar() {
        if chatModel?.nickName.isBlank == false {
            navigationItem.title = chatModel?.nickName
        } else {
            navigationItem.title = chatModel?.name
        }

        if chatModel?.chatType == 2 {
            let rightBarButtonItem = UIBarButtonItem(
                title: "退出群".rLocalized(),
                style: .plain,
                target: self,
                action: #selector(exitGroupChat)
            )
            navigationItem.rightBarButtonItem = rightBarButtonItem
        }
    }

    override func makeUI() {
        super.makeUI()

        let topInset = view.safeAreaInsets.top
        let initialTableHeight = max(0, kScreenH - topInset - (kToolBarDefaultH + kSafeAreaBottom))
        plainTabView.frame = CGRect(x: 0, y: topInset, width: kScreenW, height: initialTableHeight)
        plainTabView.dataSource = self
        plainTabView.delegate = self
        plainTabView.separatorStyle = .none
        plainTabView.estimatedRowHeight = 0
        plainTabView.tableFooterView = UIView()
        plainTabView.showsVerticalScrollIndicator = true

        // 点击消息列表空白区域时收起键盘
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTableTapGesture(_:)))
        tapGesture.cancelsTouchesInView = false
        plainTabView.addGestureRecognizer(tapGesture)

        registerChatCell()
        view.addSubview(plainTabView)
        view.addSubview(keyboardView)

        viewModel?.tableView = plainTabView
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let currentSize = view.bounds.size
        guard currentSize.width > 0, currentSize.height > 0, currentSize != lastLayoutSize else { return }
        let widthChanged = abs(currentSize.width - lastLayoutSize.width) > 0.5
        lastLayoutSize = currentSize

        // 适配容器首次布局及 iPhone Duo 折叠/展开或旋转时的动态尺寸重排
        keyboardView.adaptToContainerSize(currentSize)
        let topInset = view.safeAreaInsets.top
        plainTabView.frame = CGRect(
            x: 0,
            y: topInset,
            width: currentSize.width,
            height: max(0, keyboardView.y - topInset)
        )
        if widthChanged {
            plainTabView.reloadData()
        }
    }

    @objc private func handleTableTapGesture(_ tap: UITapGestureRecognizer) {
        if isBecome {
            NotificationCenter.default.post(name: .kChatTextKeyboardNeedHide, object: nil)
        }
    }

    // MARK: - ViewModel Binding

    override func bindViewModel() {
        super.bindViewModel()

        let refresh = Observable.of(Observable.never(), loadingTrigger).merge()
        let input = FYMessageViewModel.Input(makeMessage: refresh, makeBrowser: refresh)
        let output = viewModel?.transform(input: input)

        output?.message.asDriver(onErrorJustReturn: FYMessageItem())
            .drive(onNext: { [weak self] msgItem in
                guard let self = self, msgItem.msgType != nil else { return }
                self.reloadChatData(msgItem)
            }).disposed(by: rx.disposeBag)

        output?.browser.asDriver(onErrorJustReturn: [])
            .drive(onNext: { [weak self] objects in
                guard let self = self, !objects.isEmpty else { return }
                self.browserWithData(objects, index: self.viewModel?.imageIndex.value ?? 0)
            }).disposed(by: rx.disposeBag)

        if isForward, let messageItem = forwardData {
            reloadChatData(messageItem)
        }
    }

    // MARK: - Timer & Widget Helpers

    private func startChatTimer() {
        if chatModel?.chatType == 2 && !isTimered {
            timer = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in
                self?.makeGroupAutoSend()
            }
            if let timer = timer {
                RunLoop.main.add(timer, forMode: .common)
            }
            isTimered = true
        }
    }

    private func stopChatTimer() {
        timer?.invalidate()
        timer = nil
        isTimered = false
    }

    private func saveWidgetData(item: FYMessageItem) {
        if let object = item.toJSON() {
            FYUserDefaultManager.saveWidgetObject(object)
        }
        AppDelegate.app.reloadWidgetData()
    }

    private func registerChatCell() {
        plainTabView.register(FYTextMessageCell.self, forCellReuseIdentifier: kTextMessageCellIdentifier)
        plainTabView.register(FYImageMessageCell.self, forCellReuseIdentifier: kImageMessageCellIdentifier)
        plainTabView.register(FYVideoMessageCell.self, forCellReuseIdentifier: kVideoMessageCellIdentifier)
    }

    /// 平滑滚动到最新一条消息
    private func scrollToBottom(_ animated: Bool = true) {
        guard !dataSource.isEmpty else { return }
        plainTabView.scrollToLast(at: .bottom, animated: animated)
    }

    /// 退出群聊
    @objc private func exitGroupChat() {
        EasyAlertView.customAlert(
            title: "确定退出当前群组吗？".rLocalized(),
            message: "",
            confirm: "确定".rLocalized(),
            cancel: "取消".rLocalized(),
            vc: self,
            confirmBlock: { [weak self] in
                guard let self = self, let uid = self.chatModel?.uid else { return }
                self.stopChatTimer()
                FYDBQueryHelper.shared.deleteFromChatWithId(uid)
                FYDBQueryHelper.shared.deleteFromMesssageWithId(uid)
                NotificationCenter.default.post(name: .kNeedRefreshChatInfoList, object: nil)

                let message = String(format: "你已退出%@群聊", self.chatModel?.name ?? "")
                MBHUD.showMessage(message)
                self.navigationController?.popViewController()
            },
            cancelBlock: {}
        )
    }
}

// MARK: - ChatKeyboardViewDelegate

extension FYChatBaseViewController: ChatKeyboardViewDelegate {

    func keyboard(_ keyboard: ChatKeyboardView, DidFinish content: String) {
        makeChatMessage(.text, content: content)
    }

    func keyboard(_ keyboard: ChatKeyboardView, DidBecome isBecome: Bool) {
        self.isSended = true
        self.isBecome = isBecome
    }

    func keyboard(_ keyboard: ChatKeyboardView, DidMoreMenu type: ChatMoreMenuType) {
        openMediaPicker(type)
    }

    func keyboard(_ keyboard: ChatKeyboardView, DidObserver offsetY: CGFloat) {
        syncTableViewWithKeyboardTop(offsetY)
    }

    /// 同步聊天列表底部边界与键盘顶部对齐，并在键盘弹起时自动将最新消息滚动至可视区域底部
    private func syncTableViewWithKeyboardTop(_ offsetY: CGFloat) {
        let targetHeight = max(0, offsetY)
        let currentWidth = view.bounds.width > 0 ? view.bounds.width : kScreenW
        let topInset = view.safeAreaInsets.top
        plainTabView.frame = CGRect(
            x: 0,
            y: topInset,
            width: currentWidth,
            height: max(0, targetHeight - topInset)
        )

        if !dataSource.isEmpty && isBecome {
            scrollToBottom(false)
        }
    }

    private func makeChatMessage(_ type: ChatDataType, content: String = "", pickedImageURL: String? = nil) {
        viewModel?.browserType.accept(.none)
        viewModel?.pickedImageURL.accept(pickedImageURL)
        viewModel?.messageType.accept(type)
        if type == .text {
            viewModel?.content.accept(content)
        }
        loadingTrigger.onNext(())
        startChatTimer()
    }

    /// 模拟群组聊天自动发送消息
    @objc private func makeGroupAutoSend() {
        viewModel?.browserType.accept(.none)
        viewModel?.messageType.accept(.autoSend)
        loadingTrigger.onNext(())
    }

    private func reloadChatData(_ msgItem: FYMessageItem) {
        isSended = true
        dataSource.append(msgItem)
        viewModel?.dataSource.accept(dataSource)
        DispatchQueue.main.async {
            self.plainTabView.reloadData {
                self.syncTableViewWithKeyboardTop(self.keyboardView.y)
                self.scrollToBottom(true)
                self.beginCacheMessage(msgItem)
            }
        }
        saveWidgetData(item: msgItem)
    }
}

// MARK: - MoreMenu Media Picker

extension FYChatBaseViewController {

    private func openMediaPicker(_ type: ChatMoreMenuType) {
        let mode: FYMediaPickerMode
        switch type {
        case .album:
            mode = .image
        case .video:
            mode = .video
        default:
            return
        }

        mediaPicker.present(from: self, mode: mode) { [weak self] result in
            guard let self = self else { return }
            switch result {
            case let .success(.image(fileURL)):
                self.makeChatMessage(.image, pickedImageURL: fileURL.absoluteString)
            case let .success(.video(videoURL, coverURL)):
                self.viewModel?.pickedVideoURL.accept(videoURL.absoluteString)
                self.viewModel?.pickedVideoCoverURL.accept(coverURL?.absoluteString)
                self.makeChatMessage(.video)
            case let .failure(error):
                MBHUD.showMessage(error.localizedDescription)
            }
        }
    }
}

// MARK: - WCDB Database Persistence

extension FYChatBaseViewController {

    func beginCacheMessage(_ object: FYMessageItem) {
        FYDBQueryHelper.shared.insertFromMessage(object)

        // 当前用户正处于该聊天室中，会话未读数始终清零并通知会话列表刷新
        if let uid = chatModel?.uid, let chat = chatModel {
            chat.unReadCount = 0
            FYDBQueryHelper.shared.updateFromChatModel(chat, uid: uid)
            NotificationCenter.default.post(name: .kNeedRefreshSesstionList, object: nil)
        }
    }

    func loadCacheData(_ toBottom: Bool = true) {
        if let chatId = chatModel?.uid {
            dataSource = FYDBQueryHelper.shared.qureyFromMessagesWithChatId(chatId)
            viewModel?.dataSource.accept(dataSource)
        }

        plainTabView.reloadData()
        if toBottom {
            DispatchQueue.main.async {
                self.scrollToBottom(false)
            }
        }
    }
}

// MARK: - UITableViewDataSource

extension FYChatBaseViewController: UITableViewDataSource {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return dataSource.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let model = dataSource[safe: indexPath.row] else {
            return UITableViewCell()
        }
        switch model.msgType {
        case 1:
            let textCell = tableView.dequeueReusableCell(withIdentifier: kTextMessageCellIdentifier) as! FYTextMessageCell
            textCell.delegate = self
            configureCellModel(cell: textCell, at: indexPath)
            return textCell
        case 2:
            let imageCell = tableView.dequeueReusableCell(withIdentifier: kImageMessageCellIdentifier) as! FYImageMessageCell
            configureCellModel(cell: imageCell, at: indexPath)
            imageCell.delegate = self
            return imageCell
        case 3:
            let videoCell = tableView.dequeueReusableCell(withIdentifier: kVideoMessageCellIdentifier) as! FYVideoMessageCell
            configureCellModel(cell: videoCell, at: indexPath)
            videoCell.delegate = self
            return videoCell
        default:
            return UITableViewCell()
        }
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        guard let model = dataSource[safe: indexPath.row] else {
            return 0.01
        }
        switch model.msgType {
        case 1:
            // 纯 Swift 确定性高度计算
            let maxBubbleTextWidth: CGFloat = isIPhoneDuoUnfolded ? min(kScreenW * 0.58, 420.0) : (kScreenW * 0.55)
            let font = UIFont.systemFont(ofSize: 15)
            let textHeight: CGFloat
            if let asText = ChatFindEmotion.shared.buildAttributedText(text: model.message, font: font) {
                let rect = asText.value.boundingRect(
                    with: CGSize(width: maxBubbleTextWidth, height: .greatestFiniteMagnitude),
                    options: [.usesLineFragmentOrigin, .usesFontLeading],
                    context: nil
                )
                textHeight = ceil(rect.height) + 8
            } else {
                textHeight = (model.message ?? "").textSize(maxBubbleTextWidth, font: font).height + 8
            }
            let topHeaderHeight: CGFloat = (model.sendType == 0) ? 48.0 : 68.0
            return max(80.0, topHeaderHeight + textHeight + 18.0)
        case 2, 3:
            let availableWidth = view.bounds.width > 0 ? view.bounds.width : kScreenW
            let mediaSize = FYMediaLayout.displaySize(imageURL: model.image, availableWidth: availableWidth)
            return FYMediaLayout.rowHeight(mediaHeight: mediaSize.height, sendType: model.sendType)
        default:
            return 0.01
        }
    }

    func configureCellModel(cell: UITableViewCell, at indexPath: IndexPath) {
        if let textCell = cell as? FYTextMessageCell {
            textCell.model = dataSource[safe: indexPath.row]
        } else if let imageCell = cell as? FYImageMessageCell {
            imageCell.model = dataSource[safe: indexPath.row]
        } else if let videoCell = cell as? FYVideoMessageCell {
            videoCell.model = dataSource[safe: indexPath.row]
        }
    }
}

// MARK: - FYMessageBaseCellDelegate

extension FYChatBaseViewController: FYMessageBaseCellDelegate {

    func cell(_ cell: FYMessageBaseCell, didMenu style: MenuShowStyle, model: FYMessageItem) {
        switch style {
        case .delete:
            if let indexPath = plainTabView.indexPath(for: cell) {
                dataSource.remove(at: indexPath.row)
                viewModel?.dataSource.accept(dataSource)
                if let messageId = model.messageId {
                    FYDBQueryHelper.shared.deleteFromMessageId(messageId)
                }
                plainTabView.deleteRows(at: [indexPath], with: .fade)
                NotificationCenter.default.post(name: .kNeedRefreshSesstionList, object: nil)
            }
        case .copy:
            if let message = model.message, !message.isEmpty {
                message.stringGeneral()
            }
        case .share:
            messageForward(model)
        }
    }

    func cell(_ cell: FYMessageBaseCell, didTapAvatarAt model: FYMessageItem) {
        guard model.sendType != 0, let chatId = model.chatId else { return }
        let userModel = FYDBQueryHelper.shared.qureyFromChatId(chatId)
        let infoVC = FYContactsInfoViewController()
        infoVC.chatModel = userModel
        navigationController?.pushViewController(infoVC)
    }

    func cell(_ cell: FYMessageBaseCell, didTapPictureAt model: FYMessageItem) {
        if let row = plainTabView.indexPath(for: cell)?.item, model.msgType == 2 {
            viewModel?.messageType.accept(.none)
            viewModel?.imageIndex.accept(row)
            viewModel?.browserType.accept(.image)
            loadingTrigger.onNext(())
        }
    }

    func cell(_ cell: FYMessageBaseCell, didTapVideoAt model: FYMessageItem) {
        if let row = plainTabView.indexPath(for: cell)?.item, model.msgType == 3 {
            viewModel?.messageType.accept(.none)
            viewModel?.imageIndex.accept(row)
            viewModel?.browserType.accept(.video)
            loadingTrigger.onNext(())
        }
    }

    /// 跳转消息转发列表
    private func messageForward(_ message: FYMessageItem) {
        guard let chatType = message.chatType else { return }
        let forwardVC = FYMessageForwardViewController()
        forwardVC.forwardStyle = (chatType == 1) ? .friend : .grouped
        forwardVC.messageItem = message
        navigationController?.pushViewController(forwardVC)
    }
}

// MARK: - UITableViewDelegate & UIScrollViewDelegate

extension FYChatBaseViewController: UITableViewDelegate, UIScrollViewDelegate {

    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
        isSended = false
        if isBecome {
            NotificationCenter.default.post(name: .kChatTextKeyboardNeedHide, object: nil)
        }
    }
}

// MARK: - Pure Swift JXPhotoBrowser Media Presentation

extension FYChatBaseViewController {

    func browserWithData(_ dataSource: [AnyObject]?, index: Int = 0) {
        guard let mediaItems = dataSource as? [FYMediaBrowseItem], !mediaItems.isEmpty else { return }
        let mappedIndex = (viewModel?.browserIndexs.value[index] ?? (index + 1)) - 1
        let safeIndex = max(0, min(mappedIndex, mediaItems.count - 1))
        FYPhotoBrowserManager.shared.present(items: mediaItems, initialIndex: safeIndex, from: self)
    }
}
