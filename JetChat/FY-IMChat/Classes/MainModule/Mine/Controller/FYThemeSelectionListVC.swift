//
//  FYThemeSelectionListVC.swift
//  FY-JetChat
//
//  Created by Jett on 2022/4/30.
//  Copyright © 2022 Jett. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

/// 主题模式选择控制器。
/// 遵循 RxSwift + MVVM 架构规范，由 FYThemeSelectionViewModel 驱动主题选中状态与持久化。
class FYThemeSelectionListVC: FYBaseViewController {

    // MARK: - ViewModel & Triggers

    private let viewModel = FYThemeSelectionViewModel()

    private let initialTrigger = PublishSubject<Void>()
    private let selectModeTrigger = PublishSubject<FYThemeMode>()

    // MARK: - Subviews

    private var systemThemeView: FYFastGridListView!
    private var lightThemeView: FYFastGridListView!
    private var drakThemeView: FYFastGridListView!

    // MARK: - Life Cycle

    override func viewDidLoad() {
        super.viewDidLoad()
        self.navigationItem.title = "主题模式".rLocalized()
        view.theme.backgroundColor = themed { $0.FYColor_BackgroundColor_V10 }
        initialTrigger.onNext(())
    }

    override func makeUI() {
        super.makeUI()

        let systemHeight: CGFloat = 50

        systemThemeView = FYFastGridListView().config { [weak self] view in
            view.isHiddenArrow(isHidden: true)
                .title(text: "跟随系统".rLocalized())
                .content(text: "选取后，将跟随系统设定模式".rLocalized())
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

        lightThemeView = FYFastGridListView().config { [weak self] view in
            view.isHiddenArrow(isHidden: true)
                .title(text: "白天模式".rLocalized())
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

        drakThemeView = FYFastGridListView().config { [weak self] view in
            view.isHiddenArrow(isHidden: true)
                .title(text: "黑夜模式".rLocalized())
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
        drakThemeView.rightImageView.image = R.image.ic_list_selection()
    }

    override func bindViewModel() {
        super.bindViewModel()

        let input = FYThemeSelectionViewModel.Input(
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

    private func updateSelection(mode: FYThemeMode) {
        systemThemeView?.isHiddenArrow(isHidden: mode != .system)
        lightThemeView?.isHiddenArrow(isHidden: mode != .light)
        drakThemeView?.isHiddenArrow(isHidden: mode != .dark)
    }
}
