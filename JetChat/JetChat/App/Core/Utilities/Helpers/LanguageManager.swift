//
//  LanguageManager.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/3/4.
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit
import Foundation
import Localize_Swift

/// 支持的多语言环境
public enum AppLanguage: String, CaseIterable {
    /// 英文
    case english = "en"
    /// 简体中文
    case chinese = "zh-Hans"

    /// 语言展示标题
    public var title: String {
        switch self {
        case .english:
            return AppStrings.settingsLanguageEnglish
        case .chinese:
            return AppStrings.settingsLanguageChinese
        }
    }

    /// 获取原始显示文案
    public func getLanguageRaw() -> String {
        switch self {
        case .english:
            return "English"
        case .chinese:
            return "简体中文"
        }
    }

    /// 服务端接口语言代码
    public func serverLanguage() -> String {
        switch self {
        case .english:
            return "en"
        default:
            return "cn"
        }
    }
}

/// 多语言国际化配置管理类，负责本地语言环境读取、语言切换与动态刷新。
public final class LanguageManager: NSObject {

    /// 单例实例
    public static let manager = LanguageManager()

    /// 当前已选语言
    public var selectedLanguage: AppLanguage? = .chinese

    /// 当前所有支持语言标题列表
    public var currentLanguages: [String] {
        return [AppStrings.settingsLanguageChinese, AppStrings.settingsLanguageEnglish]
    }

    private override init() {
        super.init()
    }

    /// 初始化语言配置
    public func initConfig() {
        let languageCode = Localize.defaultLanguage()
        let language = UserDefaults.standard.string(forKey: kAppLanguageUserDefaultsKey) ?? languageCode
        let appLang = AppLanguage(rawValue: language) ?? .chinese
        self.selectedLanguage = appLang
        Localize.setCurrentLanguage(appLang.rawValue)
    }

    /// 切换语言
    /// - Parameter languageType: 目标语言类型
    public func setCurrentLanguage(_ languageType: AppLanguage) {
        if languageType == self.selectedLanguage {
            return
        }

        UserDefaults.standard.set(languageType.rawValue, forKey: kAppLanguageUserDefaultsKey)
        self.selectedLanguage = languageType
        Localize.setCurrentLanguage(languageType.rawValue)
        // 注意：根据架构规范，不重置根控制器，依靠响应式通知机制驱动现有UI视图与数据就地刷新
    }
}

// MARK: - String Localization Extension

extension String {

    /// 极其简捷的多语言属性访问器：直接 `"common_confirm".localized`，省去方法调用括号 `()`
    public var localized: String {
        return localizedString()
    }

    /// 优化的国际化语言读取方法（直接使用标准英文语义 Key 查询当前语言包）
    /// - Parameter tableName: 资源表名，默认 nil（Localizable.strings）
    /// - Returns: 对应语言的本地化文案
    public func localizedString(using tableName: String? = nil) -> String {
        let currentLang = Localize.currentLanguage()
        if let path = Bundle.main.path(forResource: currentLang, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            return bundle.localizedString(forKey: self, value: nil, table: tableName)
        }
        return Bundle.main.localizedString(forKey: self, value: nil, table: tableName)
    }
}
