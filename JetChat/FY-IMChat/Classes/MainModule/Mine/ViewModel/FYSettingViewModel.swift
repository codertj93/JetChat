//
//  FYSettingViewModel.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2026/11/27.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

/// 设置中心业务逻辑层 ViewModel。
/// 遵循 RxSwift + MVVM 架构规范，管理语言、主题摘要、图片缓存大小与清理操作。
final class FYSettingViewModel: BaseViewModel, ViewModelType {

    struct Input {
        /// 视图显示或刷新触发
        let refreshTrigger: Observable<Void>
        /// 点击清理图片缓存触发
        let clearCacheTrigger: Observable<Void>
    }

    struct Output {
        /// 当前多语言文本驱动
        let languageText: Driver<String>
        /// 当前版本号文本驱动
        let versionText: Driver<String>
        /// 当前图片缓存大小文本驱动
        let cacheSizeText: Driver<String>
        /// 当前主题模式文本驱动
        let themeModeText: Driver<String>
        /// 缓存清理完成信号
        let clearCacheSuccess: Signal<Void>
    }

    private let languageTextRelay = BehaviorRelay<String>(value: "")
    private let versionTextRelay = BehaviorRelay<String>(value: "")
    private let cacheSizeTextRelay = BehaviorRelay<String>(value: "")
    private let themeModeTextRelay = BehaviorRelay<String>(value: "")
    private let clearCacheSuccessPublish = PublishRelay<Void>()

    func transform(input: Input) -> Output {
        input.refreshTrigger
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .map { [weak self] () -> (String, String, String, String) in
                guard let self = self else { return ("", "", "", "") }
                return self.fetchSettingsSnapshot()
            }
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] (lang, ver, cache, theme) in
                guard let self = self else { return }
                self.languageTextRelay.accept(lang)
                self.versionTextRelay.accept(ver)
                self.cacheSizeTextRelay.accept(cache)
                self.themeModeTextRelay.accept(theme)
            })
            .disposed(by: rx.disposeBag)

        input.clearCacheTrigger
            .flatMapLatest { () -> Observable<String> in
                return Observable.create { observer in
                    FYFileSizeManager.manager.clearImageCaches {
                        let newSize = FYFileSizeManager.manager.cacheSize()
                        observer.onNext(newSize)
                        observer.onCompleted()
                    }
                    return Disposables.create()
                }
            }
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] newSize in
                guard let self = self else { return }
                self.cacheSizeTextRelay.accept(newSize)
                self.clearCacheSuccessPublish.accept(())
            })
            .disposed(by: rx.disposeBag)

        return Output(
            languageText: languageTextRelay.asDriver(),
            versionText: versionTextRelay.asDriver(),
            cacheSizeText: cacheSizeTextRelay.asDriver(),
            themeModeText: themeModeTextRelay.asDriver(),
            clearCacheSuccess: clearCacheSuccessPublish.asSignal()
        )
    }

    private func fetchSettingsSnapshot() -> (String, String, String, String) {
        let langCode = LanguageManager.manager.selectedLanguage
        let langText = langCode?.getLanguageRaw().rLocalized() ?? ""
        let verText = "版本号:".rLocalized() + majorVersion
        let cacheText = FYFileSizeManager.manager.cacheSize()

        let currentTheme = FYThemeCenter.shared.currentTheme
        let themeText: String
        switch currentTheme {
        case .light:
            themeText = "白天模式".rLocalized()
        case .dark:
            themeText = "黑夜模式".rLocalized()
        default:
            themeText = "跟随系统".rLocalized()
        }
        return (langText, verText, cacheText, themeText)
    }
}
