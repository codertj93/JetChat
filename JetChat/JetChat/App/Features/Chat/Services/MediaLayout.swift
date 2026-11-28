//
//  MediaLayout.swift
//  JetChat
//
//  Copyright © 2026 Jett. All rights reserved.
//

import ImageIO
import Kingfisher
import UIKit

/// 聊天媒体气泡布局计算器。
///
/// 原图尺寸只读取一次并缓存，避免在 `heightForRowAt` 和 Cell 布局阶段重复解码大图。
enum MediaLayout {

    private static let fallbackAspectRatio: CGFloat = 3.0 / 4.0
    private static let dimensionCache = NSCache<NSString, NSNumber>()

    /// 动态更新并缓存图片/视频封面的实际宽高比
    static func updateAspectRatio(for imageURL: String?, ratio: CGFloat) {
        guard let imageURL = imageURL?.trimmingCharacters(in: .whitespacesAndNewlines),
              !imageURL.isEmpty, ratio > 0 else { return }
        dimensionCache.setObject(NSNumber(value: Double(ratio)), forKey: imageURL as NSString)
    }

    /// 根据媒体封面或原图 URL 计算保持原始宽高比的展示尺寸。
    /// - Parameters:
    ///   - imageURL: 图片地址或视频封面地址。
    ///   - availableWidth: 聊天列表可用宽度。
    /// - Returns: 已限制最大尺寸但未改变宽高比的最终尺寸。
    static func displaySize(imageURL: String?, availableWidth: CGFloat) -> CGSize {
        let maxWidth = min(
            max(160, availableWidth * 0.62),
            isIPhoneDuoUnfolded ? 340 : 260
        )
        let minWidth: CGFloat = 90
        let maxHeight: CGFloat = min(320, max(240, availableWidth * 0.88))
        let minHeight: CGFloat = 90
        let ratio = min(2.5, max(0.4, aspectRatio(for: imageURL)))

        var width: CGFloat
        var height: CGFloat

        if ratio >= 1.0 {
            // 横图或方图：以 maxWidth 为基准缩放
            width = maxWidth
            height = width / ratio
            if height > maxHeight {
                height = maxHeight
                width = height * ratio
            }
            if height < minHeight {
                height = minHeight
                width = min(maxWidth, height * ratio)
            }
        } else {
            // 竖图：以 maxHeight 为基准缩放
            height = maxHeight
            width = height * ratio
            if width > maxWidth {
                width = maxWidth
                height = width / ratio
            }
            if width < minWidth {
                width = minWidth
                height = min(maxHeight, width / ratio)
            }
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

        // 1. 先检查 Kingfisher 内存缓存中的原图比例
        if let memoryImage = ImageCache.default.retrieveImageInMemoryCache(forKey: imageURL),
           memoryImage.size.height > 0 {
            let ratio = memoryImage.size.width / memoryImage.size.height
            dimensionCache.setObject(NSNumber(value: Double(ratio)), forKey: cacheKey)
            return ratio
        }

        // 2. 检查本地资源/沙盒文件
        if let localRatio = localAspectRatio(for: imageURL) {
            dimensionCache.setObject(NSNumber(value: Double(localRatio)), forKey: cacheKey)
            return localRatio
        }

        // 3. 检查 URL 中是否带宽高尺寸标记
        if let hintRatio = remoteAspectRatioHint(for: imageURL) {
            dimensionCache.setObject(NSNumber(value: Double(hintRatio)), forKey: cacheKey)
            return hintRatio
        }

        // 4. 检查 Kingfisher 磁盘缓存中的图片
        if ImageCache.default.isCached(forKey: imageURL) {
            let diskPath = ImageCache.default.diskStorage.cacheFileURL(forKey: imageURL)
            if let diskRatio = localAspectRatio(for: diskPath.path) {
                dimensionCache.setObject(NSNumber(value: Double(diskRatio)), forKey: cacheKey)
                return diskRatio
            }
        }

        return fallbackAspectRatio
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
            if FileManager.default.fileExists(atPath: url.path) {
                return url
            }
        }
        if FileManager.default.fileExists(atPath: rawValue) {
            return URL(fileURLWithPath: rawValue)
        }

        // 适配应用重启后沙盒 UUID 变更的 ChatMedia 缓存
        let filename = (rawValue as NSString).lastPathComponent
        let cachesDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let chatMediaPath = cachesDirectory.appendingPathComponent("ChatMedia").appendingPathComponent(filename)
        if FileManager.default.fileExists(atPath: chatMediaPath.path) {
            return chatMediaPath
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
