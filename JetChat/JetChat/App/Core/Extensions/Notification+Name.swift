//
//  Notification+Name.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/10/10.
//  Copyright © 2019 Jett. All rights reserved.
//

import Foundation

// MARK: - NSNotification.Name 常量定义

extension NSNotification.Name {

    /// 主题更改通知
    public static let themeDidChange = Notification.Name("themeDidChangeNotification")

    /// 刷新消息列表通知
    public static let needRefreshSessionList = Notification.Name("needRefreshSessionListNotification")

    /// 刷新群聊/好友信息列表通知
    public static let needRefreshChatInfoList = Notification.Name("needRefreshChatInfoListNotification")

    /// 系统主题外观模式改变通知
    public static let traitCollectionDidChange = Notification.Name("traitCollectionDidChangeNotification")
}

// MARK: - NotificationCenter 便捷扩展

extension NotificationCenter {

    /// 快捷发送通知
    public static func postNoti(_ name: NSNotification.Name, object: Any? = nil) {
        self.default.post(name: name, object: object)
    }

    /// 快捷发送带 UserInfo 的通知
    public static func postNotiWithUserInfo(_ name: NSNotification.Name, object: Any? = nil, userInfo: [AnyHashable: Any] = [:]) {
        self.default.post(name: name, object: object, userInfo: userInfo)
    }

    /// 注册闭包观察者并返回自动管理 Token
    public func observe(name: NSNotification.Name?, object: Any? = nil, queue: OperationQueue? = .main, using block: @escaping (Notification) -> Void) -> NotificationToken {
        let token = addObserver(forName: name, object: object, queue: queue, using: block)
        return NotificationToken(notificationCenter: self, token: token)
    }
}

/// NotificationCenter 观察者 Token 管理器，在生命周期结束时自动注销通知监听。
public final class NotificationToken: NSObject {
    private let notificationCenter: NotificationCenter
    private let token: Any

    public init(notificationCenter: NotificationCenter = .default, token: Any) {
        self.notificationCenter = notificationCenter
        self.token = token
    }

    deinit {
        notificationCenter.removeObserver(token)
    }
}
