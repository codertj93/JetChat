//
//  ProfileViewModel.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

/// “我”页面业务逻辑层 ViewModel（RxSwift + Clean Architecture）
public final class ProfileViewModel: AppBaseViewModel, AppViewModelType {

    public struct Input {
        public let selectMomentsTrigger: Observable<Void>
        public let selectSettingsTrigger: Observable<Void>
        public let selectAuthorTrigger: Observable<Void>
    }

    public struct Output {
        public let navigateToMoments: Signal<Void>
        public let navigateToSettings: Signal<Void>
        public let openAuthorURL: Signal<URL>
    }

    private let navigateToMomentsPublish = PublishRelay<Void>()
    private let navigateToSettingsPublish = PublishRelay<Void>()
    private let openAuthorURLPublish = PublishRelay<URL>()

    public func transform(input: Input) -> Output {
        input.selectMomentsTrigger
            .bind(to: navigateToMomentsPublish)
            .disposed(by: disposeBag)

        input.selectSettingsTrigger
            .bind(to: navigateToSettingsPublish)
            .disposed(by: disposeBag)

        input.selectAuthorTrigger
            .compactMap { URL(string: "https://github.com/developerjet") }
            .bind(to: openAuthorURLPublish)
            .disposed(by: disposeBag)

        return Output(
            navigateToMoments: navigateToMomentsPublish.asSignal(),
            navigateToSettings: navigateToSettingsPublish.asSignal(),
            openAuthorURL: openAuthorURLPublish.asSignal()
        )
    }
}
