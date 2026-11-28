//
//  MessageBaseModel.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/11/20.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import WCDBSwift
import HandyJSON

/// 聊天基础数据模型基类，提供统一的 JSON 序列化与反序列化支撑。
class MessageBaseModel: NSObject, HandyJSON {

    required override init() { }
}
