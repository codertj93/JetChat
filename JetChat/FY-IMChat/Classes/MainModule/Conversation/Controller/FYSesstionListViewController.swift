//
//  FYSesstionListViewController.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2019/8/18.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

private let kSessionsCellReuseIdentifier = "kSessionsCellReuseIdentifier"

/// 会话列表控制器。
/// 遵循大厂 MVVM 响应式架构设计，使用 `FYSesstionListViewModel` 管理数据流与业务操作。
class FYSesstionListViewController: FYBaseViewController {

    // MARK: - 业务模型与 ViewModel

    var dataSource: [FYMessageItem] = []
    private let viewModel = FYSesstionListViewModel()

    // MARK: - 响应式触发事件

    private let refreshRelay = PublishRelay<Void>()
    private let readAllRelay = PublishRelay<Void>()
    private let deleteChatRelay = PublishRelay<Int>()
    private let clearBadgeRelay = PublishRelay<Int>()

    // MARK: - UI 控件

    private lazy var clearButton: UIButton = {
        let button = UIButton(type: .custom)
        button.setTitle("全部已读".rLocalized(), for: .normal)
        button.theme.titleColor(from: themed { $0.FYColor_Main_TextColor_V11 }, for: .normal)
        button.titleLabel?.font = .PingFangRegular(16)
        button.sizeToFit()
        button.rxTapClosure { [weak self] in
            self?.readAllRelay.accept(())
            MBHUD.showSuccess("已清除全部未读消息数".rLocalized())
        }
        return button
    }()

    private lazy var clearBarButtonItem = UIBarButtonItem(customView: clearButton)

    private lazy var menuList: [FYCellDataConfig] = {
        let items = [
            FYCellDataConfig(title: "发起单聊".rLocalized(), image: "ic_tabbar01_selected", isShow: true),
            FYCellDataConfig(title: "发起群聊".rLocalized(), image: "ic_tabbar02_selected", isShow: true),
            FYCellDataConfig(title: "添加朋友".rLocalized(), image: "ic_tabbar03_selected", isShow: true),
            FYCellDataConfig(title: "扫一扫".rLocalized(), image: "ic_tabbar04_selected", isShow: false)
        ]
        return items
    }()

    // MARK: - 生命周期

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = "会话".rLocalized()

        registerSessionNoti()
        refreshRelay.accept(())
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshRelay.accept(())
    }

    override func makeUI() {
        super.makeUI()

        let rightBarButtonItem = UIBarButtonItem(
            image: R.image.icon_more_add(),
            style: .done,
            target: self,
            action: #selector(showPopMenu)
        )
        navigationItem.rightBarButtonItem = rightBarButtonItem

        setupTableView()
    }

    // MARK: - 响应式绑定

    override func bindViewModel() {
        let input = FYSesstionListViewModel.Input(
            refreshTrigger: refreshRelay.asObservable(),
            readAllTrigger: readAllRelay.asObservable(),
            deleteChatTrigger: deleteChatRelay.asObservable(),
            clearBadgeTrigger: clearBadgeRelay.asObservable()
        )

        let output = viewModel.transform(input: input)

        // 绑定会话数据流
        output.sessions
            .drive(onNext: { [weak self] items in
                guard let self = self else { return }
                self.dataSource = items
                self.plainTabView.reloadData()
            })
            .disposed(by: rx.disposeBag)

        // 绑定 TabBar 角标
        output.unreadBadge
            .drive(tabBarItem.rx.badgeValue)
            .disposed(by: rx.disposeBag)

        // 绑定全部已读按钮可见性
        output.isClearButtonVisible
            .drive(onNext: { [weak self] isVisible in
                guard let self = self else { return }
                self.navigationItem.leftBarButtonItem = isVisible ? self.clearBarButtonItem : nil
            })
            .disposed(by: rx.disposeBag)
    }

    // MARK: - 布局与通知

    private func setupTableView() {
        plainTabView.register(FYConversationCell.self, forCellReuseIdentifier: kSessionsCellReuseIdentifier)
        view.addSubview(plainTabView)
        plainTabView.snp.makeConstraints { (make) in
            make.top.equalTo(self.view.safeAreaLayoutGuide.snp.top)
            make.left.right.equalTo(self.view)
            make.bottom.equalTo(self.view.safeAreaLayoutGuide.snp.bottom)
        }
    }

    private func registerSessionNoti() {
        NotificationCenter.default.addObserver(self, selector: #selector(handleRefreshNotification), name: .kNeedRefreshSesstionList, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleRefreshNotification), name: .kNeedRefreshChatInfoList, object: nil)
    }

    @objc private func handleRefreshNotification() {
        refreshRelay.accept(())
    }

    @objc func showPopMenu() {
        let popView = FYNavPopuListMenu(dataSource: menuList)
        popView.delegate = self
        popView.show()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

// MARK: - FYPopListMenuDelegate

extension FYSesstionListViewController: FYPopListMenuDelegate {

    func menu(_ model: FYCellDataConfig, didSelectRowAt index: Int) {
        if index == 0 || index == 2 {
            UIViewController.currentViewController()?.tabBarController?.selectedIndex = 2
        } else if index == 1 {
            UIViewController.currentViewController()?.tabBarController?.selectedIndex = 1
        } else {
            let scanVC = ScanQRCodeViewController()
            navigationController?.pushViewController(scanVC)
        }
    }
}

// MARK: - UITableViewDataSource && Delegate

extension FYSesstionListViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return dataSource.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: kSessionsCellReuseIdentifier
        ) as? FYConversationCell else {
            return UITableViewCell()
        }
        if let model = dataSource[safe: indexPath.row] {
            cell.model = model
            cell.avatarOnClick = { [weak self] in
                self?.pushChatInfo(model)
            }
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard let model = dataSource[safe: indexPath.row], let chatId = model.chatId else { return }
        let user = FYDBQueryHelper.shared.qureyFromChatId(chatId)
        guard user.uid != nil else { return }

        let chatVC = FYChatBaseViewController(chatModel: user)
        navigationController?.pushViewController(chatVC, animated: true)

        // 清空当前会话角标
        clearBadgeRelay.accept(chatId)
    }

    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            handleDeleteSesstionAtRow(indexPath.row)
        }
    }

    func tableView(_ tableView: UITableView, titleForDeleteConfirmationButtonForRowAt indexPath: IndexPath) -> String? {
        return "删除".rLocalized()
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 82
    }

    /// 删除会话记录
    private func handleDeleteSesstionAtRow(_ row: Int) {
        guard let model = dataSource[safe: row], let chatId = model.chatId else { return }
        deleteChatRelay.accept(chatId)
    }

    private func pushChatInfo(_ model: FYMessageItem) {
        guard let chatId = model.chatId else { return }
        let userModel = FYDBQueryHelper.shared.qureyFromChatId(chatId)
        guard userModel.uid != nil else { return }
        let infoVC = FYContactsInfoViewController()
        infoVC.chatModel = userModel
        navigationController?.pushViewController(infoVC)
    }
}
