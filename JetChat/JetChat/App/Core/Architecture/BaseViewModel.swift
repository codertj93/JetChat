//
//  BaseViewModel.swift
//  JetChat
//
//  Created by Jett on 2019/3/15.
//  Copyright © 2019 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa
import Moya

protocol ViewModelType {
    associatedtype Input
    associatedtype Output

    func transform(input: Input) -> Output
}

/// 传统基础 ViewModel 基类，提供轻量级生命周期与 RxSwift DisposeBag 容器管理。
class BaseViewModel: NSObject {

    var page = 0
    var pageSize = 20

    let loading = AppActivityIndicator()
    let headerLoading = AppActivityIndicator()
    let footerLoading = AppActivityIndicator()
    let error = AppErrorTracker()

    override init() {
        super.init()

        error.asSignal().emit(onNext: { (error) in
            appLogError("ViewModel 错误：\(error.localizedDescription)")
        }).disposed(by: rx.disposeBag)
    }

    deinit {
        appLogDebug("\(type(of: self)) 已释放")
    }
}
