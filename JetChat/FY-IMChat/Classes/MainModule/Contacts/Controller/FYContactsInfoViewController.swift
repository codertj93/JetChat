//
//  FYContactsInfoViewController.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2019/11/30.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

/// 个人/联系人信息详情控制器。
/// 遵循 RxSwift + MVVM 架构规范，使用 `FYContactsInfoViewModel` 管理业务数据与事件驱动。
class FYContactsInfoViewController: FYBaseViewController {

    // MARK: - 业务模型与 ViewModel

    var chatModel: FYMessageChatModel? {
        didSet {
            chatModelRelay.accept(chatModel)
        }
    }

    private let chatModelRelay = BehaviorRelay<FYMessageChatModel?>(value: nil)
    private let sendMessageRelay = PublishRelay<Void>()
    private let remarkRelay = PublishRelay<Void>()
    private let viewModel = FYContactsInfoViewModel()

    private var dataSource: [String] = []

    // MARK: - UI 控件

    private lazy var headerView: FYContactsInfoView = {
        let view = FYContactsInfoView()
        view.theme.backgroundColor = themed { $0.FYColor_BackgroundColor_V5 }
        view.frame = CGRect(x: 0, y: 0, width: kScreenW, height: 100)
        return view
    }()

    private lazy var footerView: UIView = {
        let view = UIView(frame: CGRect(x: 0, y: 0, width: kScreenW, height: 100))
        view.theme.backgroundColor = themed { $0.FYColor_BackgroundColor_V5 }
        view.addSubview(sendButton)
        sendButton.snp.makeConstraints { (make) in
            make.left.equalToSuperview().offset(30)
            make.right.equalToSuperview().offset(-30)
            make.centerY.equalToSuperview()
            make.height.equalTo(44)
        }
        return view
    }()

    private lazy var sendButton: UIButton = {
        let button = UIButton(type: .custom)
        button.setTitle("发消息".rLocalized(), for: .normal)
        button.backgroundColor = .appThemeHexColor()
        button.radius = 7
        button.rxTapClosure { [weak self] in
            self?.sendMessageRelay.accept(())
        }
        return button
    }()

    // MARK: - 生命周期

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = "个人信息".rLocalized()
        view.theme.backgroundColor = themed { $0.FYColor_BackgroundColor_V10 }
    }

    override func makeUI() {
        super.makeUI()

        plainTabView.rowHeight = 50
        plainTabView.tableHeaderView = headerView
        plainTabView.tableFooterView = footerView

        view.addSubview(plainTabView)
        plainTabView.snp.makeConstraints { (make) in
            make.top.equalTo(self.view.safeAreaLayoutGuide.snp.top)
            make.left.right.equalTo(self.view)
            make.bottom.equalTo(self.view.safeAreaLayoutGuide.snp.bottom)
        }
    }

    // MARK: - 响应式绑定

    override func bindViewModel() {
        let input = FYContactsInfoViewModel.Input(
            chatModel: chatModelRelay.asObservable(),
            sendMessageTrigger: sendMessageRelay.asObservable(),
            remarkTrigger: remarkRelay.asObservable()
        )

        let output = viewModel.transform(input: input)

        // 绑定头部视图数据
        output.chatModel
            .drive(onNext: { [weak self] model in
                guard let self = self, let model = model else { return }
                self.headerView.chatModel = model
            })
            .disposed(by: rx.disposeBag)

        // 绑定菜单选项列表
        output.menuItems
            .drive(onNext: { [weak self] items in
                guard let self = self else { return }
                self.dataSource = items
                self.plainTabView.reloadData()
            })
            .disposed(by: rx.disposeBag)

        // 绑定发消息导航信号
        output.navigateToChat
            .emit(onNext: { [weak self] model in
                let chatVC = FYChatBaseViewController(chatModel: model)
                self?.navigationController?.pushViewController(chatVC, animated: true)
            })
            .disposed(by: rx.disposeBag)

        // 绑定修改备注名导航信号
        output.navigateToEditRemark
            .emit(onNext: { [weak self] model in
                let editVC = FYEditChatInfoViewController()
                editVC.chatModel = model
                self?.navigationController?.pushViewController(editVC, animated: true)
            })
            .disposed(by: rx.disposeBag)
    }
}

// MARK: - UITableViewDataSource && Delegate

extension FYContactsInfoViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return dataSource.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        var cell = tableView.dequeueReusableCell(withIdentifier: "cell")
        if cell == nil {
            cell = UITableViewCell(style: .value1, reuseIdentifier: "cell")
        }

        cell?.textLabel?.text = dataSource[safe: indexPath.row]
        cell?.textLabel?.font = .PingFangRegular(15)
        cell?.textLabel?.theme.textColor = themed { $0.FYColor_Main_TextColor_V1 }
        cell?.theme.backgroundColor = themed { $0.FYColor_BackgroundColor_V5 }
        cell?.accessoryType = .disclosureIndicator

        return cell!
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        remarkRelay.accept(())
    }
}
