//
//  ActionSheetCell.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/2/28.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import SnapKit
import SwiftTheme

public class ActionSheetCell: UITableViewCell {

    // MARK: - Properties

    public var title: String? {
        didSet {
            titleLabel.text = title ?? ""
        }
    }

    public var titleFont: UIFont? {
        didSet {
            guard let font = titleFont else { return }
            titleLabel.font = font
        }
    }

    public var textColor: UIColor? {
        didSet {
            guard let color = textColor else { return }
            titleLabel.textColor = color
        }
    }

    public var hideLine: Bool? {
        didSet {
            guard let isHidden = hideLine else { return }
            lineView.isHidden = isHidden
        }
    }

    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.textAlignment = .center
        label.theme.textColor = themed { $0.mainTextColor1 }
        label.font = .PingFangRegular(15)
        return label
    }()

    private lazy var lineView: UIView = {
        let view = UIView()
        view.theme.backgroundColor = themed { $0.borderColor1 }
        return view
    }()

    // MARK: - Lifecycle

    public override func setHighlighted(_ highlighted: Bool, animated: Bool) {
        super.setHighlighted(highlighted, animated: animated)
        contentView.alpha = highlighted ? 0.6 : 1.0
    }

    public override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        theme.backgroundColor = themed { $0.backgroundColor12 }
        contentView.theme.backgroundColor = themed { $0.backgroundColor12 }
        buildUI()
    }

    required public init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func buildUI() {
        contentView.addSubview(titleLabel)
        contentView.addSubview(lineView)

        titleLabel.snp.makeConstraints { make in
            make.left.greaterThanOrEqualToSuperview().offset(16)
            make.right.lessThanOrEqualToSuperview().offset(-16)
            make.center.equalToSuperview()
        }

        lineView.snp.makeConstraints { make in
            make.left.right.equalToSuperview()
            make.bottom.equalToSuperview()
            make.height.equalTo(0.5)
        }
    }
}
