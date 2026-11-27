//
//  FYMineViewController.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2019/8/18.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa
import SafariServices

/// “我”主页面控制器。
/// 遵循 RxSwift + MVVM 架构规范，统一通过 FYMineViewModel 管理菜单选项与导航跳转。
class FYMineViewController: FYBaseViewController {

    // MARK: - ViewModel & Triggers

    private let viewModel = FYMineViewModel()

    private let selectMomentsTrigger = PublishSubject<Void>()
    private let selectSettingsTrigger = PublishSubject<Void>()
    private let selectAuthorTrigger = PublishSubject<Void>()

    // MARK: - Life Cycle

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = "我".rLocalized()
        view.theme.backgroundColor = themed { $0.FYColor_BackgroundColor_V10 }
    }

    override func makeUI() {
        super.makeUI()

        let moments = FYFastGridListView().config { [weak self] view in
            view.isHiddenArrow(isHidden: false)
                .title(text: "朋友圈".rLocalized())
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

        let settings = FYFastGridListView().config { [weak self] view in
            view.isHiddenArrow(isHidden: false)
                .title(text: "设置".rLocalized())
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

        _ = FYFastGridListView().config { [weak self] view in
            view.isHiddenArrow(isHidden: false)
                .title(text: "作者github".rLocalized())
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

        let input = FYMineViewModel.Input(
            selectMomentsTrigger: selectMomentsTrigger.asObservable(),
            selectSettingsTrigger: selectSettingsTrigger.asObservable(),
            selectAuthorTrigger: selectAuthorTrigger.asObservable()
        )
        let output = viewModel.transform(input: input)

        output.navigateToMoments
            .emit(onNext: { [weak self] in
                let momentsVc = FYMomentsViewController()
                self?.navigationController?.pushViewController(momentsVc)
            })
            .disposed(by: rx.disposeBag)

        output.navigateToSettings
            .emit(onNext: { [weak self] in
                let settingVC = FYSettingViewController()
                self?.navigationController?.pushViewController(settingVC)
            })
            .disposed(by: rx.disposeBag)

        output.openAuthorURL
            .emit(onNext: { [weak self] url in
                let safariVC = SFSafariViewController(url: url)
                self?.present(safariVC, animated: true)
            })
            .disposed(by: rx.disposeBag)
    }
}
