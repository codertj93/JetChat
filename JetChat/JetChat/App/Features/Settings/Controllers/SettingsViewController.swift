//
//  SettingsViewController.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/11/6.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa

/// 设置中心控制器。
/// 遵循 RxSwift + MVVM 架构规范，由 SettingsViewModel 驱动多语言、版本号、缓存清理及主题展示。
class SettingsViewController: BaseViewController {

    // MARK: - ViewModel & Triggers

    private let viewModel = SettingsViewModel()

    private let refreshTrigger = PublishSubject<Void>()
    private let clearCacheTrigger = PublishSubject<Void>()

    // MARK: - Subviews

    private var languageView: FastGridListView!
    private var versionView: FastGridListView!
    private var cachesView: FastGridListView!
    private var themeView: FastGridListView!

    // MARK: - Life Cycle

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshTrigger.onNext(())
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.theme.backgroundColor = themed { $0.backgroundColor10 }
    }

    override func setupLanguage() {
        super.setupLanguage()
        navigationItem.title = AppStrings.settingsTitle
        languageView?.titleLabel.text = AppStrings.settingsLanguage
        versionView?.titleLabel.text = AppStrings.settingsVersion
        cachesView?.titleLabel.text = AppStrings.settingsClearImageCache
        themeView?.titleLabel.text = AppStrings.settingsThemeTitle
        refreshTrigger.onNext(())
    }

    override func makeUI() {
        super.makeUI()

        languageView = FastGridListView().config { [weak self] view in
            view.isHiddenArrow(isHidden: false)
                .title(text: AppStrings.settingsLanguage)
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

        versionView = FastGridListView().config { view in
            view.isHiddenArrow(isHidden: false)
                .title(text: AppStrings.settingsVersion)
                .content(text: AppStrings.settingsVersionNumber + majorVersion)
                .contentState(state: .normal)
                .clickClosure({ [weak self] in
                    self?.checkAppVersion()
                }).last(isLine: true)
        }
        .adhere(toSuperView: self.view)
        .layout(snapKitMaker: { make in
            make.top.equalTo(languageView.snp.bottom)
            make.left.right.equalTo(self.view)
            make.height.equalTo(languageView)
        })

        cachesView = FastGridListView().config { [weak self] view in
            view.isHiddenArrow(isHidden: false)
                .title(text: AppStrings.settingsClearImageCache)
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

        themeView = FastGridListView().config { [weak self] view in
            view.isHiddenArrow(isHidden: false)
                .title(text: AppStrings.settingsThemeTitle)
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

        let input = SettingsViewModel.Input(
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
                JTProgressHUD.hide()
                JTProgressHUD.showSuccess(AppStrings.settingsClearCacheSuccess)
            })
            .disposed(by: rx.disposeBag)
    }

    // MARK: - Action

    private func showLanguageAction() {
        let titles = [
            L10n.settingsLanguageChinese,
            L10n.settingsLanguageEnglish
        ]
        let sheet = ActionSheet(isShowCancel: true, actionTitles: titles)
        sheet.handler = { [weak self] index in
            guard let self = self else { return }
            switch index {
            case 0:
                LanguageManager.manager.setCurrentLanguage(.chinese)
                self.refreshTrigger.onNext(())
            case 1:
                LanguageManager.manager.setCurrentLanguage(.english)
                self.refreshTrigger.onNext(())
            default:
                break
            }
        }
        present(sheet, animated: true)
    }

    private func beginClearCaches() {
        JTProgressHUD.show()
        clearCacheTrigger.onNext(())
    }

    private func themeSelection() {
        let themeVc = ThemeSelectionViewController()
        navigationController?.pushViewController(themeVc)
    }
    
    private func checkAppVersion() {
        AppHUD.show()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            AppHUD.showMessage(AppStrings.settingsLatestVersion)
        }
    }
}
