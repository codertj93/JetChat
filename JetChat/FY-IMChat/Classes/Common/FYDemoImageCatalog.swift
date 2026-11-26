//
//  FYDemoImageCatalog.swift
//  FY-JetChat
//
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit

/// 图片渲染语义，用于给失效外链选择对应尺寸和用途的本地示例资源。
enum FYImagePresentationStyle {
    case avatar
    case content
}

/// 演示数据图片解析器。
///
/// 旧版示例数据依赖多个已失效或禁止热链的图片域名。解析器在请求前拦截这些地址，
/// 按原始 URL 稳定映射到本地资源，确保首页、聊天示例和朋友圈在离线环境下仍可完整展示。
enum FYDemoImageCatalog {

    private static let avatarAssets = (1...6).map { "demo_avatar_\($0)" }
    private static let contentAssets = (1...9).map { "demo_moment_\($0)" }

    private static let legacyHosts: Set<String> = [
        "img2.woyaogexing.com",
        "img.duoziwang.com",
        "img-pre.ivsky.com",
        "p1.ifengimg.com",
        "img5.artron.net",
        "www.99zihua.com",
        "n.sinaimg.cn",
        "i7.qhimg.com"
    ]

    /// 返回需要绕过网络请求的本地资源。
    /// - Parameters:
    ///   - rawValue: 原始图片地址。
    ///   - style: 头像或普通内容图片。
    /// - Returns: 可立即展示的本地图片；不需要本地回退时返回 `nil`。
    static func localImage(for rawValue: String, style: FYImagePresentationStyle) -> UIImage? {
        guard !rawValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return fallbackImage(for: rawValue, style: style)
        }

        guard let host = URL(string: rawValue)?.host?.lowercased(),
              legacyHosts.contains(host) else {
            return nil
        }

        return fallbackImage(for: rawValue, style: style)
    }

    /// 网络图片加载失败或地址非法时使用的确定性本地资源。
    static func fallbackImage(for rawValue: String, style: FYImagePresentationStyle) -> UIImage {
        let assets = style == .avatar ? avatarAssets : contentAssets
        let index = stableIndex(for: rawValue, modulo: assets.count)
        guard let image = UIImage(named: assets[index]) else {
            return UIImage(named: style == .avatar ? "ic_avatar_placeholder" : "ic_placeholder") ?? UIImage()
        }
        return image
    }

    private static func stableIndex(for value: String, modulo: Int) -> Int {
        guard modulo > 0 else { return 0 }
        var hash: UInt64 = 14_695_981_039_346_656_037
        for byte in value.utf8 {
            hash ^= UInt64(byte)
            hash &*= 1_099_511_628_211
        }
        return Int(hash % UInt64(modulo))
    }
}
