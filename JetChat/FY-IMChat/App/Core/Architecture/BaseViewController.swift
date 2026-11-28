//
//  BaseViewController.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa
import SnapKit
import SwiftTheme

/// 现代标准化基础视图控制器。
/// 规范视图生命周期阶段：`makeUI()` -> `setupNavigation()` -> `bindViewModel()`。
open class BaseViewController: UIViewController {

    /// 视图控制器私有 DisposeBag，跟随 Controller 生命周期自动释放
    public let disposeBag = DisposeBag()

    // MARK: - 生命周期

    open override func viewDidLoad() {
        super.viewDidLoad()
        configureDefaults()
        makeUI()
        setupNavigation()
        bindViewModel()
    }

    /// 配置默认通用属性（如背景色主题绑定、手势等）
    open func configureDefaults() {
        view.theme.backgroundColor = themed { $0.FYColor_BackgroundColor_V10 }
        extendedLayoutIncludesOpaqueBars = true
    }

    /// 构建与添加子视图，由子类重写
    open func makeUI() { }

    /// 配置导航栏标题、按钮及样式，由子类重写
    open func setupNavigation() { }

    /// 响应式绑定 ViewModel 输入与输出流，由子类重写
    open func bindViewModel() { }

    deinit {
        #if DEBUG
        AppLogger.ui.debug("[\(String(describing: type(of: self)))] deallocated.")
        #endif
    }
}
