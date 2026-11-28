//
//  EditChatInfoViewController.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/11/30.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

/// 修改备注名称控制器。
/// 遵循 RxSwift + MVVM 架构规范，使用 `EditRemarkViewModel` 管理输入状态与保存流程。
class EditRemarkViewController: BaseViewController {

    // MARK: - 业务模型与 ViewModel

    var chatModel: MessageChatModel? {
        didSet {
            chatModelRelay.accept(chatModel)
        }
    }

    private let chatModelRelay = BehaviorRelay<MessageChatModel?>(value: nil)
    private let saveRelay = PublishRelay<Void>()
    private let viewModel = EditRemarkViewModel()

    // MARK: - UI 控件

    private lazy var saveButton: UIButton = {
        let button = UIButton(type: .custom)
        button.setTitle(AppStrings.commonSave, for: .normal)
        button.theme.titleColor(from: themed { $0.mainTextColor11 }, for: .normal)
        button.setTitleColor(UIColor.systemGray.withAlphaComponent(0.6), for: .disabled)
        button.titleLabel?.font = .PingFangRegular(16)
        button.sizeToFit()
        button.rxTapClosure { [weak self] in
            self?.saveRelay.accept(())
        }
        return button
    }()

    private lazy var myTextField: UITextField = {
        let textField = UITextField()
        let leftView = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 40))
        textField.placeholder = AppStrings.contactsRemarkLimit
        textField.theme.textColor = themed { $0.mainTextColor1 }
        textField.leftView = leftView
        textField.delegate = self
        textField.leftViewMode = .always
        textField.theme.placeholderColor = themed { $0.placeholderColor1 }
        textField.clearButtonMode = .whileEditing
        textField.font = .PingFangRegular(15)
        textField.cornerRadius = 5
        textField.layer.theme.borderColor = themed { $0.borderColor1.cgColor }
        textField.borderWidth = 1
        return textField
    }()

    // MARK: - 生命周期

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        myTextField.becomeFirstResponder()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = AppStrings.contactsEditRemarkTitle
    }

    override func makeUI() {
        super.makeUI()

        let rightBarButtonItem = UIBarButtonItem(customView: saveButton)
        navigationItem.rightBarButtonItem = rightBarButtonItem

        view.addSubview(myTextField)
        myTextField.snp.makeConstraints { (make) in
            make.top.equalToSuperview().offset(kSafeAreaTop + 50)
            make.left.equalToSuperview().offset(15)
            make.right.equalToSuperview().offset(-15)
            make.height.equalTo(40)
        }
    }

    // MARK: - 响应式绑定

    override func bindViewModel() {
        let input = EditRemarkViewModel.Input(
            chatModel: chatModelRelay.asObservable(),
            textInput: myTextField.rx.text.orEmpty.asObservable(),
            saveTrigger: saveRelay.asObservable()
        )

        let output = viewModel.transform(input: input)

        // 初始文本绑定
        output.initialText
            .drive(myTextField.rx.text)
            .disposed(by: rx.disposeBag)

        // 保存按钮可用性绑定（不可点击时保持可见并呈现置灰状态，不隐藏文本）
        output.isSaveEnabled
            .drive(onNext: { [weak self] isEnabled in
                guard let self = self else { return }
                self.saveButton.isEnabled = isEnabled
                self.saveButton.alpha = isEnabled ? 1.0 : 0.4
            })
            .disposed(by: rx.disposeBag)

        // 保存成功响应
        output.saveSuccess
            .emit(onNext: { [weak self] in
                guard let self = self else { return }
                self.myTextField.resignFirstResponder()
                MBConfiguredHUD.showStatus(AppStrings.commonSaving)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                    MBConfiguredHUD.hide()
                    self?.navigationController?.popToRootViewController(animated: true)
                }
            })
            .disposed(by: rx.disposeBag)
    }
}

// MARK: - UITextFieldDelegate

extension EditRemarkViewController: UITextFieldDelegate {

    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        if string.isEmpty {
            return true
        }
        let currentText = textField.text ?? ""
        guard let stringRange = Range(range, in: currentText) else {
            return false
        }
        let updatedText = currentText.replacingCharacters(in: stringRange, with: string)
        return updatedText.count <= 12
    }
}
