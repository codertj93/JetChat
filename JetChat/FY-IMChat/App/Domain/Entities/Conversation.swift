//
//  Conversation.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation

/// 纯 Swift 领域实体：会话快照
public struct Conversation: Identifiable, Codable, Sendable, Equatable {
    public var id: Int { chatId }
    public let chatId: Int
    public let title: String
    public let subtitle: String
    public let avatar: String
    public let lastTimestamp: String
    public let unreadCount: Int
    public let chatType: Int // 1: 单聊, 2: 群聊
    public let latestMessageType: MessageType

    public init(
        chatId: Int,
        title: String,
        subtitle: String,
        avatar: String,
        lastTimestamp: String,
        unreadCount: Int = 0,
        chatType: Int = 1,
        latestMessageType: MessageType = .text
    ) {
        self.chatId = chatId
        self.title = title
        self.subtitle = subtitle
        self.avatar = avatar
        self.lastTimestamp = lastTimestamp
        self.unreadCount = unreadCount
        self.chatType = chatType
        self.latestMessageType = latestMessageType
    }
}
