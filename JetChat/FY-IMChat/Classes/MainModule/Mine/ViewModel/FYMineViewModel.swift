//
//  FYMineViewModel.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2026/11/27.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

/// “我”页面业务逻辑层 ViewModel。
/// 遵循 RxSwift + MVVM 架构规范，统一管理菜单配置与导航路由分发。
final class FYMineViewModel: BaseViewModel, ViewModelType {

    struct Input {
        let selectMomentsTrigger: Observable<Void>
        let selectSettingsTrigger: Observable<Void>
        let selectAuthorTrigger: Observable<Void>
    }

    struct Output {
        let navigateToMoments: Signal<Void>
        let navigateToSettings: Signal<Void>
        let openAuthorURL: Signal<URL>
    }

    private let navigateToMomentsPublish = PublishRelay<Void>()
    private let navigateToSettingsPublish = PublishRelay<Void>()
    private let openAuthorURLPublish = PublishRelay<URL>()

    func transform(input: Input) -> Output {
        input.selectMomentsTrigger
            .bind(to: navigateToMomentsPublish)
            .disposed(by: rx.disposeBag)

        input.selectSettingsTrigger
            .bind(to: navigateToSettingsPublish)
            .disposed(by: rx.disposeBag)

        input.selectAuthorTrigger
            .compactMap { URL(string: "https://github.com/developerjet") }
            .bind(to: openAuthorURLPublish)
            .disposed(by: rx.disposeBag)

        return Output(
            navigateToMoments: navigateToMomentsPublish.asSignal(),
            navigateToSettings: navigateToSettingsPublish.asSignal(),
            openAuthorURL: openAuthorURLPublish.asSignal()
        )
    }
}
