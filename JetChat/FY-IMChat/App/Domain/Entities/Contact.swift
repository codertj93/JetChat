//
//  Contact.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation

/// 纯 Swift 领域实体：联系人/好友
public struct Contact: Identifiable, Codable, Sendable, Equatable {
    public let id: Int
    public var name: String
    public var nickName: String
    public var avatar: String
    public var isShowName: Bool
    public var chatType: Int // 1: 单聊, 2: 群聊

    public var displayName: String {
        return nickName.isBlank ? name : nickName
    }

    public init(
        id: Int,
        name: String,
        nickName: String = "",
        avatar: String = "",
        isShowName: Bool = false,
        chatType: Int = 1
    ) {
        self.id = id
        self.name = name
        self.nickName = nickName
        self.avatar = avatar
        self.isShowName = isShowName
        self.chatType = chatType
    }
}
