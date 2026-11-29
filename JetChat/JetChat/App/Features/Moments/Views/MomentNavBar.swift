//
//  MomentNavBar.swift
//  JetChat
//
//  Created by Jett on 2022/4/28.
//  Copyright © 2022 Jett. All rights reserved.
//

import UIKit

/// 朋友圈沉浸式顶部导航栏，随页面滚动透明度渐变并在导航栏右侧提供动态发布入口。
class MomentNavBar: UIView {

    var onClick: ((Int)->Void)?

    lazy var navBarView: UIView = {
        let v = UIView(frame: bounds)
        v.theme.backgroundColor = themed { $0.navBackgroundColor }
        v.alpha = 0
        return v
    }()

    lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.text = AppStrings.momentsTitle
        label.theme.textColor = themed { $0.mainTextColor1 }
        label.alpha = 0
        label.font = UIFont.boldSystemFont(ofSize: 17)
        label.textAlignment = .center
        return label
    }()

    lazy var backBtn: UIButton = {
        let btn = UIButton(type: .custom)
        btn.setImage(UIImage(named: "nav_back_white"), for: .normal)
        btn.addTarget(self, action: #selector(clickAction(_:)), for: .touchUpInside)
        btn.tag = 100
        return btn
    }()

    lazy var cameraBtn: UIButton = {
        let btn = UIButton(type: .custom)
        btn.setImage(UIImage(named: "nav_camera_white"), for: .normal)
        btn.addTarget(self, action: #selector(clickAction(_:)), for: .touchUpInside)
        btn.tag = 200
        return btn
    }()

    @available(*, deprecated, renamed: "cameraBtn")
    var camareBtn: UIButton {
        get { cameraBtn }
        set { cameraBtn = newValue }
    }

    var isScrollUp: Bool = false {
        didSet {
            updateIcons()
        }
    }

    private func updateIcons() {
        let isDark = (themeService.type == .dark)
        let backImage = (isScrollUp && !isDark) ? "nav_back_black" : "nav_back_white"
        let cameraImage = (isScrollUp && !isDark) ? "nav_camera_black" : "nav_camera_white"

        backBtn.setImage(UIImage(named: backImage), for: .normal)
        cameraBtn.setImage(UIImage(named: cameraImage), for: .normal)
    }

    override init(frame: CGRect) {
        super.init(frame: frame)

        makeUI()
        NotificationCenter.default.addObserver(self, selector: #selector(themeDidChange), name: .themeDidChange, object: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func themeDidChange() {
        updateIcons()
    }
}


fileprivate extension MomentNavBar {

    func makeUI() {
        addSubview(navBarView)
        addSubview(titleLabel)
        addSubview(backBtn)
        addSubview(cameraBtn)

        navBarView.snp.makeConstraints { make in
            make.edges.equalTo(self)
        }

        titleLabel.snp.makeConstraints { make in
            make.centerX.equalTo(self)
            make.centerY.equalTo(self.snp.bottom).offset(-22)
        }

        backBtn.snp.makeConstraints { make in
            make.left.equalTo(self).offset(16)
            make.centerY.equalTo(self.snp.bottom).offset(-22)
            make.width.height.equalTo(30)
        }

        cameraBtn.snp.makeConstraints { make in
            make.right.equalTo(self).offset(-16)
            make.centerY.equalTo(self.snp.bottom).offset(-22)
            make.width.height.equalTo(30)
        }
    }

    @objc func clickAction(_ btn: UIButton) {
        onClick?(btn.tag)
    }
}
