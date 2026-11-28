//
//  CellDataConfig.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/11/2.
//  Copyright © 2019 Jett. All rights reserved.
//

import HandyJSON
import UIKit

/// 通用 Cell 数据配置包装对象，支持模型与行高自适应参数的传递。
class CellDataConfig: NSObject {
    var title: String?
    var subtitle: String?
    var image: String?
    var isShow: Bool = false

    var targetVC: UIViewController?

    public init(title: String? = "", subtitle: String? = "", image : String? = "", isShow: Bool = false, targetVC: UIViewController? = nil) {
        super.init()

        self.title = title
        self.subtitle = subtitle
        self.image = image

        self.isShow = isShow
        self.targetVC = targetVC
    }
}
