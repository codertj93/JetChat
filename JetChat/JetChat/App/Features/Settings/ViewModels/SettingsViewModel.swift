//
//  SettingsViewModel.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa
import Kingfisher

/// 设置中心业务逻辑层 ViewModel（RxSwift + Clean Architecture）
public final class SettingsViewModel: AppBaseViewModel, AppViewModelType {

    public struct Input {
        public let refreshTrigger: Observable<Void>
        public let clearCacheTrigger: Observable<Void>
    }

    public struct Output {
        public let languageText: Driver<String>
        public let versionText: Driver<String>
        public let cacheSizeText: Driver<String>
        public let themeModeText: Driver<String>
        public let clearCacheSuccess: Signal<Void>
    }

    private let languageTextRelay = BehaviorRelay<String>(value: AppStrings.settingsLanguageChinese)
    private let versionTextRelay = BehaviorRelay<String>(value: "\(AppStrings.settingsVersionNumber) \(majorVersion)")
    private let cacheSizeTextRelay = BehaviorRelay<String>(value: "0.00M")
    private let themeModeTextRelay = BehaviorRelay<String>(value: AppStrings.settingsThemeSystem)
    private let clearCacheSuccessPublish = PublishRelay<Void>()

    public func transform(input: Input) -> Output {
        input.refreshTrigger
            .observe(on: ConcurrentDispatchQueueScheduler(qos: .userInitiated))
            .map { [weak self] () -> (String, String, String, String) in
                guard let self = self else { return ("", "", "", "") }
                let lang = LanguageManager.manager.selectedLanguage?.title ?? AppStrings.settingsLanguageChinese
                let ver = AppStrings.settingsVersionNumber + " " + (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.0.0")
                let cache = FileSizeManager.manager.cacheSize()
                let theme = ThemeCenter.shared.currentTheme.title
                return (lang, ver, cache, theme)
            }
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] (lang, ver, cache, theme) in
                guard let self = self else { return }
                self.languageTextRelay.accept(lang)
                self.versionTextRelay.accept(ver)
                self.cacheSizeTextRelay.accept(cache)
                self.themeModeTextRelay.accept(theme)
            })
            .disposed(by: disposeBag)

        input.clearCacheTrigger
            .flatMapLatest { () -> Observable<String> in
                return Observable.create { observer in
                    FileSizeManager.manager.clearImageCaches {
                        let newSize = FileSizeManager.manager.cacheSize()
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
            .disposed(by: disposeBag)

        return Output(
            languageText: languageTextRelay.asDriver(),
            versionText: versionTextRelay.asDriver(),
            cacheSizeText: cacheSizeTextRelay.asDriver(),
            themeModeText: themeModeTextRelay.asDriver(),
            clearCacheSuccess: clearCacheSuccessPublish.asSignal()
        )
    }
}
