//
//  MessageForwardViewController.swift
//  JetChat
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
/// 遵循 RxSwift + MVVM 架构规范，使用 `MessageForwardViewModel` 管理目标选择与消息转发逻辑。
class MessageForwardViewController: BaseViewController {

    // MARK: - 业务模型与 ViewModel

    public var forwardStyle = ForwardStyle.friend
    public var messageItem: MessageItem?

    private let forwardStyleRelay = BehaviorRelay<ForwardStyle>(value: .friend)
    private let selectTargetRelay = PublishRelay<MessageChatModel>()
    private let sendForwardRelay = PublishRelay<MessageItem?>()
    private let viewModel = MessageForwardViewModel()

    private var dataSource: [MessageChatModel] = []
    private var selectedModel: MessageChatModel?

    // MARK: - UI 控件

    private lazy var forwardBtn: UIButton = {
        let button = UIButton(type: .custom)
        button.setTitle(AppStrings.commonSend, for: .normal)
        button.setTitleColor(.colorWithHexStr("FFFFFF"), for: .normal)
        button.sizeToFit()
        button.isHidden = true
        button.rxTapClosure { [weak self] in
            guard let self = self else { return }
            MBConfiguredHUD.showStatus(AppStrings.commonSending)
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
        navigationItem.title = AppStrings.chatForwardTitle
        forwardStyleRelay.accept(forwardStyle)
    }

    override func makeUI() {
        super.makeUI()

        let rightBarButtonItem = UIBarButtonItem(customView: self.forwardBtn)
        navigationItem.rightBarButtonItem = rightBarButtonItem

        plainTabView.register(cellWithClass: ContactCell.self)
        view.addSubview(plainTabView)
        plainTabView.snp.makeConstraints { (make) in
            make.top.equalTo(self.view.safeAreaLayoutGuide.snp.top)
            make.left.right.equalTo(self.view)
            make.bottom.equalTo(self.view.safeAreaLayoutGuide.snp.bottom)
        }
    }

    // MARK: - 响应式绑定

    override func bindViewModel() {
        let input = MessageForwardViewModel.Input(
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
                MBConfiguredHUD.hide()
                self?.navigationController?.popViewController(animated: true)
            })
            .disposed(by: rx.disposeBag)
    }
}

// MARK: - UITableViewDataSource && Delegate

extension MessageForwardViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return dataSource.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withClass: ContactCell.self)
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
