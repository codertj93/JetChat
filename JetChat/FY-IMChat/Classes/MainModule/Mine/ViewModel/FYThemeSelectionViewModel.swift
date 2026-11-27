//
//  FYThemeSelectionViewModel.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2026/11/27.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

/// 主题模式选择业务逻辑层 ViewModel。
/// 遵循 RxSwift + MVVM 架构规范，管理主题模式选择与持久化。
final class FYThemeSelectionViewModel: BaseViewModel, ViewModelType {

    struct Input {
        /// 初始化读取当前主题
        let initialTrigger: Observable<Void>
        /// 用户选中某个主题模式
        let selectModeTrigger: Observable<FYThemeMode>
    }

    struct Output {
        /// 当前生效的主题模式驱动
        let currentMode: Driver<FYThemeMode>
        /// 主题切换完成信号
        let modeChanged: Signal<FYThemeMode>
    }

    private let currentModeRelay = BehaviorRelay<FYThemeMode>(value: .system)
    private let modeChangedPublish = PublishRelay<FYThemeMode>()

    func transform(input: Input) -> Output {
        input.initialTrigger
            .map { FYThemeCenter.shared.currentTheme }
            .bind(to: currentModeRelay)
            .disposed(by: rx.disposeBag)

        input.selectModeTrigger
            .subscribe(onNext: { [weak self] mode in
                guard let self = self else { return }
                self.currentModeRelay.accept(mode)
                FYThemeCenter.shared.saveSelectionTheme(mode: mode)
                self.modeChangedPublish.accept(mode)
            })
            .disposed(by: rx.disposeBag)

        return Output(
            currentMode: currentModeRelay.asDriver(),
            modeChanged: modeChangedPublish.asSignal()
        )
    }
}
