//
//  FYChatRoomListViewController.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2019/8/18.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

fileprivate let kGroupedChatCellIdentifier = "kGroupedChatCellIdentifier"

/// 群聊列表控制器。
/// 遵循大厂 MVVM 响应式架构设计，使用 `FYChatRoomListViewModel` 管理群组列表流与增删逻辑。
class FYChatRoomListViewController: FYBaseViewController {

    // MARK: - 业务模型与 ViewModel

    var dataSource: [FYMessageChatModel] = []
    private let viewModel = FYChatRoomListViewModel()

    // MARK: - 响应式触发事件

    private let refreshRelay = PublishRelay<Void>()
    private let addGroupRelay = PublishRelay<Void>()
    private let deleteAllRelay = PublishRelay<Void>()

    // MARK: - UI 控件

    private lazy var deleteButton: UIButton = {
        let button = UIButton(type: .custom)
        button.setTitle("删除所有群组".rLocalized(), for: .normal)
        button.theme.titleColor(from: themed { $0.FYColor_Main_TextColor_V11 }, for: .normal)
        button.titleLabel?.font = .PingFangRegular(16)
        button.sizeToFit()
        button.rxTapClosure { [weak self] in
            self?.showClearAlert()
        }
        return button
    }()

    private lazy var deleteBarButtonItem = UIBarButtonItem(customView: deleteButton)

    // MARK: - 生命周期

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = "群聊".rLocalized()

        registerGroupNoti()
        refreshRelay.accept(())
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshRelay.accept(())
    }

    override func makeUI() {
        super.makeUI()

        let rightBarButtonItem = UIBarButtonItem(
            title: "加入群".rLocalized(),
            style: .plain,
            target: self,
            action: #selector(addGroupData)
        )
        navigationItem.rightBarButtonItem = rightBarButtonItem

        plainTabView.register(FYContactsTableViewCell.self, forCellReuseIdentifier: kGroupedChatCellIdentifier)
        view.addSubview(plainTabView)
        plainTabView.snp.makeConstraints { (make) in
            make.top.equalTo(self.view.safeAreaLayoutGuide.snp.top)
            make.left.right.equalTo(self.view)
            make.bottom.equalTo(self.view.safeAreaLayoutGuide.snp.bottom)
        }
    }

    // MARK: - 响应式绑定

    override func bindViewModel() {
        let input = FYChatRoomListViewModel.Input(
            refreshTrigger: refreshRelay.asObservable(),
            addGroupTrigger: addGroupRelay.asObservable(),
            deleteAllGroupsTrigger: deleteAllRelay.asObservable()
        )

        let output = viewModel.transform(input: input)

        // 绑定群组列表数据
        output.groups
            .drive(onNext: { [weak self] list in
                guard let self = self else { return }
                self.dataSource = list
                self.plainTabView.reloadData()
            })
            .disposed(by: rx.disposeBag)

        // 绑定删除按钮显示状态
        output.isDeleteButtonVisible
            .drive(onNext: { [weak self] isVisible in
                guard let self = self else { return }
                self.navigationItem.leftBarButtonItem = isVisible ? self.deleteBarButtonItem : nil
            })
            .disposed(by: rx.disposeBag)

        // 绑定群组新增成功滚动
        output.groupAdded
            .emit(onNext: { [weak self] _ in
                self?.scrollToBottom()
            })
            .disposed(by: rx.disposeBag)
    }

    // MARK: - 通知管理

    private func registerGroupNoti() {
        NotificationCenter.default.addObserver(self, selector: #selector(handleRefreshNotification), name: .kNeedRefreshChatInfoList, object: nil)
    }

    @objc private func handleRefreshNotification() {
        refreshRelay.accept(())
    }

    // MARK: - 交互事件

    @objc private func showClearAlert() {
        EasyAlertView.customAlert(
            title: "确定删除全部群组吗？".rLocalized(),
            message: "删除后，会话记录也将清除".rLocalized(),
            confirm: "确定".rLocalized(),
            cancel: "取消".rLocalized(),
            vc: self,
            confirmBlock: { [weak self] in
                self?.deleteAllRelay.accept(())
            },
            cancelBlock: {}
        )
    }

    @objc private func addGroupData() {
        addGroupRelay.accept(())
    }

    /// 滚到底部
    private func scrollToBottom(_ animated: Bool = true) {
        plainTabView.scrollToLast(at: .bottom, animated: animated)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

// MARK: - UITableViewDataSource && Delegate

extension FYChatRoomListViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return dataSource.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: kGroupedChatCellIdentifier
        ) as? FYContactsTableViewCell else {
            return UITableViewCell()
        }
        if let model = dataSource[safe: indexPath.row] {
            cell.model = model
            cell.didAvatarCallClosure = { [weak self] groupModel in
                guard let self = self, let uid = groupModel.uid else { return }
                let userModel = FYDBQueryHelper.shared.qureyFromChatId(uid)
                let infoVC = FYContactsInfoViewController()
                infoVC.chatModel = userModel
                self.navigationController?.pushViewController(infoVC)
            }
        }
        return cell
    }

    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            EasyAlertView.customAlert(
                title: "确定退出当前群组吗？".rLocalized(),
                message: "",
                confirm: "确定".rLocalized(),
                cancel: "取消".rLocalized(),
                vc: self,
                confirmBlock: { [weak self] in
                    guard let self = self, let model = self.dataSource[safe: indexPath.row] else { return }
                    self.dataSource.remove(at: indexPath.row)
                    self.plainTabView.deleteRows(at: [indexPath], with: .left)
                    if let uid = model.uid {
                        FYDBQueryHelper.shared.deleteFromChatWithId(uid)
                        FYDBQueryHelper.shared.deleteFromMesssageWithId(uid)
                        NotificationCenter.default.post(name: .kNeedRefreshSesstionList, object: nil)
                    }
                    self.refreshRelay.accept(())
                },
                cancelBlock: {}
            )
        }
    }

    func tableView(_ tableView: UITableView, titleForDeleteConfirmationButtonForRowAt indexPath: IndexPath) -> String? {
        return "删除".rLocalized()
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard let model = dataSource[safe: indexPath.row], let uid = model.uid else { return }
        let chatModel = FYDBQueryHelper.shared.qureyFromChatId(uid)
        guard chatModel.uid != nil else { return }
        let chatVC = FYChatBaseViewController(chatModel: chatModel)
        navigationController?.pushViewController(chatVC, animated: true)

        // 清除角标
        if (chatModel.unReadCount ?? 0) > 0 {
            chatModel.unReadCount = 0
            FYDBQueryHelper.shared.updateFromChatModel(chatModel, uid: uid)
            NotificationCenter.default.post(name: .kNeedRefreshSesstionList, object: nil)
        }
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 82
    }
}
