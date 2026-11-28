//
//  CommentInfo.swift
//  JetChat
//
//  Created by Jett on 2022/4/28.
//  Copyright © 2022 Jett. All rights reserved.
//

import UIKit
import SmartCodable

/// 朋友圈评论实体模型，记录评论发布者、头像与文本正文。
class CommentInfo: SmartCodable {

    var user_id: Int = 0
    var person: String = ""
    var comment: String = ""
    var avatar_url: String = ""
    var reply: String?

    required init() { }
}

extension CommentInfo: Equatable {

    static func == (lhs: CommentInfo, rhs: CommentInfo) -> Bool {
        return (lhs.comment == rhs.comment) && (lhs.user_id == rhs.user_id)
    }
}
