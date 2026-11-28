//
//  ViewModelType.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

/// 现代化响应式 ViewModel 标准协议。
/// 严格践行单向数据流范式：通过 `Input` 接收视图层事件输入，经业务逻辑与数据流处理后返回 `Output` 驱动视图渲染。
public protocol AppViewModelType {
    associatedtype Input
    associatedtype Output

    /// 将视图层输入流转换为视图层驱动输出流
    /// - Parameter input: 视图层用户行为与触发事件输入
    /// - Returns: 视图层状态驱动与一次性事件输出
    func transform(input: Input) -> Output
}

/// 基础 ViewModel 类，提供生命周期销毁袋和通用异常/加载中跟踪能力。
open class AppBaseViewModel: NSObject {
    
    /// 统一异步与并发 DisposeBag
    public let disposeBag = DisposeBag()

    public override init() {
        super.init()
    }
}
