//
//  DesignTokens.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit

/// 视觉设计 Token
public enum DesignTokens {

    public enum Spacing {
        public static let xs: CGFloat = 4
        public static let sm: CGFloat = 8
        public static let md: CGFloat = 12
        public static let lg: CGFloat = 16
        public static let xl: CGFloat = 20
        public static let xxl: CGFloat = 24
    }

    public enum CornerRadius {
        public static let sm: CGFloat = 4
        public static let md: CGFloat = 8
        public static let lg: CGFloat = 12
        public static let bubble: CGFloat = 6
    }

    public enum Typography {
        public static let title: UIFont = .systemFont(ofSize: 17, weight: .semibold)
        public static let body: UIFont = .systemFont(ofSize: 16, weight: .regular)
        public static let secondary: UIFont = .systemFont(ofSize: 14, weight: .regular)
        public static let caption: UIFont = .systemFont(ofSize: 12, weight: .regular)
    }
}
