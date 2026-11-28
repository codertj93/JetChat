//
//  Moment.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation

/// 纯 Swift 领域实体：动态评论
public struct MomentComment: Identifiable, Codable, Sendable, Equatable {
    public var id: String { "\(userId)_\(person)_\(comment)" }
    public let userId: Int
    public let person: String
    public let comment: String
    public let avatarURL: String

    public enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case person
        case comment
        case avatarURL = "avatar_url"
    }

    public init(
        userId: Int = 0,
        person: String,
        comment: String,
        avatarURL: String = ""
    ) {
        self.userId = userId
        self.person = person
        self.comment = comment
        self.avatarURL = avatarURL
    }
}

/// 纯 Swift 领域实体：发布者信息
public struct MomentAuthor: Codable, Sendable, Equatable {
    public let userId: Int
    public let userName: String
    public let avatarURL: String
    public let backgroundURL: String

    public enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case userName = "user_name"
        case avatarURL = "avatar_url"
        case backgroundURL = "background_url"
    }

    public init(
        userId: Int = 0,
        userName: String = "",
        avatarURL: String = "",
        backgroundURL: String = ""
    ) {
        self.userId = userId
        self.userName = userName
        self.avatarURL = avatarURL
        self.backgroundURL = backgroundURL
    }
}

/// 纯 Swift 领域实体：朋友圈动态
public struct Moment: Identifiable, Codable, Sendable, Equatable {
    public let id: Int
    public let authorName: String
    public let authorAvatar: String
    public let content: String
    public let location: String
    public let publishTime: String
    public let imageURLs: [String]
    public var comments: [MomentComment]
    public let userInfo: MomentAuthor?

    public init(
        id: Int,
        authorName: String = "",
        authorAvatar: String = "",
        content: String = "",
        location: String = "",
        publishTime: String = "",
        imageURLs: [String] = [],
        comments: [MomentComment] = [],
        userInfo: MomentAuthor? = nil
    ) {
        self.id = id
        self.authorName = authorName
        self.authorAvatar = authorAvatar
        self.content = content
        self.location = location
        self.publishTime = publishTime
        self.imageURLs = imageURLs
        self.comments = comments
        self.userInfo = userInfo
    }
}
