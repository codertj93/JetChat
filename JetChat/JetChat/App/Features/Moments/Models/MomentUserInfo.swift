//
//  MomentUserInfo.swift
//  JetChat
//
//  Created by Jett on 2022/4/28.
//  Copyright © 2022 Jett. All rights reserved.
//

import UIKit
import SmartCodable
import IGListDiffKit

/// 朋友圈用户信息模型，包含用户 ID、头像 URL、背景大图与昵称。
class MomentUserInfo: SmartCodable {

    /// 用户个人id
    var user_id: Int = 0
    /// 顶部背景图片
    var background_url: String = ""
    /// 用户个人头像
    var avatar_url: String = ""
    /// 用户个人昵称
    var user_name: String = ""

    required init() { }
}

extension MomentUserInfo: ListDiffable {

    func diffIdentifier() -> NSObjectProtocol {
        return user_id as NSObjectProtocol
    }

    func isEqual(toDiffableObject object: ListDiffable?) -> Bool {
        if self === object { return true }
        guard let object = object as? MomentUserInfo else { return false }
        return user_id == object.user_id
    }
}

extension MomentUserInfo: Equatable {

    static func == (lhs: MomentUserInfo, rhs: MomentUserInfo) -> Bool {
        return lhs.isEqual(toDiffableObject: rhs)
    }
}
