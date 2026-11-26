//
//  FYBaseViewController.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2019/2/28.
//  Copyright © 2019 Jett. All rights reserved.
//  业务基类

import UIKit
import FDFullscreenPopGesture
import HandyJSON
import RxSwift
import RxCocoa
import Moya

class FYBaseViewController: UIViewController {

    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }

    let headerRefreshTrigger = PublishSubject<Void>()
    let footerRefreshTrigger = PublishSubject<Void>()
    let loadingTrigger = PublishSubject<Void>()

    let isHeaderLoading = BehaviorRelay(value: false)
    let isFooterLoading = BehaviorRelay(value: false)
    let isLoading = BehaviorRelay(value: false)

    /// 设置导航栏底线
    var hideNavShadowImage: Bool = false {
        didSet {
            if hideNavShadowImage == true {
                self.navigationController?.navigationBar.shadowImage = UIImage()
            }
        }
    }

    /// 基类-普通列表
    lazy var plainTabView: UITableView = {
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
    lazy var groupTabView: UITableView = {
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

    // 解决push时界面卡住问题
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if self.navigationController?.viewControllers.first == self {
            self.navigationController?.interactivePopGestureRecognizer?.isEnabled = false
        }else {
            self.navigationController?.interactivePopGestureRecognizer?.isEnabled = true
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        self.view.endEditing(true)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.theme.backgroundColor = themed { $0.FYColor_BackgroundColor_V2 }

        self.fd_prefersNavigationBarHidden = false
        self.modalPresentationCapturesStatusBarAppearance = false

        makeUI()
        createViewModel()
        bindViewModel()

        registerForTraitChanges([UITraitUserInterfaceStyle.self]) {
            (self: FYBaseViewController, previousTraitCollection: UITraitCollection) in
            guard previousTraitCollection.hasDifferentColorAppearance(comparedTo: self.traitCollection) else {
                return
            }
            self.userInterfaceStyleListener(isChanged: true)
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        view.endEditing(true)
        kActiveWindow?.endEditing(true)
    }

    // MARK: - 提供子类重写
    open func makeUI() { }
    open func createViewModel() { }
    open func bindViewModel() { }
}

// MARK: - Action

extension FYBaseViewController {

    /// 基类方法 - 返回上一个控制器
    @objc func popLastVC() {
        if ((self.navigationController?.viewControllers) != nil) {
            self.navigationController?.popViewController(animated: true)
        }
    }

    /// 基类方法 - 返回根控制器
    @objc func popRootVC() {
        if ((self.navigationController?.viewControllers) != nil) {
            self.navigationController?.popToRootViewController(animated: true)
        }
    }
}

// MARK: - UserInterfaceStyleListener

extension FYBaseViewController {

    /// 监听当前系统模式
    func userInterfaceStyleListener(isChanged: Bool) {
        let lastThemeMode = FYThemeCenter.shared.currentTheme
        if lastThemeMode != .system {
            return
        }

        if self.traitCollection.userInterfaceStyle == .dark {
            themeService.switch(.dark)
        } else {
            themeService.switch(.light)
        }

        // 发出系统主题模式改变通知
        NotificationCenter.default.post(name: .kTraitCollectionDidChange, object: nil)
    }
}
