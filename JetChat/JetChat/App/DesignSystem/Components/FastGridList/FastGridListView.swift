//
//  FastGridListView.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/8/18.
//  Copyright © 2019 Jett. All rights reserved.
//  快速实现列表栏

import UIKit
import RxSwift

/**
 用例:（Example）

 let language = FastGridListView().config { (view) in
 view.isHiddenArrow(isHidden: false)
 .title(text: "语言设置")
 .content(text: "简体中文")
 .contentState(state: .highlight)
 .clickClosure({ [weak self] in
 })
 .last(isLine: true)
 }
 .adhere(toSuperView: self.view)
 .layout(snapKitMaker: { make in
 make.top.equalTo(self.view.safeAreaLayoutGuide.snp.top)
 make.left.right.equalTo(self.view)
 make.height.equalTo(50)
 })

 */

/// 通用高复用设置行组件，支持左侧图标、主副标题、右侧开关/指示箭头与整行点击响应。
class FastGridListView: UIView {

    fileprivate var didClickClosure : (()->Void)?

    // MARK: - Lazy var

    lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.theme.textColor = themed { $0.mainTextColor1 }
        label.font = UIFont.PingFangRegular(14)
        return label
    }()

    lazy var contentLabel: UILabel = {
        let label = UILabel()
        label.theme.textColor = themed { $0.mainTextColor2 }
        label.font = UIFont.PingFangRegular(14)
        return label
    }()

    lazy var rightImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.image = R.image.icon_arrow_right()
        return imageView
    }()

    lazy var lineView: UIView = {
        let view = UIView()
        view.theme.backgroundColor = themed { $0.borderColor2 }
        return view
    }()

    // MARK: - Life cycle

    override init(frame: CGRect) {
        super.init(frame: frame)

        makeUI()
    }

    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)

        makeUI()
    }

    func makeUI() {
        self.theme.backgroundColor = themed { $0.backgroundColor5 }

        self.addSubview(self.titleLabel)
        self.addSubview(self.contentLabel)
        self.addSubview(self.rightImageView)
        self.addSubview(self.lineView)

        self.titleLabel.snp.makeConstraints { (make) in
            make.centerY.equalTo(self)
            make.left.equalTo(self).offset(15)
        }

        self.contentLabel.snp.makeConstraints { (make) in
            make.centerY.equalTo(self)
            make.right.equalTo(self).offset(-30)
        }

        self.rightImageView.snp.makeConstraints { (make) in
            make.centerY.equalTo(self)
            make.right.equalTo(self).offset(-15)
        }

        self.lineView.snp.makeConstraints { (make) in
            make.bottom.equalTo(self)
            make.height.equalTo(0.5)
            make.left.equalTo(self).offset(14)
            make.right.equalTo(self)
        }


        let tap = UITapGestureRecognizer()
        tap.rx.event.throttle(.microseconds(100), scheduler: MainScheduler.instance).subscribe {[weak self] (event) in
            self?.didClickClosure?()
        }.disposed(by: rx.disposeBag)
        self.addGestureRecognizer(tap)
    }
}


/// 快捷网格列表项文本颜色状态类型
enum CustomContentColorState {
    case normal
    case highlight

    func stateColor() -> UIColor {
        switch self {
        case .normal:
            switch themeService.type {
            case .light:
                return .Color_Gray_77808A
            default:
                return .Color_Gray_5A636D
            }
        case .highlight:
            return .Color_Blue_1890FF
        }
    }
}

/// 快捷网格列表自定义内容协议
protocol CustomContentProtocal { }

extension CustomContentProtocal where Self: FastGridListView {
    @discardableResult
    func config(_ config:(Self)->Void) -> Self {
        config(self)
        return self
    }
}


extension FastGridListView: CustomContentProtocal {
    @discardableResult
    func title(text: String) -> Self {
        self.titleLabel.text = text
        return self
    }

    @discardableResult
    func content(text: String) -> Self {
        self.contentLabel.text = text
        return self
    }

    @discardableResult
    func titleColor(color: UIColor) -> Self {
        self.titleLabel.textColor = color
        return self
    }

    @discardableResult
    func contentColor(color: UIColor) -> Self {
        self.contentLabel.textColor = color
        return self
    }

    @discardableResult
    func contentState(state: CustomContentColorState) -> Self {
        switch state {
        case .normal:
            self.contentLabel.theme.textColor = themed { $0.mainTextColor2 }
        case .highlight:
            self.contentLabel.theme_textColor = nil
            self.contentLabel.textColor = .Color_Blue_1890FF
        }
        return self
    }

    @discardableResult
    func clickClosure(_ closure:@escaping ()->Void) -> Self {
        didClickClosure = closure
        self.isUserInteractionEnabled = true
        return self
    }

    @discardableResult
    func isHiddenArrow(isHidden: Bool) -> Self {
        if isHidden {
            // 隐藏箭头
            self.rightImageView.isHidden = true

            self.contentLabel.snp.updateConstraints{ (make) in
                make.right.equalTo(self).offset(-15)
            }

        } else {
            // 显示箭头
            self.rightImageView.isHidden = false

            self.contentLabel.snp.updateConstraints { (make) in
                make.centerY.equalTo(self)
                make.right.equalTo(self).offset(-30)
            }

            self.rightImageView.snp.updateConstraints { (make) in
                make.centerY.equalTo(self)
                make.right.equalTo(self).offset(-15)
            }
        }

        self.updateConstraints()

        return self
    }

    // 最后分割线
    func last(isLine: Bool) {
        self.lineView.isHidden = !isLine
    }
}
