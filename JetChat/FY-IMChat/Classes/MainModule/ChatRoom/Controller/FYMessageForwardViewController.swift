//
//  FYMessageForwardViewController.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2019/12/28.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

enum ForwardStyle {
    case friend
    case grouped
}

/// 消息转发控制器。
/// 遵循 RxSwift + MVVM 架构规范，使用 `FYMessageForwardViewModel` 管理目标选择与消息转发逻辑。
class FYMessageForwardViewController: FYBaseViewController {

    // MARK: - 业务模型与 ViewModel

    public var forwardStyle = ForwardStyle.friend
    public var messageItem: FYMessageItem?

    private let forwardStyleRelay = BehaviorRelay<ForwardStyle>(value: .friend)
    private let selectTargetRelay = PublishRelay<FYMessageChatModel>()
    private let sendForwardRelay = PublishRelay<FYMessageItem?>()
    private let viewModel = FYMessageForwardViewModel()

    private var dataSource: [FYMessageChatModel] = []
    private var selectedModel: FYMessageChatModel?

    // MARK: - UI 控件

    private lazy var forwardBtn: UIButton = {
        let button = UIButton(type: .custom)
        button.setTitle("发送".rLocalized(), for: .normal)
        button.setTitleColor(.colorWithHexStr("FFFFFF"), for: .normal)
        button.sizeToFit()
        button.isHidden = true
        button.rxTapClosure { [weak self] in
            guard let self = self else { return }
            MBHUD.showStatus("正在发送...".rLocalized())
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
                guard let self = self else { return }
                self.sendForwardRelay.accept(self.messageItem)
            }
        }
        return button
    }()

    // MARK: - 生命周期

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = "消息转发".rLocalized()
        forwardStyleRelay.accept(forwardStyle)
    }

    override func makeUI() {
        super.makeUI()

        let rightBarButtonItem = UIBarButtonItem(customView: self.forwardBtn)
        navigationItem.rightBarButtonItem = rightBarButtonItem

        plainTabView.register(cellWithClass: FYContactsTableViewCell.self)
        view.addSubview(plainTabView)
        plainTabView.snp.makeConstraints { (make) in
            make.top.equalTo(self.view.safeAreaLayoutGuide.snp.top)
            make.left.right.equalTo(self.view)
            make.bottom.equalTo(self.view.safeAreaLayoutGuide.snp.bottom)
        }
    }

    // MARK: - 响应式绑定

    override func bindViewModel() {
        let input = FYMessageForwardViewModel.Input(
            forwardStyle: forwardStyleRelay.asObservable(),
            selectTarget: selectTargetRelay.asObservable(),
            sendForwardTrigger: sendForwardRelay.asObservable()
        )

        let output = viewModel.transform(input: input)

        // 绑定目标联系人/群组列表
        output.targets
            .drive(onNext: { [weak self] list in
                guard let self = self else { return }
                self.dataSource = list
                self.plainTabView.reloadData()
            })
            .disposed(by: rx.disposeBag)

        // 绑定发送按钮显示状态
        output.isSendButtonVisible
            .map { !$0 }
            .drive(forwardBtn.rx.isHidden)
            .disposed(by: rx.disposeBag)

        // 绑定转发成功后导航返回
        output.forwardSuccess
            .emit(onNext: { [weak self] in
                MBHUD.hide()
                self?.navigationController?.popViewController(animated: true)
            })
            .disposed(by: rx.disposeBag)
    }
}

// MARK: - UITableViewDataSource && Delegate

extension FYMessageForwardViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return dataSource.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withClass: FYContactsTableViewCell.self)
        if let model = dataSource[safe: indexPath.row] {
            cell.model = model
            cell.accessoryType = (selectedModel == model) ? .checkmark : .none
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if let model = dataSource[safe: indexPath.row] {
            selectedModel = model
            plainTabView.reloadData()
            selectTargetRelay.accept(model)
        }
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 70
    }
}
