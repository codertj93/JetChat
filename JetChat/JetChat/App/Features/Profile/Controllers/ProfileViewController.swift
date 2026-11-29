//
//  ProfileViewController.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/8/18.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa
import SafariServices

/// “我”主页面控制器。
/// 遵循 RxSwift + MVVM 架构规范，统一通过 ProfileViewModel 管理菜单选项与导航跳转。
class ProfileViewController: BaseViewController {

    // MARK: - ViewModel & Triggers

    private let viewModel = ProfileViewModel()

    private let selectMomentsTrigger = PublishSubject<Void>()
    private let selectSettingsTrigger = PublishSubject<Void>()
    private let selectAuthorTrigger = PublishSubject<Void>()

    private var momentsView: FastGridListView?
    private var settingsView: FastGridListView?
    private var authorView: FastGridListView?

    // MARK: - Life Cycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.theme.backgroundColor = themed { $0.backgroundColor10 }
    }

    override func setupLanguage() {
        super.setupLanguage()
        navigationItem.title = AppStrings.tabProfile
        momentsView?.titleLabel.text = AppStrings.momentsTitle
        settingsView?.titleLabel.text = AppStrings.settingsTitle
        authorView?.titleLabel.text = AppStrings.settingsAuthorGithub
    }

    override func makeUI() {
        super.makeUI()

        momentsView = FastGridListView().config { [weak self] view in
            view.isHiddenArrow(isHidden: false)
                .title(text: AppStrings.momentsTitle)
                .contentState(state: .normal)
                .clickClosure({
                    self?.selectMomentsTrigger.onNext(())
                }).last(isLine: true)
        }
        .adhere(toSuperView: self.view)
        .layout(snapKitMaker: { make in
            make.top.equalTo(self.view.safeAreaLayoutGuide.snp.top)
            make.left.right.equalTo(self.view)
            make.height.equalTo(50)
        })

        guard let moments = momentsView else { return }

        settingsView = FastGridListView().config { [weak self] view in
            view.isHiddenArrow(isHidden: false)
                .title(text: AppStrings.settingsTitle)
                .contentState(state: .normal)
                .clickClosure({
                    self?.selectSettingsTrigger.onNext(())
                }).last(isLine: false)
        }
        .adhere(toSuperView: self.view)
        .layout(snapKitMaker: { make in
            make.top.equalTo(moments.snp.bottom)
            make.left.right.equalTo(self.view)
            make.height.equalTo(moments)
        })

        guard let settings = settingsView else { return }

        authorView = FastGridListView().config { [weak self] view in
            view.isHiddenArrow(isHidden: false)
                .title(text: AppStrings.settingsAuthorGithub)
                .content(text: "Jett")
                .contentState(state: .normal)
                .clickClosure({
                    self?.selectAuthorTrigger.onNext(())
                }).last(isLine: false)
        }
        .adhere(toSuperView: self.view)
        .layout(snapKitMaker: { make in
            make.top.equalTo(settings.snp.bottom).offset(10)
            make.left.right.equalTo(self.view)
            make.height.equalTo(settings)
        })
    }

    override func bindViewModel() {
        super.bindViewModel()

        let input = ProfileViewModel.Input(
            selectMomentsTrigger: selectMomentsTrigger.asObservable(),
            selectSettingsTrigger: selectSettingsTrigger.asObservable(),
            selectAuthorTrigger: selectAuthorTrigger.asObservable()
        )
        let output = viewModel.transform(input: input)

        output.navigateToMoments
            .emit(onNext: { [weak self] in
                let momentsVc = MomentsViewController()
                self?.navigationController?.pushViewController(momentsVc)
            })
            .disposed(by: rx.disposeBag)

        output.navigateToSettings
            .emit(onNext: { [weak self] in
                let settingVC = SettingsViewController()
                self?.navigationController?.pushViewController(settingVC)
            })
            .disposed(by: rx.disposeBag)

        output.openAuthorURL
            .emit(onNext: { [weak self] (url: URL) in
                let safariVC = SFSafariViewController(url: url)
                self?.present(safariVC, animated: true)
            })
            .disposed(by: rx.disposeBag)
    }
}
