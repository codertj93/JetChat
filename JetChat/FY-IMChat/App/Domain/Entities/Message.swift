//
//  Message.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation

/// 消息类型
public enum MessageType: Int, Codable, Sendable {
    case text = 1
    case image = 2
    case video = 3
}

/// 消息发送方向
public enum MessageDirection: Int, Codable, Sendable {
    case outgoing = 0 // 我方发出
    case incoming = 1 // 对方发出
}

/// 纯 Swift 领域实体：聊天消息
public struct Message: Identifiable, Codable, Sendable, Equatable {
    public let id: Int
    public let chatId: Int
    public let content: String
    public let type: MessageType
    public let direction: MessageDirection
    public let senderName: String
    public let senderAvatar: String
    public let timestamp: String
    public let imageURL: String
    public let videoURL: String
    public let chatType: Int // 1: 单聊, 2: 群聊

    public init(
        id: Int = 0,
        chatId: Int,
        content: String,
        type: MessageType = .text,
        direction: MessageDirection = .outgoing,
        senderName: String = "",
        senderAvatar: String = "",
        timestamp: String = Date().timestampString,
        imageURL: String = "",
        videoURL: String = "",
        chatType: Int = 1
    ) {
        self.id = id
        self.chatId = chatId
        self.content = content
        self.type = type
        self.direction = direction
        self.senderName = senderName
        self.senderAvatar = senderAvatar
        self.timestamp = timestamp
        self.imageURL = imageURL
        self.videoURL = videoURL
        self.chatType = chatType
    }
}
