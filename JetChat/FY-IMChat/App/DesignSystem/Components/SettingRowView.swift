//
//  SettingRowView.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit
import SnapKit
import SwiftTheme

/// 标准设置列表项组件（重构版 SettingRowView）
public final class SettingRowView: UIView {

    public var onClick: (() -> Void)?

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = DesignTokens.Typography.body
        label.theme.textColor = themed { $0.FYColor_BorderColor_V1 }
        return label
    }()

    private let contentLabel: UILabel = {
        let label = UILabel()
        label.font = DesignTokens.Typography.secondary
        label.textAlignment = .right
        label.theme.textColor = themed { $0.FYColor_BorderColor_V2 }
        return label
    }()

    private let arrowImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.image = R.image.icon_arrow_right()
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()

    private let separatorLine: UIView = {
        let view = UIView()
        view.theme.backgroundColor = themed { $0.FYColor_BorderColor_V4 }
        return view
    }()

    public init(title: String, content: String = "", showArrow: Bool = true, showSeparator: Bool = true) {
        super.init(frame: .zero)
        titleLabel.text = title
        contentLabel.text = content
        arrowImageView.isHidden = !showArrow
        separatorLine.isHidden = !showSeparator
        setupLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public func updateContent(_ text: String) {
        contentLabel.text = text
    }

    public func updateArrowHidden(_ hidden: Bool) {
        arrowImageView.isHidden = hidden
    }

    private func setupLayout() {
        theme.backgroundColor = themed { $0.FYColor_BackgroundColor_V1 }

        addSubview(titleLabel)
        addSubview(arrowImageView)
        addSubview(contentLabel)
        addSubview(separatorLine)

        titleLabel.snp.makeConstraints { make in
            make.left.equalToSuperview().offset(DesignTokens.Spacing.lg)
            make.centerY.equalToSuperview()
        }

        arrowImageView.snp.makeConstraints { make in
            make.right.equalToSuperview().offset(-DesignTokens.Spacing.lg)
            make.centerY.equalToSuperview()
            make.width.height.equalTo(14)
        }

        contentLabel.snp.makeConstraints { make in
            make.right.equalTo(arrowImageView.snp.left).offset(-DesignTokens.Spacing.sm)
            make.centerY.equalToSuperview()
            make.left.greaterThanOrEqualTo(titleLabel.snp.right).offset(DesignTokens.Spacing.md)
        }

        separatorLine.snp.makeConstraints { make in
            make.left.equalToSuperview().offset(DesignTokens.Spacing.lg)
            make.right.bottom.equalToSuperview()
            make.height.equalTo(0.5)
        }

        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        addGestureRecognizer(tap)
        isUserInteractionEnabled = true
    }

    @objc private func handleTap() {
        onClick?()
    }
}
