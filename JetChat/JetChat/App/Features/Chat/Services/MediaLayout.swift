//
//  MediaLayout.swift
//  JetChat
//
//  Copyright © 2026 Jett. All rights reserved.
//

import AVFoundation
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

    /// 根据媒体封面或原图/视频 URL 计算保持原始宽高比的展示尺寸。
    /// - Parameters:
    ///   - imageURL: 图片地址或视频封面地址。
    ///   - videoURL: 可选的视频地址（当封面为空或无尺寸时降级读取视频尺寸）。
    ///   - availableWidth: 聊天列表可用宽度。
    /// - Returns: 已限制最大尺寸但未改变宽高比的最终尺寸。
    static func displaySize(
        imageURL: String?,
        videoURL: String? = nil,
        availableWidth: CGFloat
    ) -> CGSize {
        let maxWidth = min(
            max(160, availableWidth * 0.62),
            isIPhoneDuoUnfolded ? 340 : 260
        )
        let minWidth: CGFloat = 90
        let maxHeight: CGFloat = min(320, max(240, availableWidth * 0.88))
        let minHeight: CGFloat = 90
        let ratio = min(2.5, max(0.4, aspectRatio(for: imageURL, videoURL: videoURL)))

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

    /// 计算媒体消息的整行高度，与 Cell 内部约束严格保持一致。
    static func rowHeight(mediaHeight: CGFloat, sendType: Int?, showTimestamp: Bool = true) -> CGFloat {
        // sendType == 0 (发送方)：顶部偏移 41 + 底部边距 17 = 58
        // sendType != 0 (接收方)：顶部昵称+气泡偏移 64 + 底部边距 17 = 81 (留 2pt 呼吸间距，统一定义为 83)
        // 当 5 分钟内连续消息折叠顶部时间条（showTimestamp == false）时，顶部高度收敛 28pt
        let basePadding: CGFloat = (sendType == 0) ? 58 : 83
        let timestampReduction: CGFloat = showTimestamp ? 0 : 28
        return max(56, basePadding - timestampReduction + mediaHeight)
    }

    /// 解析媒体文件或网络资源的实际播放/展示 URL
    static func resolveVideoURL(_ rawValue: String?) -> URL? {
        guard let raw = rawValue?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return Bundle.main.url(forResource: "localVideo0", withExtension: "mp4")
        }

        // 1. 本地 Bundle 内置视频（支持 localVideo0.mp4 或无后缀 localVideo0）
        let rawFilename = (raw as NSString).lastPathComponent
        let cleanFilename = URL(string: raw)?.lastPathComponent ?? (rawFilename.removingPercentEncoding ?? rawFilename)
        let baseName = (cleanFilename as NSString).deletingPathExtension
        let ext = (cleanFilename as NSString).pathExtension
        if let bundleURL = Bundle.main.url(forResource: baseName, withExtension: ext.isEmpty ? "mp4" : ext) {
            return bundleURL
        }
        if raw.contains("localVideo0") {
            if let localBundle = Bundle.main.url(forResource: "localVideo0", withExtension: "mp4") {
                return localBundle
            }
        }

        // 2. 检查沙盒 ChatMedia 缓存（兼容沙盒 UUID 变更）
        let cachesDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let chatMediaPath = cachesDirectory.appendingPathComponent("ChatMedia").appendingPathComponent(cleanFilename)
        if FileManager.default.fileExists(atPath: chatMediaPath.path) {
            return chatMediaPath
        }

        // 3. 检查直接的 file:// 协议或绝对路径
        if let url = URL(string: raw), url.isFileURL, FileManager.default.fileExists(atPath: url.path) {
            return url
        }
        if FileManager.default.fileExists(atPath: raw) {
            return URL(fileURLWithPath: raw)
        }

        // 4. 网络 URL
        if let url = URL(string: raw), let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" {
            let host = url.host?.lowercased() ?? ""
            if host.contains("snssdk.com") || host.contains("ixigua.com") {
                // 历史防盗链失效外链回退至本地高质量视频示例，保障点击可正常播放
                if let fallbackBundleURL = Bundle.main.url(forResource: "localVideo0", withExtension: "mp4") {
                    return fallbackBundleURL
                }
            }
            return url
        }

        return Bundle.main.url(forResource: "localVideo0", withExtension: "mp4")
    }

    private static func aspectRatio(for imageURL: String?, videoURL: String? = nil) -> CGFloat {
        let validImageURL = imageURL?.trimmingCharacters(in: .whitespacesAndNewlines)
        let validVideoURL = videoURL?.trimmingCharacters(in: .whitespacesAndNewlines)

        let targetKey = validImageURL ?? validVideoURL
        guard let key = targetKey, !key.isEmpty else {
            return fallbackAspectRatio
        }

        let cacheKey = key as NSString
        if let cachedRatio = dimensionCache.object(forKey: cacheKey) {
            return CGFloat(cachedRatio.doubleValue)
        }

        // 1. 若为 DemoImageCatalog 本地示例图片，使用本地实际资源比例，杜绝 mock 资源被错误拉伸
        if let imageURL = validImageURL,
           let demoImage = DemoImageCatalog.localImage(for: imageURL, style: .content),
           demoImage.size.height > 0 {
            let ratio = demoImage.size.width / demoImage.size.height
            dimensionCache.setObject(NSNumber(value: Double(ratio)), forKey: cacheKey)
            return ratio
        }

        // 2. Kingfisher 内存缓存中的原图比例
        if let imageURL = validImageURL,
           let memoryImage = ImageCache.default.retrieveImageInMemoryCache(forKey: imageURL),
           memoryImage.size.height > 0 {
            let ratio = memoryImage.size.width / memoryImage.size.height
            dimensionCache.setObject(NSNumber(value: Double(ratio)), forKey: cacheKey)
            return ratio
        }

        // 3. 本地资源/沙盒文件检查（支持图片与视频）
        if let imageURL = validImageURL, let localRatio = localAspectRatio(for: imageURL) {
            dimensionCache.setObject(NSNumber(value: Double(localRatio)), forKey: cacheKey)
            return localRatio
        }
        if let videoURL = validVideoURL, let localRatio = localAspectRatio(for: videoURL) {
            dimensionCache.setObject(NSNumber(value: Double(localRatio)), forKey: cacheKey)
            return localRatio
        }

        // 4. URL 尺寸提示（如 !360x640.jpeg）
        if let imageURL = validImageURL, let hintRatio = remoteAspectRatioHint(for: imageURL) {
            dimensionCache.setObject(NSNumber(value: Double(hintRatio)), forKey: cacheKey)
            return hintRatio
        }

        // 5. Kingfisher 磁盘缓存中的图片
        if let imageURL = validImageURL, ImageCache.default.isCached(forKey: imageURL) {
            let diskPath = ImageCache.default.diskStorage.cacheFileURL(forKey: imageURL)
            if let diskRatio = localAspectRatio(for: diskPath.path) {
                dimensionCache.setObject(NSNumber(value: Double(diskRatio)), forKey: cacheKey)
                return diskRatio
            }
        }

        // 6. 若视频链接匹配本地内置 localVideo0.mp4，解析内置视频比例
        if let videoURL = validVideoURL, videoURL.contains("localVideo0") {
            if let localURL = Bundle.main.url(forResource: "localVideo0", withExtension: "mp4"),
               let videoRatio = localAspectRatio(for: localURL.path) {
                dimensionCache.setObject(NSNumber(value: Double(videoRatio)), forKey: cacheKey)
                return videoRatio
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

        let pathExt = url.pathExtension.lowercased()
        if pathExt == "mp4" || pathExt == "mov" || pathExt == "m4v" {
            let asset = AVURLAsset(url: url)
            if let track = asset.tracks(withMediaType: .video).first {
                let size = track.naturalSize.applying(track.preferredTransform)
                let w = abs(size.width)
                let h = abs(size.height)
                if h > 0 {
                    return w / h
                }
            }
            return nil
        }

        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            return nil
        }

        if let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] {
            let pixelWidth = properties[kCGImagePropertyPixelWidth] as? CGFloat ?? 0
            let pixelHeight = properties[kCGImagePropertyPixelHeight] as? CGFloat ?? 0
            let orientation = properties[kCGImagePropertyOrientation] as? UInt32 ?? 1
            if pixelHeight > 0 {
                let isTransposed = orientation >= 5 && orientation <= 8
                let actualWidth = isTransposed ? pixelHeight : pixelWidth
                let actualHeight = isTransposed ? pixelWidth : pixelHeight
                if actualHeight > 0 {
                    return actualWidth / actualHeight
                }
            }
        }

        let options: [CFString: Any] = [
            kCGImageSourceShouldCache: false,
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 512
        ]
        if let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
           image.height > 0 {
            return CGFloat(image.width) / CGFloat(image.height)
        }
        return nil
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
        let rawFilename = (rawValue as NSString).lastPathComponent
        let cleanFilename = URL(string: rawValue)?.lastPathComponent ?? (rawFilename.removingPercentEncoding ?? rawFilename)
        let cachesDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let chatMediaPath = cachesDirectory.appendingPathComponent("ChatMedia").appendingPathComponent(cleanFilename)
        if FileManager.default.fileExists(atPath: chatMediaPath.path) {
            return chatMediaPath
        }

        let baseName = (cleanFilename as NSString).deletingPathExtension
        let ext = (cleanFilename as NSString).pathExtension
        if let bundleURL = Bundle.main.url(forResource: baseName, withExtension: ext.isEmpty ? nil : ext) {
            return bundleURL
        }
        if let bundleFallback = Bundle.main.url(forResource: cleanFilename, withExtension: nil) {
            return bundleFallback
        }

        return nil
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
