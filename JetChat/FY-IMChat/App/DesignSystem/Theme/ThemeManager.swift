//
//  ThemeManager.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit
import SwiftTheme

/// 设计系统主题管理器（基于 SwiftTheme）
public final class AppThemeManager {

    public static let shared = AppThemeManager()

    public enum Mode: Int, CaseIterable {
        case system = 0
        case light = 1
        case dark = 2

        public var title: String {
            switch self {
            case .system: return "跟随系统"
            case .light: return "白天模式"
            case .dark: return "黑夜模式"
            }
        }
    }

    private let themeKey = "kJetChatThemeSelectionKey"

    public var currentMode: Mode {
        get {
            let saved = UserDefaults.standard.integer(forKey: themeKey)
            return Mode(rawValue: saved) ?? .system
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: themeKey)
            apply(mode: newValue)
        }
    }

    public func setupInitialTheme() {
        apply(mode: currentMode)
    }

    public func apply(mode: Mode) {
        switch mode {
        case .system:
            let isDark = UITraitCollection.current.userInterfaceStyle == .dark
            AppThemeManager.applyPalette(isDark: isDark)
        case .light:
            AppThemeManager.applyPalette(isDark: false)
        case .dark:
            AppThemeManager.applyPalette(isDark: true)
        }
    }

    private static func applyPalette(isDark: Bool) {
        if isDark {
            FYThemeCenter.shared.saveSelectionTheme(mode: .dark)
        } else {
            FYThemeCenter.shared.saveSelectionTheme(mode: .light)
        }
    }
}
