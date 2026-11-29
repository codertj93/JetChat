//
//  ThemeSelectionViewController.swift
//  JetChat
//
//  Created by Jett on 2022/4/30.
//  Copyright © 2022 Jett. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

/// 主题模式选择控制器。
/// 遵循 RxSwift + MVVM 架构规范，由 ThemeSelectionViewModel 驱动主题选中状态与持久化。
class ThemeSelectionViewController: BaseViewController {

    // MARK: - ViewModel & Triggers

    private let viewModel = ThemeSelectionViewModel()

    private let initialTrigger = PublishSubject<Void>()
    private let selectModeTrigger = PublishSubject<AppThemeMode>()

    // MARK: - Subviews

    private var systemThemeView: FastGridListView!
    private var lightThemeView: FastGridListView!
    private var darkThemeView: FastGridListView!

    // MARK: - Life Cycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.theme.backgroundColor = themed { $0.backgroundColor10 }
        initialTrigger.onNext(())
    }

    override func setupLanguage() {
        super.setupLanguage()
        navigationItem.title = AppStrings.settingsThemeTitle
        systemThemeView?.titleLabel.text = AppStrings.settingsThemeSystem
        systemThemeView?.contentLabel.text = AppStrings.settingsThemeSystemDesc
        lightThemeView?.titleLabel.text = AppStrings.settingsThemeLight
        darkThemeView?.titleLabel.text = AppStrings.settingsThemeDark
    }

    override func makeUI() {
        super.makeUI()

        let systemHeight: CGFloat = 50

        systemThemeView = FastGridListView().config { [weak self] view in
            view.isHiddenArrow(isHidden: true)
                .title(text: AppStrings.settingsThemeSystem)
                .content(text: AppStrings.settingsThemeSystemDesc)
                .contentState(state: .normal)
                .clickClosure({
                    self?.selectModeTrigger.onNext(.system)
                }).last(isLine: true)
        }
        .adhere(toSuperView: self.view)
        .layout(snapKitMaker: { make in
            make.top.equalTo(self.view.safeAreaLayoutGuide.snp.top)
            make.left.right.equalTo(self.view)
            make.height.equalTo(systemHeight)
        })

        lightThemeView = FastGridListView().config { [weak self] view in
            view.isHiddenArrow(isHidden: true)
                .title(text: AppStrings.settingsThemeLight)
                .contentState(state: .highlight)
                .clickClosure({
                    self?.selectModeTrigger.onNext(.light)
                }).last(isLine: true)
        }
        .adhere(toSuperView: self.view)
        .layout(snapKitMaker: { make in
            make.top.equalTo(systemThemeView.snp.bottom)
            make.left.right.equalTo(self.view)
            make.height.equalTo(50)
        })

        darkThemeView = FastGridListView().config { [weak self] view in
            view.isHiddenArrow(isHidden: true)
                .title(text: AppStrings.settingsThemeDark)
                .contentState(state: .normal)
                .clickClosure({
                    self?.selectModeTrigger.onNext(.dark)
                }).last(isLine: false)
        }
        .adhere(toSuperView: self.view)
        .layout(snapKitMaker: { make in
            make.top.equalTo(lightThemeView.snp.bottom)
            make.left.right.equalTo(self.view)
            make.height.equalTo(lightThemeView)
        })

        systemThemeView.rightImageView.image = R.image.ic_list_selection()
        lightThemeView.rightImageView.image = R.image.ic_list_selection()
        darkThemeView.rightImageView.image = R.image.ic_list_selection()
    }

    override func bindViewModel() {
        super.bindViewModel()

        let input = ThemeSelectionViewModel.Input(
            initialTrigger: initialTrigger.asObservable(),
            selectModeTrigger: selectModeTrigger.asObservable()
        )
        let output = viewModel.transform(input: input)

        output.currentMode
            .drive(onNext: { [weak self] mode in
                self?.updateSelection(mode: mode)
            })
            .disposed(by: rx.disposeBag)
    }

    private func updateSelection(mode: AppThemeMode) {
        systemThemeView?.isHiddenArrow(isHidden: mode != .system)
        lightThemeView?.isHiddenArrow(isHidden: mode != .light)
        darkThemeView?.isHiddenArrow(isHidden: mode != .dark)
    }
}
