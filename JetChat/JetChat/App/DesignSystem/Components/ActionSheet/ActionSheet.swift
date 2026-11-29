//
//  ActionSheet.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/2/28.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import SnapKit
import SwiftTheme

public class ActionSheet: BottomPopupViewController {

    // MARK: - Properties

    public var textFont: UIFont? {
        didSet {
            guard let font = textFont else { return }
            titleFont = font
            tableView.reloadData()
        }
    }

    public var cancelTextFont: UIFont? {
        didSet {
            guard let font = cancelTextFont else { return }
            cancelBtn.titleLabel?.font = font
        }
    }

    public var textColor: UIColor?

    public var cancelTextColor: UIColor? {
        didSet {
            guard let titleColor = cancelTextColor else { return }
            cancelBtn.setTitleColor(titleColor, for: .normal)
        }
    }

    public var handler: ((_ index: Int) -> Void)?

    private var titleFont: UIFont?
    private var dataSource: [String] = []
    private var isShowCancel: Bool = true
    private let cellHeight: CGFloat = 54
    private let bottomSpace: CGFloat = 6
    private let cancelHeight: CGFloat = 50
    private let bottomSafeHeight: CGFloat = 34

    private var tableHeight: CGFloat {
        return CGFloat(dataSource.count) * cellHeight
    }

    private lazy var cancelBtn: UIButton = {
        let button = UIButton(type: .custom)
        button.frame = CGRect(x: 0, y: bottomSpace, width: kScreenW, height: cancelHeight)
        button.setTitle(AppStrings.cancel, for: .normal)
        button.titleLabel?.font = .PingFangRegular(16)
        button.titleLabel?.textAlignment = .center
        button.contentHorizontalAlignment = .center
        button.theme.titleColor(from: themed { $0.mainTextColor2 }, for: .normal)
        button.addTarget(self, action: #selector(dismissAction), for: .touchUpInside)
        button.theme.backgroundColor = themed { $0.backgroundColor12 }
        return button
    }()

    private lazy var footerBtnView: UIView = {
        let height = bottomSpace + cancelHeight
        let footerView = UIView(frame: CGRect(x: 0, y: 0, width: kScreenW, height: height))
        footerView.theme.backgroundColor = themed { $0.backgroundColor2 }
        footerView.addSubview(cancelBtn)
        return footerView
    }()

    private lazy var tableView: UITableView = {
        let table = UITableView(frame: CGRect(x: 0, y: 0, width: kScreenW, height: tableHeight))
        table.delegate = self
        table.dataSource = self
        table.bounces = false
        table.isScrollEnabled = false
        table.separatorStyle = .none
        table.tableFooterView = UIView()
        table.estimatedSectionHeaderHeight = 0
        table.estimatedSectionFooterHeight = 0
        table.theme.backgroundColor = themed { $0.backgroundColor2 }
        table.register(ActionSheetCell.self, forCellReuseIdentifier: "ActionSheetCell")
        return table
    }()

    // MARK: - Initializer

    public required init(isShowCancel: Bool = false, actionTitles: [String]) {
        self.dataSource = actionTitles
        self.isShowCancel = isShowCancel
        super.init(nibName: nil, bundle: nil)
    }

    public required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public override func viewDidLoad() {
        super.viewDidLoad()
        buildUI()
    }

    private func buildUI() {
        view.theme.backgroundColor = themed { $0.backgroundColor2 }
        if isShowCancel {
            tableView.tableFooterView = footerBtnView
        }

        view.addSubview(tableView)
        tableView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        tableView.reloadData()
    }

    public override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let width = view.bounds.width
        if footerBtnView.bounds.width != width {
            footerBtnView.frame.size.width = width
            cancelBtn.frame.size.width = width
            if isShowCancel {
                tableView.tableFooterView = footerBtnView
            }
        }
    }

    // MARK: - BottomPopup Attributes

    public override var popupHeight: CGFloat {
        makePopHeight()
    }

    public override var popupTopCornerRadius: CGFloat { 12 }
    public override var popupPresentDuration: Double { 0.25 }
    public override var popupDismissDuration: Double { 0.25 }
    public override var popupShouldDismissInteractivelty: Bool { true }
    public override var popupDimmingViewAlpha: CGFloat { 0.4 }

    private func makePopHeight() -> CGFloat {
        if isShowCancel {
            return tableHeight + footerBtnView.height + bottomSafeHeight
        } else {
            return tableHeight + bottomSafeHeight
        }
    }

    @objc private func dismissAction() {
        dismiss(animated: true, completion: nil)
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate

extension ActionSheet: UITableViewDataSource, UITableViewDelegate {

    public func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return dataSource.count
    }

    public func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "ActionSheetCell", for: indexPath) as? ActionSheetCell else {
            return UITableViewCell()
        }
        if dataSource.count > indexPath.row {
            cell.textColor = textColor
            cell.titleFont = titleFont
            cell.title = dataSource[indexPath.row]
            if indexPath.row == dataSource.count - 1 {
                cell.hideLine = true
            }
        }
        return cell
    }

    public func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return cellHeight
    }

    public func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if dataSource.count > indexPath.row {
            handler?(indexPath.row)
        }
        dismissAction()
    }
}
