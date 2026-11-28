//
//  ThemeSelectionViewModel.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/27.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

/// 主题模式选择业务逻辑层 ViewModel。
/// 遵循 RxSwift + MVVM 架构规范，管理主题模式选择与持久化。
final class ThemeSelectionViewModel: BaseViewModel, ViewModelType {

    struct Input {
        /// 初始化读取当前主题
        let initialTrigger: Observable<Void>
        /// 用户选中某个主题模式
        let selectModeTrigger: Observable<AppThemeMode>
    }

    struct Output {
        /// 当前生效的主题模式驱动
        let currentMode: Driver<AppThemeMode>
        /// 主题切换完成信号
        let modeChanged: Signal<AppThemeMode>
    }

    private let currentModeRelay = BehaviorRelay<AppThemeMode>(value: .system)
    private let modeChangedPublish = PublishRelay<AppThemeMode>()

    func transform(input: Input) -> Output {
        input.initialTrigger
            .map { ThemeCenter.shared.currentTheme }
            .bind(to: currentModeRelay)
            .disposed(by: rx.disposeBag)

        input.selectModeTrigger
            .subscribe(onNext: { [weak self] mode in
                guard let self = self else { return }
                self.currentModeRelay.accept(mode)
                ThemeCenter.shared.saveSelectionTheme(mode: mode)
                self.modeChangedPublish.accept(mode)
            })
            .disposed(by: rx.disposeBag)

        return Output(
            currentMode: currentModeRelay.asDriver(),
            modeChanged: modeChangedPublish.asSignal()
        )
    }
}
