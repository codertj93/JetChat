//
//  ChatViewController.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/11/13.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import FDFullscreenPopGesture
import IQKeyboardManagerSwift
import JXPhotoBrowser
import RxSwift

private let kTextMessageCellIdentifier  = "kTextMessageCellIdentifier"
private let kImageMessageCellIdentifier = "kImageMessageCellIdentifier"
private let kVideoMessageCellIdentifier = "kVideoMessageCellIdentifier"

/// 聊天会话核心控制器（支持单聊、群聊自动消息模拟、图文/视频收发、消息转发及 iPhone Duo 动态折展适配）
class ChatViewController: BaseViewController {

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
    private let mediaPicker = MediaPickerService()

    // MARK: - Public Properties

    /// 当前聊天实体模型（单聊好友或群组）
    var chatModel: MessageChatModel? = MessageChatModel()

    /// 是否由消息转发页面进入
    var isForward: Bool = false
    /// 待转发的消息对象
    var forwardData: MessageItem?

    /// 群聊模拟自动消息定时器
    var timer: Timer?
    /// 聊天消息视图模型
    var viewModel: MessageViewModel?
    /// 当前会话的消息数据源
    var dataSource: [MessageItem] = []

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
    convenience init(chatModel: MessageChatModel, isForward: Bool = false) {
        self.init()
        self.chatModel = chatModel
        self.isForward = isForward
        self.viewModel = MessageViewModel(chatModel: chatModel)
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
        view.theme.backgroundColor = themed { $0.backgroundColor2 }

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
                title: AppStrings.groupQuitTitle,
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
        if !dataSource.isEmpty && isSended {
            scrollToBottom(false)
        }
    }

    @objc private func handleTableTapGesture(_ tap: UITapGestureRecognizer) {
        if isBecome {
            NotificationCenter.default.post(name: .chatKeyboardNeedHide, object: nil)
        }
    }

    // MARK: - ViewModel Binding

    override func bindViewModel() {
        super.bindViewModel()

        let refresh = Observable.of(Observable.never(), loadingTrigger).merge()
        let input = MessageViewModel.Input(makeMessage: refresh)
        let output = viewModel?.transform(input: input)

        output?.message
            .drive(onNext: { [weak self] msgItem in
                guard let self = self, msgItem.msgType != nil else { return }
                self.reloadChatData(msgItem)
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

    private func saveWidgetData(item: MessageItem) {
        if let object = item.toDictionary() {
            UserDefaultManager.saveWidgetObject(object)
        }
        AppDelegate.app.reloadWidgetData()
    }

    private func registerChatCell() {
        plainTabView.register(TextMessageCell.self, forCellReuseIdentifier: kTextMessageCellIdentifier)
        plainTabView.register(ImageMessageCell.self, forCellReuseIdentifier: kImageMessageCellIdentifier)
        plainTabView.register(VideoMessageCell.self, forCellReuseIdentifier: kVideoMessageCellIdentifier)
    }

    /// 平滑滚动到最新一条消息
    private func scrollToBottom(_ animated: Bool = true) {
        guard !dataSource.isEmpty else { return }
        plainTabView.layoutIfNeeded()
        plainTabView.scrollToLast(at: .bottom, animated: animated)
    }

    /// 退出群聊
    @objc private func exitGroupChat() {
        UIAlertController.customAlert(
            title: AppStrings.groupQuitAlertTitle,
            message: "",
            confirm: AppStrings.commonConfirm,
            cancel: AppStrings.commonCancel,
            vc: self,
            confirmBlock: { [weak self] in
                guard let self = self, let uid = self.chatModel?.uid else { return }
                self.stopChatTimer()
                DataBaseQueryHelper.shared.deleteFromChatWithId(uid)
                DataBaseQueryHelper.shared.deleteFromMesssageWithId(uid)
                NotificationCenter.default.post(name: .needRefreshChatInfoList, object: nil)

                let message = AppStrings.format("group_quit_success_format", self.chatModel?.name ?? "")
                JTProgressHUD.showMessage(message)
                self.navigationController?.popViewController()
            },
            cancelBlock: {}
        )
    }
}

// MARK: - ChatKeyboardViewDelegate

extension ChatViewController: ChatKeyboardViewDelegate {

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

    /// 同步聊天列表底部边界与键盘顶部对齐，并在键盘弹起或输入框伸缩时执行物理级底部锚定跟随
    private func syncTableViewWithKeyboardTop(_ offsetY: CGFloat) {
        let targetHeight = max(0, offsetY)
        let currentWidth = view.bounds.width > 0 ? view.bounds.width : kScreenW
        let topInset = view.safeAreaInsets.top
        let oldHeight = plainTabView.frame.height
        let newHeight = max(0, targetHeight - topInset)
        let heightDelta = oldHeight - newHeight

        plainTabView.frame = CGRect(
            x: 0,
            y: topInset,
            width: currentWidth,
            height: newHeight
        )

        guard !dataSource.isEmpty else { return }
        if heightDelta > 0.5 {
            // 键盘上推或输入框增高导致列表可视区域缩小时，同步补偿 contentOffset.y，实现微信级物理推顶跟随
            let contentH = plainTabView.contentSize.height
            let maxOffsetY = max(0, contentH - newHeight)
            let targetOffsetY = min(maxOffsetY, max(0, plainTabView.contentOffset.y + heightDelta))
            plainTabView.setContentOffset(CGPoint(x: 0, y: targetOffsetY), animated: false)
        } else if isBecome {
            scrollToBottom(false)
        }
    }

    private func makeChatMessage(_ type: ChatDataType, content: String = "", pickedImageURL: String? = nil) {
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
        viewModel?.messageType.accept(.autoSend)
        loadingTrigger.onNext(())
    }

    private func reloadChatData(_ msgItem: MessageItem) {
        isSended = true
        // 1. 按 5 分钟时间聚合规则计算新消息是否展示顶部时间胶囊
        msgItem.showTimestamp = MessageRowLayout.shouldShowTimestamp(for: msgItem, previous: dataSource.last)

        // 2. 预热行高与气泡排版缓存，确保插入行与配置 Cell 时零延迟
        let availableWidth = view.bounds.width > 0 ? view.bounds.width : kScreenW
        _ = MessageRowLayout.rowHeight(for: msgItem, availableWidth: availableWidth)

        let insertionIndex = dataSource.count
        dataSource.append(msgItem)

        // 3. 同帧无抖动插入并平滑推顶至底部（消除 performBatchUpdates completion 延迟引发的二次跳动）
        let insertAndScroll = { [weak self] in
            guard let self = self else { return }
            let expectedCount = insertionIndex + 1
            if self.dataSource.count == expectedCount,
               self.plainTabView.numberOfRows(inSection: 0) == insertionIndex {
                let indexPath = IndexPath(row: insertionIndex, section: 0)
                UIView.performWithoutAnimation {
                    self.plainTabView.insertRows(at: [indexPath], with: .none)
                }
            } else {
                self.plainTabView.reloadData()
            }
            self.scrollToBottom(true)
        }

        if Thread.isMainThread {
            insertAndScroll()
        } else {
            DispatchQueue.main.async(execute: insertAndScroll)
        }

        // 4. 确定性发送状态机流转：新发消息（.sending）经过短暂投递确认后平滑转为 .sent
        if msgItem.sendType == 0 && msgItem.deliveryState == .sending {
            let targetUUID = msgItem.runtimeUUID
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) { [weak self] in
                msgItem.deliveryState = .sent
                guard let self = self else { return }
                for cell in self.plainTabView.visibleCells {
                    if let baseCell = cell as? MessageBaseCell,
                       baseCell.model?.runtimeUUID == targetUUID {
                        baseCell.updateDeliveryStateUI()
                        break
                    }
                }
            }
        }

        beginCacheMessage(msgItem)
        saveWidgetData(item: msgItem)
    }
}

// MARK: - MoreMenu Media Picker

extension ChatViewController {

    private func openMediaPicker(_ type: ChatMoreMenuType) {
        let mode: MediaPickerMode
        switch type {
        case .album, .camera:
            mode = .image
        case .video:
            mode = .video
        case .location:
            JTProgressHUD.showMessage(AppStrings.chatMenuLocation)
            return
        case .voice:
            JTProgressHUD.showMessage(AppStrings.chatMenuVoice)
            return
        case .wallet:
            JTProgressHUD.showMessage(AppStrings.chatMenuWallet)
            return
        case .pay:
            JTProgressHUD.showMessage(AppStrings.chatMenuTransfer)
            return
        case .friendcard:
            JTProgressHUD.showMessage(AppStrings.chatMenuCard)
            return
        case .favorite:
            JTProgressHUD.showMessage(AppStrings.chatMenuCollection)
            return
        case .sight:
            JTProgressHUD.showMessage(AppStrings.commonHide)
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
                JTProgressHUD.showMessage(error.localizedDescription)
            }
        }
    }
}

// MARK: - WCDB Database Persistence

extension ChatViewController {

    func beginCacheMessage(_ object: MessageItem) {
        guard let chat = chatModel, let uid = chat.uid else {
            DataBaseQueryHelper.shared.insertFromMessage(object)
            NotificationCenter.default.post(name: .needRefreshSessionList, object: nil)
            return
        }

        chat.unReadCount = 0
        let chatSnapshot = MessageChatModel()
        chatSnapshot.identifier = chat.identifier
        chatSnapshot.uid = chat.uid
        chatSnapshot.name = chat.name
        chatSnapshot.avatar = chat.avatar
        chatSnapshot.isShowName = chat.isShowName
        chatSnapshot.chatType = chat.chatType
        chatSnapshot.unReadCount = 0
        chatSnapshot.nickName = chat.nickName

        DispatchQueue.global(qos: .utility).async {
            DataBaseQueryHelper.shared.insertFromMessage(object)
            DataBaseQueryHelper.shared.updateFromChatModel(chatSnapshot, uid: uid)
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: .needRefreshSessionList, object: nil)
            }
        }
    }

    func loadCacheData(_ toBottom: Bool = true) {
        guard let chatId = chatModel?.uid else {
            plainTabView.reloadData()
            return
        }

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let messages = DataBaseQueryHelper.shared.qureyFromMessagesWithChatId(chatId)
            DispatchQueue.main.async {
                guard let self = self, self.chatModel?.uid == chatId else { return }
                MessageRowLayout.applyTimestampGrouping(to: messages)
                self.dataSource = messages
                self.plainTabView.reloadData()
                if toBottom {
                    self.scrollToBottom(false)
                    DispatchQueue.main.async { [weak self] in
                        self?.scrollToBottom(false)
                    }
                }
            }
        }
    }
}

// MARK: - UITableViewDataSource

extension ChatViewController: UITableViewDataSource {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return dataSource.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let model = dataSource[safe: indexPath.row] else {
            return UITableViewCell()
        }
        switch model.msgType {
        case 1:
            guard let textCell = tableView.dequeueReusableCell(
                withIdentifier: kTextMessageCellIdentifier
            ) as? TextMessageCell else {
                return UITableViewCell()
            }
            textCell.delegate = self
            configureCellModel(cell: textCell, at: indexPath)
            return textCell
        case 2:
            guard let imageCell = tableView.dequeueReusableCell(
                withIdentifier: kImageMessageCellIdentifier
            ) as? ImageMessageCell else {
                return UITableViewCell()
            }
            configureCellModel(cell: imageCell, at: indexPath)
            imageCell.delegate = self
            return imageCell
        case 3:
            guard let videoCell = tableView.dequeueReusableCell(
                withIdentifier: kVideoMessageCellIdentifier
            ) as? VideoMessageCell else {
                return UITableViewCell()
            }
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
        let availableWidth = view.bounds.width > 0 ? view.bounds.width : kScreenW
        return MessageRowLayout.rowHeight(for: model, availableWidth: availableWidth)
    }

    func configureCellModel(cell: UITableViewCell, at indexPath: IndexPath) {
        if let textCell = cell as? TextMessageCell {
            textCell.model = dataSource[safe: indexPath.row]
        } else if let imageCell = cell as? ImageMessageCell {
            imageCell.model = dataSource[safe: indexPath.row]
        } else if let videoCell = cell as? VideoMessageCell {
            videoCell.model = dataSource[safe: indexPath.row]
        }
    }
}

// MARK: - MessageBaseCellDelegate

extension ChatViewController: MessageBaseCellDelegate {

    func cell(_ cell: MessageBaseCell, didMenu style: MenuShowStyle, model: MessageItem) {
        switch style {
        case .delete:
            if let indexPath = plainTabView.indexPath(for: cell) {
                dataSource.remove(at: indexPath.row)
                if let messageId = model.messageId {
                    DataBaseQueryHelper.shared.deleteFromMessageId(messageId)
                }
                plainTabView.deleteRows(at: [indexPath], with: .fade)
                NotificationCenter.default.post(name: .needRefreshSessionList, object: nil)
            }
        case .copy:
            if let message = model.message, !message.isEmpty {
                message.stringGeneral()
            }
        case .share:
            messageForward(model)
        }
    }

    func cell(_ cell: MessageBaseCell, didTapAvatarAt model: MessageItem) {
        guard model.sendType != 0, let chatId = model.chatId else { return }
        let userModel = DataBaseQueryHelper.shared.qureyFromChatId(chatId)
        let infoVC = ContactInfoViewController()
        infoVC.chatModel = userModel
        navigationController?.pushViewController(infoVC)
    }

    func cell(_ cell: MessageBaseCell, didTapPictureAt model: MessageItem) {
        guard model.msgType == 2 else { return }
        let imageMessages = dataSource.filter { $0.msgType == 2 }
        guard !imageMessages.isEmpty else { return }

        let clickedIndex = imageMessages.firstIndex(where: {
            if let targetId = model.messageId, let id = $0.messageId { return id == targetId }
            return $0.image == model.image && $0.date == model.date
        }) ?? 0

        let mediaItems = imageMessages.map { item in
            MediaBrowseItem(
                isVideo: false,
                mediaURL: item.image?.URLValue,
                coverURL: item.image?.URLValue,
                sourceView: nil
            )
        }
        PhotoBrowserManager.shared.present(items: mediaItems, initialIndex: clickedIndex, from: self) { [weak self] pageIdx in
            guard let self = self, let targetMsg = imageMessages[safe: pageIdx] else { return nil }
            if let rowIndex = self.dataSource.firstIndex(where: {
                if let targetId = targetMsg.messageId, let id = $0.messageId { return id == targetId }
                return $0.image == targetMsg.image && $0.date == targetMsg.date
            }),
               let imageCell = self.plainTabView.cellForRow(at: IndexPath(row: rowIndex, section: 0)) as? ImageMessageCell {
                return imageCell.pictureView
            }
            return nil
        }
    }

    func cell(_ cell: MessageBaseCell, didTapVideoAt model: MessageItem) {
        guard model.msgType == 3 else { return }
        let videoMessages = dataSource.filter { $0.msgType == 3 }
        guard !videoMessages.isEmpty else { return }

        let clickedIndex = videoMessages.firstIndex(where: {
            if let targetId = model.messageId, let id = $0.messageId { return id == targetId }
            return $0.video == model.video && $0.date == model.date
        }) ?? 0

        let mediaItems = videoMessages.map { item in
            MediaBrowseItem(
                isVideo: true,
                mediaURL: MediaLayout.resolveVideoURL(item.video),
                coverURL: item.image?.URLValue,
                sourceView: nil
            )
        }
        PhotoBrowserManager.shared.present(items: mediaItems, initialIndex: clickedIndex, from: self) { [weak self] pageIdx in
            guard let self = self, let targetMsg = videoMessages[safe: pageIdx] else { return nil }
            if let rowIndex = self.dataSource.firstIndex(where: {
                if let targetId = targetMsg.messageId, let id = $0.messageId { return id == targetId }
                return $0.video == targetMsg.video && $0.date == targetMsg.date
            }),
               let videoCell = self.plainTabView.cellForRow(at: IndexPath(row: rowIndex, section: 0)) as? VideoMessageCell {
                return videoCell.videoImageView
            }
            return nil
        }
    }

    /// 跳转消息转发列表
    private func messageForward(_ message: MessageItem) {
        guard let chatType = message.chatType else { return }
        let forwardVC = MessageForwardViewController()
        forwardVC.forwardStyle = (chatType == 1) ? .friend : .grouped
        forwardVC.messageItem = message
        navigationController?.pushViewController(forwardVC)
    }
}

// MARK: - UITableViewDelegate & UIScrollViewDelegate

extension ChatViewController: UITableViewDelegate, UIScrollViewDelegate {

    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
        isSended = false
        if isBecome {
            NotificationCenter.default.post(name: .chatKeyboardNeedHide, object: nil)
        }
    }
}
