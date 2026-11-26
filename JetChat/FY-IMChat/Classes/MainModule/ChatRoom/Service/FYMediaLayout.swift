//
//  FYMediaLayout.swift
//  FY-JetChat
//
//  Copyright © 2026 Jett. All rights reserved.
//

import ImageIO
import UIKit

/// 聊天媒体气泡布局计算器。
///
/// 原图尺寸只读取一次并缓存，避免在 `heightForRowAt` 和 Cell 布局阶段重复解码大图。
enum FYMediaLayout {

    private static let fallbackAspectRatio: CGFloat = 3.0 / 4.0
    private static let dimensionCache = NSCache<NSString, NSNumber>()

    /// 根据媒体封面或原图 URL 计算保持原始宽高比的展示尺寸。
    /// - Parameters:
    ///   - imageURL: 图片地址或视频封面地址。
    ///   - availableWidth: 聊天列表可用宽度。
    /// - Returns: 已限制最大尺寸但未改变宽高比的最终尺寸。
    static func displaySize(imageURL: String?, availableWidth: CGFloat) -> CGSize {
        let widthLimit = min(
            max(160, availableWidth * 0.62),
            isIPhoneDuoUnfolded ? 340 : 260
        )
        let heightLimit: CGFloat = min(320, max(240, availableWidth * 0.88))
        let ratio = min(2.8, max(0.35, aspectRatio(for: imageURL)))

        var width = widthLimit
        var height = width / ratio
        if height > heightLimit {
            height = heightLimit
            width = height * ratio
        }

        return CGSize(width: floor(width), height: floor(height))
    }

    /// 计算媒体消息的整行高度，与 Cell 内部约束保持一致。
    static func rowHeight(mediaHeight: CGFloat, sendType: Int?) -> CGFloat {
        let topOffset: CGFloat = sendType == 0 ? 58 : 83
        return topOffset + mediaHeight + 17
    }

    private static func aspectRatio(for imageURL: String?) -> CGFloat {
        guard let imageURL = imageURL?.trimmingCharacters(in: .whitespacesAndNewlines),
              !imageURL.isEmpty else {
            return fallbackAspectRatio
        }

        let cacheKey = imageURL as NSString
        if let cachedRatio = dimensionCache.object(forKey: cacheKey) {
            return CGFloat(cachedRatio.doubleValue)
        }

        let ratio = localAspectRatio(for: imageURL) ?? remoteAspectRatioHint(for: imageURL) ?? fallbackAspectRatio
        dimensionCache.setObject(NSNumber(value: Double(ratio)), forKey: cacheKey)
        return ratio
    }

    private static func localAspectRatio(for rawValue: String) -> CGFloat? {
        if let image = UIImage(named: rawValue), image.size.height > 0 {
            return image.size.width / image.size.height
        }

        guard let url = resolvedLocalURL(for: rawValue) else {
            return nil
        }

        let options: [CFString: Any] = [
            kCGImageSourceShouldCache: false,
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 512
        ]
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
              image.height > 0 else {
            return nil
        }
        return CGFloat(image.width) / CGFloat(image.height)
    }

    private static func resolvedLocalURL(for rawValue: String) -> URL? {
        if let url = URL(string: rawValue), url.isFileURL {
            return FileManager.default.fileExists(atPath: url.path) ? url : nil
        }
        if FileManager.default.fileExists(atPath: rawValue) {
            return URL(fileURLWithPath: rawValue)
        }
        return Bundle.main.url(forResource: rawValue, withExtension: nil)
    }

    private static func remoteAspectRatioHint(for rawValue: String) -> CGFloat? {
        guard let expression = try? NSRegularExpression(pattern: #"(\d{2,5})x(\d{2,5})"#),
              let match = expression.firstMatch(
                in: rawValue,
                range: NSRange(rawValue.startIndex..., in: rawValue)
              ),
              let widthRange = Range(match.range(at: 1), in: rawValue),
              let heightRange = Range(match.range(at: 2), in: rawValue),
              let width = Double(rawValue[widthRange]),
              let height = Double(rawValue[heightRange]),
              height > 0 else {
            return nil
        }
        return CGFloat(width / height)
    }
}
