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
import FDFullscreenPopGesture
import Localize_Swift

/// 现代标准化基础视图控制器。
/// 规范视图生命周期阶段：`makeUI()` -> `setupNavigation()` -> `bindViewModel()`。
open class BaseViewController: UIViewController {

    /// 视图控制器私有 DisposeBag，跟随 Controller 生命周期自动释放
    public let disposeBag = DisposeBag()

    open override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }

    public let headerRefreshTrigger = PublishSubject<Void>()
    public let footerRefreshTrigger = PublishSubject<Void>()
    public let loadingTrigger = PublishSubject<Void>()

    public let isHeaderLoading = BehaviorRelay(value: false)
    public let isFooterLoading = BehaviorRelay(value: false)
    public let isLoading = BehaviorRelay(value: false)

    /// 设置导航栏底线
    open var hideNavShadowImage: Bool = false {
        didSet {
            if hideNavShadowImage {
                navigationController?.navigationBar.shadowImage = UIImage()
            }
        }
    }

    /// 基类-普通列表
    public lazy var plainTabView: UITableView = {
        let frame = CGRect(x: 0, y: 0, width: kScreenW, height: self.view.height)
        let table = UITableView(frame: frame, style: .plain)
        table.backgroundColor = .clear
        table.separatorColor = .clear
        table.delegate = self as? UITableViewDelegate
        table.dataSource = self as? UITableViewDataSource
        table.showsVerticalScrollIndicator = false
        table.showsHorizontalScrollIndicator = false
        table.tableFooterView = UIView()
        table.contentInsetAdjustmentBehavior = .never
        return table
    }()

    /// 基类-分组列表
    public lazy var groupTabView: UITableView = {
        let frame = CGRect(x: 0, y: 0, width: kScreenW, height: self.view.height)
        let table = UITableView(frame: frame, style: .grouped)
        table.backgroundColor = .clear
        table.separatorColor = .clear
        table.delegate = self as? UITableViewDelegate
        table.dataSource = self as? UITableViewDataSource
        table.showsVerticalScrollIndicator = false
        table.showsHorizontalScrollIndicator = false
        table.tableFooterView = UIView()
        table.contentInsetAdjustmentBehavior = .never
        return table
    }()

    // MARK: - 生命周期

    open override func viewDidLoad() {
        super.viewDidLoad()
        configureDefaults()
        makeUI()
        setupNavigation()
        setupLanguage()
        bindViewModel()
        bindLanguageChange()
    }

    /// 监听多语言环境变更并触发就地动态更新
    private func bindLanguageChange() {
        NotificationCenter.default.rx
            .notification(Notification.Name(LCLLanguageChangeNotification))
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] _ in
                guard let self = self else { return }
                self.setupNavigation()
                self.setupLanguage()
            })
            .disposed(by: disposeBag)
    }

    open override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        navigationController?.interactivePopGestureRecognizer?.isEnabled = true
    }

    /// 配置默认通用属性（如背景色主题绑定、手势等）
    open func configureDefaults() {
        view.theme.backgroundColor = themed { $0.backgroundColor10 }
        extendedLayoutIncludesOpaqueBars = false
    }

    /// 构建与添加子视图，由子类重写
    open func makeUI() { }

    /// 配置导航栏标题、按钮及样式，由子类重写
    open func setupNavigation() { }

    /// 配置多语言文案与就地动态状态刷新，由子类重写
    open func setupLanguage() { }

    /// 响应式绑定 ViewModel 输入与输出流，由子类重写
    open func bindViewModel() { }

    deinit {
        #if DEBUG
        AppLogger.ui.debug("[\(String(describing: type(of: self)))] deallocated.")
        #endif
    }
}
