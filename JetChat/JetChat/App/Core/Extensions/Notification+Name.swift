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
    public static let themeDidChange = Notification.Name("kThemeDidChanged")
    public static let kThemeDidChanged = themeDidChange

    /// 网络状态监听通知
    public static let reachabilityDidChange = Notification.Name("ReachabilityChangedNotification")
    public static let kReachabilityChanged = reachabilityDidChange

    /// 刷新消息列表通知
    public static let needRefreshSessionList = Notification.Name("kNeedRefreshSesstionList")
    public static let kNeedRefreshSesstionList = needRefreshSessionList

    /// 刷新群聊信息列表通知
    public static let needRefreshChatInfoList = Notification.Name("kNeedRefreshChatInfoList")
    public static let kNeedRefreshChatInfoList = needRefreshChatInfoList

    /// 系统主题模式改变通知
    public static let traitCollectionDidChange = Notification.Name("kTraitCollectionDidChange")
    public static let kTraitCollectionDidChange = traitCollectionDidChange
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
