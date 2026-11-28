//
//  ThemeSelectionViewModel.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

/// 主题模式选择业务逻辑层 ViewModel（RxSwift + Clean Architecture）
public final class ThemeSelectionViewModel: AppBaseViewModel, AppViewModelType {

    public struct Input {
        public let initialTrigger: Observable<Void>
        public let selectModeTrigger: Observable<AppThemeManager.Mode>
    }

    public struct Output {
        public let currentMode: Driver<AppThemeManager.Mode>
        public let modeChanged: Signal<AppThemeManager.Mode>
    }

    private let currentModeRelay = BehaviorRelay<AppThemeManager.Mode>(value: .system)
    private let modeChangedPublish = PublishRelay<AppThemeManager.Mode>()

    public func transform(input: Input) -> Output {
        input.initialTrigger
            .map { AppThemeManager.shared.currentMode }
            .bind(to: currentModeRelay)
            .disposed(by: disposeBag)

        input.selectModeTrigger
            .subscribe(onNext: { [weak self] mode in
                guard let self = self else { return }
                AppThemeManager.shared.currentMode = mode
                self.currentModeRelay.accept(mode)
                self.modeChangedPublish.accept(mode)
            })
            .disposed(by: disposeBag)

        return Output(
            currentMode: currentModeRelay.asDriver(),
            modeChanged: modeChangedPublish.asSignal()
        )
    }
}
