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

    private let database: Database
    private let queue = DispatchQueue(label: "com.jetchat.database.queue", qos: .userInitiated)

    public init() {
        guard let docDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            fatalError("无法获取沙盒 Document 目录")
        }
        let dbURL = docDir.appendingPathComponent("wcdb").appendingPathComponent("FY-JetChat.db")
        let dbDir = dbURL.deletingLastPathComponent()
        if !FileManager.default.fileExists(atPath: dbDir.path) {
            try? FileManager.default.createDirectory(at: dbDir, withIntermediateDirectories: true)
        }
        
        self.database = Database(withFileURL: dbURL)
        createTablesIfNeeded()
    }

    private func createTablesIfNeeded() {
        do {
            try database.create(table: Self.chatTable, of: FYMessageChatModel.self)
            try database.create(table: Self.messageTable, of: FYMessageItem.self)
            try database.create(table: Self.sessionTable, of: FYMessageItem.self)
        } catch {
            AppLogger.database.error("建表失败：\(error.localizedDescription)")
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
