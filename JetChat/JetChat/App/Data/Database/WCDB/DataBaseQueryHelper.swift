//
//  DataBaseQueryHelper.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/11/27.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import WCDBSwift

/// WCDB 业务辅助查询类，封装聊天、联系人、会话和消息的快捷 SQL 查询与映射逻辑。
class DataBaseQueryHelper: NSObject {

    /// 操作单利
    static let shared = DataBaseQueryHelper.init()

    override init() {
        super.init()
    }

    // MARK: - 消息缓存处理

    /// 添加当前消息（同步维护 sessionTable 快照）
    /// - Parameter object: 消息实体
    func insertFromMessage(_ object: MessageItem) {
        WCDataBaseManager.shared.insertToDb(objects: [object], intoTable: DatabaseProvider.message)
        if let chatId = object.chatId {
            syncSessionSnapshot(forChatId: chatId, latestMessage: object)
        }
    }

    /// 同步维护指定会话的最后一条消息快照到 sessionTable
    private func syncSessionSnapshot(forChatId chatId: Int, latestMessage: MessageItem? = nil) {
        let query = MessageItem.Properties.chatId == chatId
        if let msg = latestMessage ?? WCDataBaseManager.shared.qureyObjectFromDb(
            fromTable: DatabaseProvider.message,
            cls: MessageItem.self,
            where: query,
            orderBy: [MessageItem.Properties.messageId.asOrder(by: .descending)]
        ) {
            let chat = qureyFromChatId(chatId)
            let snapshot = MessageItem()
            snapshot.chatId = chatId
            snapshot.message = msg.message
            snapshot.image = msg.image
            snapshot.video = msg.video
            snapshot.date = msg.date
            snapshot.msgType = msg.msgType
            snapshot.sendType = msg.sendType
            snapshot.name = chat.name ?? msg.name
            snapshot.nickName = chat.nickName ?? msg.nickName
            snapshot.avatar = chat.avatar ?? msg.avatar
            snapshot.chatType = chat.chatType ?? msg.chatType
            snapshot.unReadCount = chat.unReadCount ?? 0

            WCDataBaseManager.shared.deleteFromDb(fromTable: DatabaseProvider.session, where: query)
            WCDataBaseManager.shared.insertToDb(objects: [snapshot], intoTable: DatabaseProvider.session)
        } else {
            WCDataBaseManager.shared.deleteFromDb(fromTable: DatabaseProvider.session, where: query)
        }
    }

    /// 查询对应的消息列表
    /// - Parameter chatId: 会话id
    func qureyFromMessagesWithChatId(_ chatId: Int) -> [MessageItem] {
        let query = MessageItem.Properties.chatId == chatId
        return WCDataBaseManager.shared.qureyObjectsFromDb(
            fromTable: DatabaseProvider.message,
            cls: MessageItem.self,
            where: query,
            orderBy: [MessageItem.Properties.messageId.asOrder(by: .ascending)]
        ) ?? []
    }

    /// 删除单个消息
    /// - Parameter messageId: 消息id
    func deleteFromMessageId(_ messageId: Int) {
        let existing = queryMessageWithMsgId(messageId)
        let query = MessageItem.Properties.messageId == messageId
        WCDataBaseManager.shared.deleteFromDb(fromTable: DatabaseProvider.message, where: query)
        if let chatId = existing?.chatId {
            syncSessionSnapshot(forChatId: chatId)
        }
    }


    /// 更新某个聊天体
    /// - Parameters:
    ///   - chat: 聊天会话模型
    ///   - uid: 会话uid
    func updateChatWithMsgId(_ chat: MessageChatModel, messageId uid: Int) {
        updateFromChatModel(chat, uid: uid)
    }

    /// 更新单个消息
    /// - Parameter messageId: 消息id
    func updateMessageWithMsgId(message: MessageItem, messageId: Int) {
        let query = MessageItem.Properties.messageId == messageId
        WCDataBaseManager.shared.updateToDb(table: DatabaseProvider.message, on: MessageItem.Properties.all, with: message, where: query)
        if let chatId = message.chatId {
            syncSessionSnapshot(forChatId: chatId)
        }
    }

    /// 批量更新会话内对方消息的备注昵称（单条 SQL 更新替代循环）
    func updatePeerMessagesNickName(_ nickName: String, forChatId chatId: Int) {
        let sample = MessageItem()
        sample.nickName = nickName
        let condition = MessageItem.Properties.chatId == chatId && MessageItem.Properties.sendType == 1
        WCDataBaseManager.shared.updateToDb(
            table: DatabaseProvider.message,
            on: [MessageItem.Properties.nickName],
            with: sample,
            where: condition
        )
        syncSessionSnapshot(forChatId: chatId)
    }

    /// 查询单个消息
    /// - Parameter messageId: 消息id
    func queryMessageWithMsgId(_ messageId: Int) -> MessageItem? {
        let query = MessageItem.Properties.messageId == messageId
        return WCDataBaseManager.shared.qureyObjectFromDb(fromTable: DatabaseProvider.message, cls: MessageItem.self, where: query)
    }

    /// 根据聊天类型删除消息列表
    /// - Parameter chatType: （聊天类型：1：单聊；2：群聊）
    func deleteFromMessagesWithType(_ chatType: Int) {
        let query = MessageItem.Properties.chatType == chatType
        WCDataBaseManager.shared.deleteFromDb(fromTable: DatabaseProvider.message, where: query)
        WCDataBaseManager.shared.deleteFromDb(fromTable: DatabaseProvider.session, where: query)
    }

    /// 删除对应的消息列表
    /// - Parameter chatId: 会话id
    func deleteFromMesssageWithId(_ chatId: Int) {
        let query = MessageItem.Properties.chatId == chatId
        WCDataBaseManager.shared.deleteFromDb(fromTable: DatabaseProvider.message, where: query)
        WCDataBaseManager.shared.deleteFromDb(fromTable: DatabaseProvider.session, where: query)
    }


    /// 查询当前的消息会话列表。
    ///
    /// `sessionTable` 已保存每个会话的最新消息快照，因此这里只执行两次批量查询，
    /// 避免会话数量增长后产生 N+1 次数据库访问。
    func qureyFromLastSesstions() -> [MessageItem] {
        var chatsById: [Int: MessageChatModel] = [:]
        for chat in queryFromAllChats() {
            guard let chatId = chat.uid else { continue }
            chatsById[chatId] = chat
        }

        let sessions = WCDataBaseManager.shared.qureyObjectsFromDb(
            fromTable: DatabaseProvider.session,
            cls: MessageItem.self
        ) ?? []

        return sessions
            .compactMap { session -> (item: MessageItem, timestamp: TimeInterval)? in
                guard let chatId = session.chatId, let chat = chatsById[chatId] else {
                    return nil
                }

                session.name = chat.name
                session.nickName = chat.nickName
                session.avatar = chat.avatar
                session.chatType = chat.chatType
                session.unReadCount = chat.unReadCount
                let timestamp = TimeInterval(session.date?.stringToTimeStamp() ?? "0") ?? 0
                return (session, timestamp)
            }
            .sorted { $0.timestamp > $1.timestamp }
            .map { $0.item }
    }


    /// 获取当前的未读消息总数
    func queryFromSesstionsUnReadCount() -> Int {
        WCDataBaseManager.shared.sum(
            fromTable: DatabaseProvider.chat,
            column: MessageChatModel.Properties.unReadCount.sum()
        )
    }

    // MARK: - 用户或者群列表缓存处理

    /// 添加聊天用户或者群
    /// - Parameter chat: 用户或者群
    func insertFromChat(_ chat: MessageChatModel) {
        WCDataBaseManager.shared.insertToDb(objects: [chat], intoTable:DatabaseProvider.chat)
    }


    /// 更新好友群信息
    /// - Parameters:
    ///   - chat: 好友或者群
    ///   - uid: 好友或群id
    func updateFromChatModel(_ chat: MessageChatModel, uid: Int) {
        let query = MessageChatModel.Properties.uid == uid
        WCDataBaseManager.shared.updateToDb(table: DatabaseProvider.chat, on: MessageChatModel.Properties.all, with: chat, where: query)
    }

    /// 原子清空所有会话未读数，避免会话数量增加后逐条更新。
    func clearAllUnreadCounts() {
        let sample = MessageChatModel()
        sample.unReadCount = 0
        WCDataBaseManager.shared.updateToDb(
            table: DatabaseProvider.chat,
            on: [MessageChatModel.Properties.unReadCount],
            with: sample,
            where: MessageChatModel.Properties.unReadCount > 0
        )
    }

    /// 删除所有单聊用户或者群聊
    /// - Parameter chatType: （聊天类型：1：单聊；2：群聊）
    func deleteFromChatsWithType(_ chatType: Int) {
        let query = MessageChatModel.Properties.chatType == chatType
        WCDataBaseManager.shared.deleteFromDb(fromTable: DatabaseProvider.chat, where: query)
    }

    /// 删除单个好友或者群
    /// - Parameter uid: 好友或群id
    func deleteFromChatWithId(_ uid: Int) {
        let query = MessageChatModel.Properties.uid == uid
        WCDataBaseManager.shared.deleteFromDb(fromTable: DatabaseProvider.chat, where: query)
    }


    /// 查询当前好友或者群列表
    /// - Parameter chatType: 聊天类型
    func qureyFromChatsWithType(_ chatType: Int) -> [MessageChatModel] {
        let query = MessageChatModel.Properties.chatType == chatType
        return WCDataBaseManager.shared.qureyObjectsFromDb(fromTable: DatabaseProvider.chat, cls: MessageChatModel.self, where: query) ?? []
    }

    /// 查询当前所有好友或者群列表
    func queryFromAllChats() -> [MessageChatModel] {
        return WCDataBaseManager.shared.qureyObjectsFromDb(fromTable: DatabaseProvider.chat, cls: MessageChatModel.self) ?? []
    }

    /// 根据uid查询当前好友所有聊天记录
    func queryChatFromAllChats(_ uid: Int) -> [MessageChatModel] {
        let query = MessageChatModel.Properties.uid == uid
        return WCDataBaseManager.shared.qureyObjectsFromDb(fromTable: DatabaseProvider.chat, cls: MessageChatModel.self, where: query) ?? []
    }


    /// 查询单个好友或者群
    /// - Parameter uid: 好友或群ID
    func qureyFromChatId(_ uid: Int) -> MessageChatModel {
        let query = MessageChatModel.Properties.uid == uid
        return WCDataBaseManager.shared.qureyObjectFromDb(fromTable: DatabaseProvider.chat, cls: MessageChatModel.self, where: query) ?? MessageChatModel()
    }

}
