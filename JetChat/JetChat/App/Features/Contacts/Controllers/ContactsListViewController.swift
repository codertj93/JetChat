//
//  ContactsListViewController.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/8/18.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

private let kContactsCellReuseIdentifier = "kContactsCellReuseIdentifier"

/// 好友列表控制器。
/// 遵循大厂 MVVM 响应式架构设计，使用 `ContactListViewModel` 管理数据流与增删逻辑。
class ContactsListViewController: BaseViewController {

    // MARK: - 业务模型与 ViewModel

    var dataSource: [MessageChatModel] = []
    private let viewModel = ContactListViewModel()

    // MARK: - 响应式触发事件

    private let refreshRelay = PublishRelay<Void>()
    private let addContactRelay = PublishRelay<Void>()
    private let deleteAllRelay = PublishRelay<Void>()

    // MARK: - UI 控件

    private lazy var deleteButton: UIButton = {
        let button = UIButton(type: .custom)
        button.setTitle(AppStrings.contactsDeleteAll, for: .normal)
        button.theme.titleColor(from: themed { $0.mainTextColor11 }, for: .normal)
        button.titleLabel?.font = .PingFangRegular(16)
        button.sizeToFit()
        button.rxTapClosure { [weak self] in
            self?.showDeleteAlert()
        }
        return button
    }()

    private lazy var deleteBarButtonItem = UIBarButtonItem(customView: deleteButton)

    // MARK: - 生命周期

    override func viewDidLoad() {
        super.viewDidLoad()
        registerUsersNoti()
        refreshRelay.accept(())
    }

    override func setupLanguage() {
        super.setupLanguage()
        navigationItem.title = AppStrings.tabContacts
        deleteButton.setTitle(AppStrings.contactsDeleteAll, for: .normal)
        navigationItem.rightBarButtonItem?.title = AppStrings.contactsAddFriend
        refreshRelay.accept(())
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshRelay.accept(())
    }

    override func makeUI() {
        super.makeUI()

        let rightBarButtonItem = UIBarButtonItem(
            title: AppStrings.contactsAddFriend,
            style: .plain,
            target: self,
            action: #selector(addUserData)
        )
        navigationItem.rightBarButtonItem = rightBarButtonItem

        plainTabView.register(ContactCell.self, forCellReuseIdentifier: kContactsCellReuseIdentifier)
        plainTabView.delegate = self
        plainTabView.dataSource = self
        view.addSubview(plainTabView)
        plainTabView.snp.makeConstraints { (make) in
            make.top.equalTo(self.view.safeAreaLayoutGuide.snp.top)
            make.left.right.equalTo(self.view)
            make.bottom.equalTo(self.view.safeAreaLayoutGuide.snp.bottom)
        }
    }

    // MARK: - 响应式绑定

    override func bindViewModel() {
        let input = ContactListViewModel.Input(
            refreshTrigger: refreshRelay.asObservable(),
            addContactTrigger: addContactRelay.asObservable(),
            deleteAllContactsTrigger: deleteAllRelay.asObservable()
        )

        let output = viewModel.transform(input: input)

        // 绑定联系人列表数据
        output.contacts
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

        // 绑定添加成功滚动
        output.contactAdded
            .emit(onNext: { [weak self] _ in
                self?.scrollToBottom()
            })
            .disposed(by: rx.disposeBag)
    }

    // MARK: - 通知管理

    private func registerUsersNoti() {
        NotificationCenter.default.addObserver(self, selector: #selector(handleRefreshNotification), name: .needRefreshSessionList, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleRefreshNotification), name: .needRefreshChatInfoList, object: nil)
    }

    @objc private func handleRefreshNotification() {
        refreshRelay.accept(())
    }

    // MARK: - 交互事件

    @objc private func showDeleteAlert() {
        UIAlertController.customAlert(
            title: AppStrings.contactsDeleteAllAlertTitle,
            message: AppStrings.groupDeleteAllAlertMessage,
            confirm: AppStrings.commonConfirm,
            cancel: AppStrings.commonCancel,
            vc: self,
            confirmBlock: { [weak self] in
                self?.deleteAllRelay.accept(())
            },
            cancelBlock: {}
        )
    }

    @objc private func addUserData() {
        addContactRelay.accept(())
    }

    /// 滚到底部
    private func scrollToBottom(_ animated: Bool = true) {
        if dataSource.count >= 1 {
            plainTabView.scrollToRow(at: IndexPath(row: dataSource.count - 1, section: 0), at: .bottom, animated: animated)
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

// MARK: - UITableViewDataSource && Delegate

extension ContactsListViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return dataSource.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: kContactsCellReuseIdentifier
        ) as? ContactCell else {
            return UITableViewCell()
        }
        if let model = dataSource[safe: indexPath.row] {
            cell.model = model
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if let model = dataSource[safe: indexPath.row] {
            let chatVC = ChatViewController(chatModel: model)
            navigationController?.pushViewController(chatVC, animated: true)
        }
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 70
    }
}
