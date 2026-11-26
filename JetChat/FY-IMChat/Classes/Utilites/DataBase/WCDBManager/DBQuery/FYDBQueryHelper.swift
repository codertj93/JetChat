//
//  FYDBQueryHelper.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2019/11/27.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import WCDBSwift

class FYDBQueryHelper: NSObject {

    /// 操作单利
    static let shared = FYDBQueryHelper.init()

    override init() {
        super.init()
    }

    // MARK: - 消息缓存处理

    /// 添加当前消息（同步维护 sessionTable 快照）
    /// - Parameter object: 消息实体
    func insertFromMessage(_ object: FYMessageItem) {
        WCDataBaseManager.shared.insertToDb(objects: [object], intoTable: kTABLE.message)
        if let chatId = object.chatId {
            syncSessionSnapshot(forChatId: chatId, latestMessage: object)
        }
    }

    /// 同步维护指定会话的最后一条消息快照到 sessionTable
    private func syncSessionSnapshot(forChatId chatId: Int, latestMessage: FYMessageItem? = nil) {
        let query = FYMessageItem.Properties.chatId == chatId
        if let msg = latestMessage ?? WCDataBaseManager.shared.qureyObjectFromDb(
            fromTable: kTABLE.message,
            cls: FYMessageItem.self,
            where: query,
            orderBy: [FYMessageItem.Properties.messageId.asOrder(by: .descending)]
        ) {
            let chat = qureyFromChatId(chatId)
            let snapshot = FYMessageItem()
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

            WCDataBaseManager.shared.deleteFromDb(fromTable: kTABLE.session, where: query)
            WCDataBaseManager.shared.insertToDb(objects: [snapshot], intoTable: kTABLE.session)
        } else {
            WCDataBaseManager.shared.deleteFromDb(fromTable: kTABLE.session, where: query)
        }
    }

    /// 查询对应的消息列表
    /// - Parameter chatId: 会话id
    func qureyFromMessagesWithChatId(_ chatId: Int) -> [FYMessageItem] {
        let query = FYMessageItem.Properties.chatId == chatId
        return WCDataBaseManager.shared.qureyObjectsFromDb(
            fromTable: kTABLE.message,
            cls: FYMessageItem.self,
            where: query,
            orderBy: [FYMessageItem.Properties.messageId.asOrder(by: .ascending)]
        ) ?? []
    }

    /// 删除单个消息
    /// - Parameter messageId: 消息id
    func deleteFromMessageId(_ messageId: Int) {
        let existing = queryMessageWithMsgId(messageId)
        let query = FYMessageItem.Properties.messageId == messageId
        WCDataBaseManager.shared.deleteFromDb(fromTable: kTABLE.message, where: query)
        if let chatId = existing?.chatId {
            syncSessionSnapshot(forChatId: chatId)
        }
    }


    /// 更新某个聊天体
    /// - Parameters:
    ///   - chat: 聊天会话模型
    ///   - uid: 会话uid
    func updateChatWithMsgId(_ chat: FYMessageChatModel, messageId uid: Int) {
        updateFromChatModel(chat, uid: uid)
    }

    /// 更新单个消息
    /// - Parameter messageId: 消息id
    func updateMessageWithMsgId(message: FYMessageItem, messageId: Int) {
        let query = FYMessageItem.Properties.messageId == messageId
        WCDataBaseManager.shared.updateToDb(table: kTABLE.message, on: FYMessageItem.Properties.all, with: message, where: query)
        if let chatId = message.chatId {
            syncSessionSnapshot(forChatId: chatId)
        }
    }

    /// 批量更新会话内对方消息的备注昵称（单条 SQL 更新替代循环）
    func updatePeerMessagesNickName(_ nickName: String, forChatId chatId: Int) {
        let sample = FYMessageItem()
        sample.nickName = nickName
        let condition = FYMessageItem.Properties.chatId == chatId && FYMessageItem.Properties.sendType == 1
        WCDataBaseManager.shared.updateToDb(
            table: kTABLE.message,
            on: [FYMessageItem.Properties.nickName],
            with: sample,
            where: condition
        )
        syncSessionSnapshot(forChatId: chatId)
    }

    /// 查询单个消息
    /// - Parameter messageId: 消息id
    func queryMessageWithMsgId(_ messageId: Int) -> FYMessageItem? {
        let query = FYMessageItem.Properties.messageId == messageId
        return WCDataBaseManager.shared.qureyObjectFromDb(fromTable: kTABLE.message, cls: FYMessageItem.self, where: query)
    }

    /// 根据聊天类型删除消息列表
    /// - Parameter chatType: （聊天类型：1：单聊；2：群聊）
    func deleteFromMessagesWithType(_ chatType: Int) {
        let query = FYMessageItem.Properties.chatType == chatType
        WCDataBaseManager.shared.deleteFromDb(fromTable: kTABLE.message, where: query)
        WCDataBaseManager.shared.deleteFromDb(fromTable: kTABLE.session, where: query)
    }

    /// 删除对应的消息列表
    /// - Parameter chatId: 会话id
    func deleteFromMesssageWithId(_ chatId: Int) {
        let query = FYMessageItem.Properties.chatId == chatId
        WCDataBaseManager.shared.deleteFromDb(fromTable: kTABLE.message, where: query)
        WCDataBaseManager.shared.deleteFromDb(fromTable: kTABLE.session, where: query)
    }


    /// 查询当前的消息会话列表。
    ///
    /// `sessionTable` 已保存每个会话的最新消息快照，因此这里只执行两次批量查询，
    /// 避免会话数量增长后产生 N+1 次数据库访问。
    func qureyFromLastSesstions() -> [FYMessageItem] {
        var chatsById: [Int: FYMessageChatModel] = [:]
        for chat in queryFromAllChats() {
            guard let chatId = chat.uid else { continue }
            chatsById[chatId] = chat
        }

        let sessions = WCDataBaseManager.shared.qureyObjectsFromDb(
            fromTable: kTABLE.session,
            cls: FYMessageItem.self
        ) ?? []

        return sessions
            .compactMap { session -> (item: FYMessageItem, timestamp: TimeInterval)? in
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
            fromTable: kTABLE.chat,
            column: FYMessageChatModel.Properties.unReadCount.sum()
        )
    }

    // MARK: - 用户或者群列表缓存处理

    /// 添加聊天用户或者群
    /// - Parameter chat: 用户或者群
    func insertFromChat(_ chat: FYMessageChatModel) {
        WCDataBaseManager.shared.insertToDb(objects: [chat], intoTable:kTABLE.chat)
    }


    /// 更新好友群信息
    /// - Parameters:
    ///   - chat: 好友或者群
    ///   - uid: 好友或群id
    func updateFromChatModel(_ chat: FYMessageChatModel, uid: Int) {
        let query = FYMessageChatModel.Properties.uid == uid
        WCDataBaseManager.shared.updateToDb(table: kTABLE.chat, on: FYMessageChatModel.Properties.all, with: chat, where: query)
    }

    /// 原子清空所有会话未读数，避免会话数量增加后逐条更新。
    func clearAllUnreadCounts() {
        let sample = FYMessageChatModel()
        sample.unReadCount = 0
        WCDataBaseManager.shared.updateToDb(
            table: kTABLE.chat,
            on: [FYMessageChatModel.Properties.unReadCount],
            with: sample,
            where: FYMessageChatModel.Properties.unReadCount > 0
        )
    }

    /// 删除所有单聊用户或者群聊
    /// - Parameter chatType: （聊天类型：1：单聊；2：群聊）
    func deleteFromChatsWithType(_ chatType: Int) {
        let query = FYMessageChatModel.Properties.chatType == chatType
        WCDataBaseManager.shared.deleteFromDb(fromTable: kTABLE.chat, where: query)
    }

    /// 删除单个好友或者群
    /// - Parameter uid: 好友或群id
    func deleteFromChatWithId(_ uid: Int) {
        let query = FYMessageChatModel.Properties.uid == uid
        WCDataBaseManager.shared.deleteFromDb(fromTable: kTABLE.chat, where: query)
    }


    /// 查询当前好友或者群列表
    /// - Parameter chatType: 聊天类型
    func qureyFromChatsWithType(_ chatType: Int) -> [FYMessageChatModel] {
        let query = FYMessageChatModel.Properties.chatType == chatType
        return WCDataBaseManager.shared.qureyObjectsFromDb(fromTable: kTABLE.chat, cls: FYMessageChatModel.self, where: query) ?? []
    }

    /// 查询当前所有好友或者群列表
    func queryFromAllChats() -> [FYMessageChatModel] {
        return WCDataBaseManager.shared.qureyObjectsFromDb(fromTable: kTABLE.chat, cls: FYMessageChatModel.self) ?? []
    }

    /// 根据uid查询当前好友所有聊天记录
    func queryChatFromAllChats(_ uid: Int) -> [FYMessageChatModel] {
        let query = FYMessageChatModel.Properties.uid == uid
        return WCDataBaseManager.shared.qureyObjectsFromDb(fromTable: kTABLE.chat, cls: FYMessageChatModel.self, where: query) ?? []
    }


    /// 查询单个好友或者群
    /// - Parameter uid: 好友或群ID
    func qureyFromChatId(_ uid: Int) -> FYMessageChatModel {
        let query = FYMessageChatModel.Properties.uid == uid
        return WCDataBaseManager.shared.qureyObjectFromDb(fromTable: kTABLE.chat, cls: FYMessageChatModel.self, where: query) ?? FYMessageChatModel()
    }

}
