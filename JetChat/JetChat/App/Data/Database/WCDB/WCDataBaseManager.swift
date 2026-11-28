//
//  WCDataBaseManager.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/11/6.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import Foundation
import WCDBSwift


fileprivate struct WCDataBasePath {

    let dbPath: String = {
        let baseURL = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        ).first ?? URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
        return baseURL
            .appendingPathComponent("WCDB", isDirectory: true)
            .appendingPathComponent("JetChat.db", isDirectory: false)
            .path
    }()
}

/// 微信开源 WCDB 数据库单例管理中心，负责数据库初始化、类型安全建表与底层连通性保证。
class WCDataBaseManager: NSObject {

    static let shared = WCDataBaseManager()

    let dataBasePath = URL(fileURLWithPath: WCDataBasePath().dbPath)

    var dataBase: Database?

    private override init() {
        super.init()

        try? FileManager.default.createDirectory(
            at: dataBasePath.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        dataBase = createDb()
    }

    ///创建库
    private func createDb() -> Database {
        appLogInfo("数据库路径：\(dataBasePath.path)")
        return Database(withFileURL: dataBasePath)
    }


    ///创建表
    func createTable<T: TableDecodable>(table: String, of ttype:T.Type) -> Void {
        do {
            try dataBase?.create(table: table, of:ttype)
        } catch let error {
            appLogError("创建数据表失败：\(error.localizedDescription)")
        }
    }


    ///插入
    func insertToDb<T: TableEncodable>(objects: [T], intoTable table: String) -> Void {
        do {
            try dataBase?.insert(objects: objects, intoTable: table)
        } catch let error {
            appLogError("数据库写入失败：\(error.localizedDescription)")
        }
    }

    ///修改
    func updateToDb<T: TableEncodable>(table: String, on propertys:[PropertyConvertible],with object:T,where condition: Condition? = nil) -> Void {
        do {
            try dataBase?.update(table: table, on: propertys, with: object, where: condition)
        } catch let error {
            appLogError("数据库更新失败：\(error.localizedDescription)")
        }
    }

    ///删除
    func deleteFromDb(fromTable: String, where condition: Condition? = nil) -> Void {
        do {
            try dataBase?.delete(fromTable: fromTable, where:condition)
        } catch let error {
            appLogError("数据库删除失败：\(error.localizedDescription)")
        }
    }

    ///查询多个
    func qureyObjectsFromDb<T: TableDecodable>(fromTable: String, cls cName: T.Type, where condition: Condition? = nil, orderBy orderList: [OrderBy]? = nil, limit: Limit? = nil, offset: Offset? = nil) -> [T]? {
        do {
            let allObjects: [T]? = try dataBase?.getObjects(fromTable: fromTable, where: condition, orderBy: orderList, limit: limit, offset: offset)
            return allObjects
        } catch let error {
            appLogError("数据库列表查询失败：\(error.localizedDescription)")
        }
        return nil
    }

    ///查询单个
    func qureyObjectFromDb<T: TableDecodable>(fromTable: String, cls cName: T.Type, where condition: Condition? = nil, orderBy orderList: [OrderBy]? = nil, offset: Offset? = nil) -> T? {
        do {
            let object: T? = try dataBase?.getObject(fromTable: fromTable, where: condition, orderBy: orderList, offset: offset)
            return object
        } catch let error {
            appLogError("数据库单对象查询失败：\(error.localizedDescription)")
        }
        return nil
    }

    /// 对指定列执行整数求和。
    /// - Parameters:
    ///   - table: 数据表名称。
    ///   - column: 需要聚合的列表达式。
    ///   - condition: 可选过滤条件。
    /// - Returns: 聚合结果；查询失败时返回零。
    func sum(fromTable table: String, column: ColumnResultConvertible, where condition: Condition? = nil) -> Int {
        do {
            let value = try dataBase?.getValue(
                on: column,
                fromTable: table,
                where: condition
            )
            return Int(value?.int64Value ?? 0)
        } catch let error {
            appLogError("数据库聚合查询失败：\(error.localizedDescription)")
            return 0
        }
    }

    ///删除数据表
    func dropTable(table: String) -> Void {
        do {
            try dataBase?.drop(table: table)
        } catch let error {
            appLogError("删除数据表失败：\(error.localizedDescription)")
        }
    }

    /// 删除所有与该数据库相关的文件
    func removeDbFile() -> Void {
        do {
            try dataBase?.close(onClosed: {
                try dataBase?.removeFiles()
            })
        } catch let error {
            appLogError("关闭数据库失败：\(error.localizedDescription)")
        }
    }

}
