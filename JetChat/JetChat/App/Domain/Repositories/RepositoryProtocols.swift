//
//  RepositoryProtocols.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift

/// 联系人仓储协议
public protocol ContactRepositoryType: AnyObject {
    /// 观察好友列表数据流
    func observeContacts() -> Observable<[Contact]>
    /// 根据 ID 查询单个联系人
    func getContact(byId id: Int) -> Observable<Contact?>
    /// 更新联系人备注名
    func updateRemark(id: Int, newRemark: String) -> Observable<Void>
    /// 添加模拟好友
    func addMockContact() -> Observable<Void>
    /// 清空所有联系人
    func clearAllContacts() -> Observable<Void>
}

/// 会话快照仓储协议
public protocol ConversationRepositoryType: AnyObject {
    /// 观察全部会话列表数据流
    func observeConversations() -> Observable<[Conversation]>
    /// 观察未读总数
    func observeTotalUnreadCount() -> Observable<Int>
    /// 标记所有会话为已读
    func markAllAsRead() -> Observable<Void>
    /// 删除某个会话快照
    func deleteConversation(chatId: Int) -> Observable<Void>
}

/// 消息仓储协议
public protocol MessageRepositoryType: AnyObject {
    /// 观察指定会话的消息历史流
    func observeMessages(forChatId chatId: Int) -> Observable<[Message]>
    /// 发送消息（写入数据库并自动更新对应会话快照）
    func sendMessage(_ message: Message) -> Observable<Void>
    /// 转发消息至指定目标
    func forwardMessage(_ message: Message, toChatId targetChatId: Int, chatType: Int) -> Observable<Void>
}

/// 群聊仓储协议
public protocol GroupRepositoryType: AnyObject {
    /// 观察全部群聊列表数据流
    func observeGroups() -> Observable<[Contact]>
    /// 创建模拟群聊
    func addMockGroup() -> Observable<Void>
    /// 清空所有群聊
    func clearAllGroups() -> Observable<Void>
}

/// 朋友圈仓储协议
public protocol MomentRepositoryType: AnyObject {
    /// 分页加载朋友圈列表（page: 1 或 2）
    func loadMoments(page: Int) -> Observable<[Moment]>
    /// 点赞动态
    func likeMoment(momentId: Int, userName: String) -> Observable<Void>
    /// 添加评论
    func addComment(momentId: Int, comment: MomentComment) -> Observable<Void>
    /// 删除动态
    func deleteMoment(momentId: Int) -> Observable<Void>
}
