//
//  FYEditChatInfoViewController.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2019/11/30.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

/// 修改备注名称控制器。
/// 遵循 RxSwift + MVVM 架构规范，使用 `FYEditChatInfoViewModel` 管理输入状态与保存流程。
class FYEditChatInfoViewController: FYBaseViewController {

    // MARK: - 业务模型与 ViewModel

    var chatModel: FYMessageChatModel? {
        didSet {
            chatModelRelay.accept(chatModel)
        }
    }

    private let chatModelRelay = BehaviorRelay<FYMessageChatModel?>(value: nil)
    private let saveRelay = PublishRelay<Void>()
    private let viewModel = FYEditChatInfoViewModel()

    // MARK: - UI 控件

    private lazy var saveButton: UIButton = {
        let button = UIButton(type: .custom)
        button.setTitle("保存".rLocalized(), for: .normal)
        button.theme.titleColor(from: themed { $0.FYColor_Main_TextColor_V11 }, for: .normal)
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
        textField.placeholder = "备注名称不超过12个字".rLocalized()
        textField.theme.textColor = themed { $0.FYColor_Main_TextColor_V1 }
        textField.leftView = leftView
        textField.delegate = self
        textField.leftViewMode = .always
        textField.theme.placeholderColor = themed { $0.FYColor_Placeholder_Color_V1 }
        textField.clearButtonMode = .whileEditing
        textField.font = .PingFangRegular(15)
        textField.cornerRadius = 5
        textField.layer.theme.borderColor = themed { $0.FYColor_BorderColor_V1.cgColor }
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
        navigationItem.title = "修改备注名称".rLocalized()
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
        let input = FYEditChatInfoViewModel.Input(
            chatModel: chatModelRelay.asObservable(),
            textInput: myTextField.rx.text.orEmpty.asObservable(),
            saveTrigger: saveRelay.asObservable()
        )

        let output = viewModel.transform(input: input)

        // 初始文本绑定
        output.initialText
            .drive(myTextField.rx.text)
            .disposed(by: rx.disposeBag)

        // 保存按钮可见性与可用性绑定
        output.isSaveEnabled
            .map { !$0 }
            .drive(saveButton.rx.isHidden)
            .disposed(by: rx.disposeBag)

        // 保存成功响应
        output.saveSuccess
            .emit(onNext: { [weak self] in
                guard let self = self else { return }
                self.myTextField.resignFirstResponder()
                MBHUD.showStatus("正在保存...".rLocalized())
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                    MBHUD.hide()
                    self?.navigationController?.popToRootViewController(animated: true)
                }
            })
            .disposed(by: rx.disposeBag)
    }
}

// MARK: - UITextFieldDelegate

extension FYEditChatInfoViewController: UITextFieldDelegate {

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
