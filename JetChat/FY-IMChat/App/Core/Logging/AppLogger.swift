//
//  AppLogger.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import OSLog

/// 统一结构化日志门面，采用 Apple 官方 `OSLog` 高性能零损耗日志方案。
public enum AppLogger {
    
    private static let subsystem = Bundle.main.bundleIdentifier ?? "com.jetchat.ios"

    /// 应用生命周期与全局配置日志
    public static let app = Logger(subsystem: subsystem, category: "App")

    /// UI 与转场路由日志
    public static let ui = Logger(subsystem: subsystem, category: "UI")

    /// 本地数据库与持久化日志
    public static let database = Logger(subsystem: subsystem, category: "Database")

    /// 聊天与即时通讯核心业务日志
    public static let chat = Logger(subsystem: subsystem, category: "Chat")

    /// 朋友圈多媒体日志
    public static let moments = Logger(subsystem: subsystem, category: "Moments")

    /// 网络与外部交互日志
    public static let network = Logger(subsystem: subsystem, category: "Network")
}
