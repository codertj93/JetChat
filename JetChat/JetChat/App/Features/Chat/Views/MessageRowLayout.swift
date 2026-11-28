//
//  MessageRowLayout.swift
//  JetChat
//
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit

/// 聊天消息行高计算与缓存。
///
/// `UITableView` 会在滚动过程中反复请求行高；同一消息的富文本计算若每次都执行，
/// 会造成重复正则匹配和文本排版。这里使用进程内有界缓存，并按消息内容、发送方向
/// 与宽度桶隔离结果。
enum MessageRowLayout {
    private static let textFont = UIFont.systemFont(ofSize: 15)
    private static let heightCache: NSCache<NSString, NSNumber> = {
        let cache = NSCache<NSString, NSNumber>()
        cache.countLimit = 3_000
        return cache
    }()

    /// 计算消息行高。
    /// - Parameters:
    ///   - message: 消息实体。
    ///   - availableWidth: 当前聊天列表宽度。
    /// - Returns: 与 Cell 约束一致的行高。
    static func rowHeight(for message: MessageItem, availableWidth: CGFloat) -> CGFloat {
        let safeWidth = max(1, availableWidth)
        switch message.msgType {
        case 1:
            let cacheKey = textCacheKey(for: message, availableWidth: safeWidth)
            if let cachedHeight = heightCache.object(forKey: cacheKey) {
                return CGFloat(cachedHeight.doubleValue)
            }

            let height = calculateTextRowHeight(for: message, availableWidth: safeWidth)
            heightCache.setObject(NSNumber(value: Double(height)), forKey: cacheKey)
            return height
        case 2:
            let cacheKey = mediaCacheKey(for: message, availableWidth: safeWidth)
            if let cachedHeight = heightCache.object(forKey: cacheKey) {
                return CGFloat(cachedHeight.doubleValue)
            }
            let mediaSize = MediaLayout.displaySize(
                imageURL: message.image,
                availableWidth: safeWidth
            )
            let height = MediaLayout.rowHeight(mediaHeight: mediaSize.height, sendType: message.sendType)
            heightCache.setObject(NSNumber(value: Double(height)), forKey: cacheKey)
            return height
        case 3:
            let cacheKey = mediaCacheKey(for: message, availableWidth: safeWidth)
            if let cachedHeight = heightCache.object(forKey: cacheKey) {
                return CGFloat(cachedHeight.doubleValue)
            }
            let mediaSize = MediaLayout.displaySize(
                imageURL: message.image,
                videoURL: message.video,
                availableWidth: safeWidth
            )
            let height = MediaLayout.rowHeight(mediaHeight: mediaSize.height, sendType: message.sendType)
            heightCache.setObject(NSNumber(value: Double(height)), forKey: cacheKey)
            return height
        default:
            return 0.01
        }
    }

    /// 清空缓存；用于自动化测试或图片资源语义发生全局变化时重建布局。
    static func clearCache() {
        heightCache.removeAllObjects()
    }

    private static func calculateTextRowHeight(
        for message: MessageItem,
        availableWidth: CGFloat
    ) -> CGFloat {
        let maxBubbleTextWidth = isIPhoneDuoUnfolded
            ? min(availableWidth * 0.58, 420)
            : availableWidth * 0.55

        let textHeight: CGFloat
        if let attributedText = ChatFindEmotion.shared.buildAttributedText(
            text: message.message,
            font: textFont
        ) {
            let rect = attributedText.value.boundingRect(
                with: CGSize(width: maxBubbleTextWidth, height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                context: nil
            )
            textHeight = ceil(rect.height) + 8
        } else {
            textHeight = (message.message ?? "").textSize(maxBubbleTextWidth, font: textFont).height + 8
        }

        let topHeaderHeight: CGFloat = message.sendType == 0 ? 48 : 68
        return max(80, topHeaderHeight + textHeight + 18)
    }

    private static func textCacheKey(for message: MessageItem, availableWidth: CGFloat) -> NSString {
        // 0.5pt 宽度桶避免布局小数抖动造成缓存碎片，同时保持 Retina 设备上的尺寸精度。
        let widthBucket = Int((availableWidth * 2).rounded())
        let messageIdentity = message.messageId.map(String.init) ?? "pending"
        let fingerprint = [
            messageIdentity,
            String(message.chatId ?? 0),
            String(message.sendType ?? -1),
            String(message.msgType ?? -1),
            String(message.message?.hashValue ?? 0)
        ].joined(separator: "|")
        return "\(fingerprint)|\(widthBucket)" as NSString
    }

    private static func mediaCacheKey(for message: MessageItem, availableWidth: CGFloat) -> NSString {
        let widthBucket = Int((availableWidth * 2).rounded())
        let messageIdentity = message.messageId.map(String.init) ?? "pending"
        let mediaResource = message.video ?? message.image ?? ""
        let fingerprint = [
            messageIdentity,
            String(message.chatId ?? 0),
            String(message.sendType ?? -1),
            String(message.msgType ?? -1),
            String(mediaResource.hashValue)
        ].joined(separator: "|")
        return "media|\(fingerprint)|\(widthBucket)" as NSString
    }
}
