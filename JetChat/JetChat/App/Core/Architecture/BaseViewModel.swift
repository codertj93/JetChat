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

/// 现代化响应式 ViewModel 标准协议。
/// 严格践行单向数据流范式：通过 `Input` 接收视图层事件输入，经业务逻辑与数据流处理后返回 `Output` 驱动视图渲染。
public protocol ViewModelType {
    associatedtype Input
    associatedtype Output

    func transform(input: Input) -> Output
}

/// 兼容统一命名
public typealias AppViewModelType = ViewModelType

/// 统一基础 ViewModel 基类，提供轻量级生命周期、`DisposeBag` 容器管理及加载/错误状态跟踪能力。
open class BaseViewModel: NSObject {

    public let disposeBag = DisposeBag()

    var page = 0
    var pageSize = 20

    let loading = AppActivityIndicator()
    let headerLoading = AppActivityIndicator()
    let footerLoading = AppActivityIndicator()
    let error = AppErrorTracker()

    public override init() {
        super.init()

        error.asSignal().emit(onNext: { (error) in
            appLogError("ViewModel 错误：\(error.localizedDescription)")
        }).disposed(by: disposeBag)
    }

    deinit {
        appLogDebug("\(type(of: self)) 已释放")
    }
}

/// 兼容统一命名
public typealias AppBaseViewModel = BaseViewModel
