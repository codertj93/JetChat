//
//  DatabaseProvider.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import WCDBSwift

/// 统一类型安全 WCDB 数据库服务提供者。
/// 保持既有数据库结构与表名 100% 兼容，统一在串行队列调度执行。
public final class DatabaseProvider {

    public static let shared = DatabaseProvider()

    public static let chatTable = "chatTable"
    public static let messageTable = "messageTable"
    public static let sessionTable = "sessionTable"

    public static var chat: String { return chatTable }
    public static var message: String { return messageTable }
    public static var session: String { return sessionTable }

    private let database: Database
    private let queue = DispatchQueue(label: "com.jetchat.database.queue", qos: .userInitiated)

    public init() {
        // 统一使用 WCDataBaseManager 单例数据库，杜绝大小写目录碰撞导致的 EEXIST(259) 异常并保证数据一致性
        self.database = WCDataBaseManager.shared.dataBase ?? Database(withFileURL: WCDataBaseManager.shared.dataBasePath)
        createTablesIfNeeded()
    }

    private func createTablesIfNeeded() {
        do {
            try database.create(table: Self.chatTable, of: MessageChatModel.self)
            try database.create(table: Self.messageTable, of: MessageItem.self)
            try database.create(table: Self.sessionTable, of: MessageItem.self)
            // 建立高频外键索引，将会话消息全表扫描 (O(N)) 优化为 B-Tree 索引检索 (O(log N))
            try database.create(index: "idx_message_chatId", with: [MessageItem.Properties.chatId], forTable: Self.messageTable)
            try database.create(index: "idx_session_chatId", with: [MessageItem.Properties.chatId], forTable: Self.sessionTable)
            try database.create(index: "idx_chat_uid", with: [MessageChatModel.Properties.uid], forTable: Self.chatTable)
        } catch {
            AppLogger.database.error("建表或建索引失败：\(error.localizedDescription)")
        }
    }

    /// 在数据库专用串行队列同步读写
    public func performSync<T>(_ block: (Database) throws -> T) rethrows -> T {
        return try queue.sync {
            return try block(database)
        }
    }

    /// 在数据库专用串行队列异步操作
    public func performAsync(_ block: @escaping (Database) -> Void) {
        queue.async {
            block(self.database)
        }
    }
}
