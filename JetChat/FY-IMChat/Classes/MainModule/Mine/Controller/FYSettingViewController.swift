//
//  FYSettingViewController.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2019/11/6.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

/// 设置中心控制器。
/// 遵循 RxSwift + MVVM 架构规范，由 FYSettingViewModel 驱动多语言、版本号、缓存清理及主题展示。
class FYSettingViewController: FYBaseViewController {

    // MARK: - ViewModel & Triggers

    private let viewModel = FYSettingViewModel()

    private let refreshTrigger = PublishSubject<Void>()
    private let clearCacheTrigger = PublishSubject<Void>()

    // MARK: - Subviews

    private var languageView: FYFastGridListView!
    private var versionView: FYFastGridListView!
    private var cachesView: FYFastGridListView!
    private var themeView: FYFastGridListView!

    // MARK: - Life Cycle

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshTrigger.onNext(())
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = "设置".rLocalized()
        view.theme.backgroundColor = themed { $0.FYColor_BackgroundColor_V10 }
    }

    override func makeUI() {
        super.makeUI()

        languageView = FYFastGridListView().config { [weak self] view in
            view.isHiddenArrow(isHidden: false)
                .title(text: "语言设置".rLocalized())
                .content(text: "")
                .contentState(state: .highlight)
                .clickClosure({
                    self?.showLanguageAction()
                }).last(isLine: true)
        }
        .adhere(toSuperView: self.view)
        .layout(snapKitMaker: { make in
            make.top.equalTo(self.view.safeAreaLayoutGuide.snp.top)
            make.left.right.equalTo(self.view)
            make.height.equalTo(50)
        })

        versionView = FYFastGridListView().config { view in
            view.isHiddenArrow(isHidden: false)
                .title(text: "版本".rLocalized())
                .content(text: "版本号:".rLocalized() + majorVersion)
                .contentState(state: .normal)
                .clickClosure({
                    MBHUD.showImageError("已是最新版本".rLocalized())
                }).last(isLine: true)
        }
        .adhere(toSuperView: self.view)
        .layout(snapKitMaker: { make in
            make.top.equalTo(languageView.snp.bottom)
            make.left.right.equalTo(self.view)
            make.height.equalTo(languageView)
        })

        cachesView = FYFastGridListView().config { [weak self] view in
            view.isHiddenArrow(isHidden: false)
                .title(text: "清除图片缓存".rLocalized())
                .content(text: "")
                .contentState(state: .normal)
                .clickClosure({
                    self?.beginClearCaches()
                }).last(isLine: true)
        }
        .adhere(toSuperView: self.view)
        .layout(snapKitMaker: { make in
            make.top.equalTo(versionView.snp.bottom)
            make.left.right.equalTo(self.view)
            make.height.equalTo(versionView)
        })

        themeView = FYFastGridListView().config { [weak self] view in
            view.isHiddenArrow(isHidden: false)
                .title(text: "主题模式".rLocalized())
                .content(text: "")
                .contentState(state: .normal)
                .clickClosure({
                    self?.themeSelection()
                }).last(isLine: false)
        }
        .adhere(toSuperView: self.view)
        .layout(snapKitMaker: { make in
            make.top.equalTo(cachesView.snp.bottom)
            make.left.right.equalTo(self.view)
            make.height.equalTo(cachesView)
        })
    }

    override func bindViewModel() {
        super.bindViewModel()

        let input = FYSettingViewModel.Input(
            refreshTrigger: refreshTrigger.asObservable(),
            clearCacheTrigger: clearCacheTrigger.asObservable()
        )
        let output = viewModel.transform(input: input)

        output.languageText
            .drive(onNext: { [weak self] text in
                self?.languageView?.contentLabel.text = text
            })
            .disposed(by: rx.disposeBag)

        output.versionText
            .drive(onNext: { [weak self] text in
                self?.versionView?.contentLabel.text = text
            })
            .disposed(by: rx.disposeBag)

        output.cacheSizeText
            .drive(onNext: { [weak self] text in
                self?.cachesView?.contentLabel.text = text
            })
            .disposed(by: rx.disposeBag)

        output.themeModeText
            .drive(onNext: { [weak self] text in
                self?.themeView?.contentLabel.text = text
            })
            .disposed(by: rx.disposeBag)

        output.clearCacheSuccess
            .emit(onNext: {
                MBHUD.hide()
                MBHUD.showSuccess("清除成功".rLocalized())
            })
            .disposed(by: rx.disposeBag)
    }

    // MARK: - Action

    private func showLanguageAction() {
        let titles = LanguageManager.manager.currentLanguages
        let actionSheet = FYActionSheet(isShowCancel: true, actionTitles: titles)
        self.present(actionSheet, animated: true)

        actionSheet.handler = { [weak self] index in
            if index == 0 {
                LanguageManager.manager.setCurrentLanguage(.kChinese)
            } else {
                LanguageManager.manager.setCurrentLanguage(.kEnglish)
            }
            self?.refreshTrigger.onNext(())
            self?.navigationController?.popViewController(animated: false)
        }
    }

    private func beginClearCaches() {
        MBHUD.show()
        clearCacheTrigger.onNext(())
    }

    private func themeSelection() {
        let themeVc = FYThemeSelectionListVC()
        navigationController?.pushViewController(themeVc)
    }
}
