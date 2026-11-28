//
//  AppContainer.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation

/// 全局依赖注入容器协议
public protocol AppContainerType {
    var contactRepository: ContactRepositoryType { get }
    var conversationRepository: ConversationRepositoryType { get }
    var messageRepository: MessageRepositoryType { get }
    var groupRepository: GroupRepositoryType { get }
    var momentRepository: MomentRepositoryType { get }
}

/// 默认全局依赖注入容器，在应用启动阶段组装所有仓储与底层实现
public final class AppContainer: AppContainerType {

    public static let shared = AppContainer()

    public lazy var contactRepository: ContactRepositoryType = WCDBContactRepository()
    public lazy var conversationRepository: ConversationRepositoryType = WCDBConversationRepository()
    public lazy var messageRepository: MessageRepositoryType = WCDBMessageRepository()
    public lazy var groupRepository: GroupRepositoryType = WCDBGroupRepository()
    public lazy var momentRepository: MomentRepositoryType = LocalMomentRepository()

    public init() { }
}
