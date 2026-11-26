//
//  UIButton+Extension.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2019/10/11.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa
import NSObject_Rx

extension UIButton {
    /// 为按钮点击增加短暂防抖，避免重复触发同一业务动作。
    /// - Parameters:
    ///   - interval: 防抖时间。
    ///   - callback: 点击回调。
    func rxTapClosure(
        _ interval: DispatchTimeInterval = .microseconds(100),
        callback: @escaping () -> Void
    ) {
        rx.tap
            .debounce(interval, scheduler: MainScheduler.instance)
            .bind(onNext: callback)
            .disposed(by: rx.disposeBag)
    }
}
