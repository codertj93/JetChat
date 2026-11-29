//
//  MessageRowLayout.swift
//  JetChat
//
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit

/// 文本气泡预排版度量结果包装盒（供 `NSCache` O(1) 缓存气泡内容尺寸与整行高度）
private final class TextLayoutMetricsBox: NSObject {
    let bubbleContentSize: CGSize
    let rowHeight: CGFloat

    init(bubbleContentSize: CGSize, rowHeight: CGFloat) {
        self.bubbleContentSize = bubbleContentSize
        self.rowHeight = rowHeight
    }
}

/// 聊天消息行高计算、气泡预排版与 5 分钟时间聚合引擎。
///
/// `UITableView` 会在滚动过程中反复请求行高与配置 Cell；同一消息的富文本计算若每次都执行，
/// 会造成重复正则匹配、主线程 `sizeThatFits` 和文本排版。这里使用进程内有界缓存，并按消息内容、
/// 发送方向、时间戳显隐状态与宽度桶隔离结果。
enum MessageRowLayout {
    private static let textFont = UIFont.systemFont(ofSize: 15)
    private static let heightCache: NSCache<NSString, NSNumber> = {
        let cache = NSCache<NSString, NSNumber>()
        cache.countLimit = 3_000
        return cache
    }()

    private static let textMetricsCache: NSCache<NSString, TextLayoutMetricsBox> = {
        let cache = NSCache<NSString, TextLayoutMetricsBox>()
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
            return textMetrics(for: message, availableWidth: safeWidth).rowHeight
        case 2:
            let cacheKey = mediaCacheKey(for: message, availableWidth: safeWidth)
            if let cachedHeight = heightCache.object(forKey: cacheKey) {
                return CGFloat(cachedHeight.doubleValue)
            }
            let mediaSize = MediaLayout.displaySize(
                imageURL: message.image,
                availableWidth: safeWidth
            )
            let height = MediaLayout.rowHeight(
                mediaHeight: mediaSize.height,
                sendType: message.sendType,
                showTimestamp: message.showTimestamp
            )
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
            let height = MediaLayout.rowHeight(
                mediaHeight: mediaSize.height,
                sendType: message.sendType,
                showTimestamp: message.showTimestamp
            )
            heightCache.setObject(NSNumber(value: Double(height)), forKey: cacheKey)
            return height
        default:
            return 0.01
        }
    }

    /// O(1) 获取预排版文本气泡内容尺寸（避免 `TextMessageCell` 在 `cellForRowAt` 中主线程调用 `sizeThatFits`）
    static func textBubbleSize(for message: MessageItem, availableWidth: CGFloat) -> CGSize {
        let safeWidth = max(1, availableWidth)
        return textMetrics(for: message, availableWidth: safeWidth).bubbleContentSize
    }

    /// 对会话消息列表执行大厂 IM 标准“5 分钟时间聚合折叠”计算
    /// - Parameters:
    ///   - messages: 当前会话按时间升序排列的消息列表
    ///   - intervalThreshold: 时间聚合阈值（默认 300 秒 = 5 分钟）
    static func applyTimestampGrouping(to messages: [MessageItem], intervalThreshold: TimeInterval = 300) {
        var lastShownTimestamp: TimeInterval?
        for (index, item) in messages.enumerated() {
            if index == 0 {
                item.showTimestamp = true
                lastShownTimestamp = parseTimestamp(item.date)
                continue
            }
            guard let currentTs = parseTimestamp(item.date),
                  let anchorTs = lastShownTimestamp ?? parseTimestamp(messages[index - 1].date) else {
                item.showTimestamp = true
                lastShownTimestamp = parseTimestamp(item.date)
                continue
            }
            if abs(currentTs - anchorTs) >= intervalThreshold {
                item.showTimestamp = true
                lastShownTimestamp = currentTs
            } else {
                item.showTimestamp = false
            }
        }
    }

    /// 判断新追加的单条消息是否需要展示顶部时间胶囊（与上一条消息间隔 >= 5 分钟时展示）
    static func shouldShowTimestamp(
        for current: MessageItem,
        previous: MessageItem?,
        intervalThreshold: TimeInterval = 300
    ) -> Bool {
        guard let previous = previous else { return true }
        guard let currentTs = parseTimestamp(current.date),
              let prevTs = parseTimestamp(previous.date) else {
            return current.date != previous.date
        }
        return abs(currentTs - prevTs) >= intervalThreshold
    }

    /// 清空缓存；用于自动化测试或图片资源语义发生全局变化时重建布局。
    static func clearCache() {
        heightCache.removeAllObjects()
        textMetricsCache.removeAllObjects()
    }

    private static func parseTimestamp(_ dateString: String?) -> TimeInterval? {
        guard let raw = dateString, !raw.isEmpty else { return nil }
        let tsString = raw.stringToTimeStamp()
        guard let val = TimeInterval(tsString), val > 0 else { return nil }
        return val
    }

    private static func textMetrics(
        for message: MessageItem,
        availableWidth: CGFloat
    ) -> TextLayoutMetricsBox {
        let cacheKey = textCacheKey(for: message, availableWidth: availableWidth)
        if let cached = textMetricsCache.object(forKey: cacheKey) {
            return cached
        }

        let maxBubbleTextWidth = isIPhoneDuoUnfolded
            ? min(availableWidth * 0.58, 420)
            : availableWidth * 0.55

        let measuredSize: CGSize
        if let attributedText = ChatFindEmotion.shared.buildAttributedText(
            text: message.message,
            font: textFont
        ) {
            let rect = attributedText.value.boundingRect(
                with: CGSize(width: maxBubbleTextWidth, height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                context: nil
            )
            measuredSize = CGSize(width: ceil(rect.width), height: ceil(rect.height))
        } else {
            let rawSize = (message.message ?? "").textSize(maxBubbleTextWidth, font: textFont)
            measuredSize = CGSize(width: ceil(rawSize.width), height: ceil(rawSize.height))
        }

        let textHeight = measuredSize.height + 8
        let baseHeaderHeight: CGFloat = message.sendType == 0 ? 48 : 68
        let timestampReduction: CGFloat = message.showTimestamp ? 0 : 28
        let minHeight: CGFloat = message.showTimestamp ? 80 : 56
        let rowHeight = max(minHeight, baseHeaderHeight - timestampReduction + textHeight + 18)

        let box = TextLayoutMetricsBox(bubbleContentSize: measuredSize, rowHeight: rowHeight)
        textMetricsCache.setObject(box, forKey: cacheKey)
        heightCache.setObject(NSNumber(value: Double(rowHeight)), forKey: cacheKey)
        return box
    }

    private static func textCacheKey(for message: MessageItem, availableWidth: CGFloat) -> NSString {
        // 0.5pt 宽度桶避免布局小数抖动造成缓存碎片，同时保持 Retina 设备上的尺寸精度。
        let widthBucket = Int((availableWidth * 2).rounded())
        let messageIdentity = message.messageId.map(String.init) ?? message.runtimeUUID
        let tsFlag = message.showTimestamp ? "1" : "0"
        let fingerprint = [
            messageIdentity,
            String(message.chatId ?? 0),
            String(message.sendType ?? -1),
            String(message.msgType ?? -1),
            tsFlag,
            String(message.message?.hashValue ?? 0)
        ].joined(separator: "|")
        return "\(fingerprint)|\(widthBucket)" as NSString
    }

    private static func mediaCacheKey(for message: MessageItem, availableWidth: CGFloat) -> NSString {
        let widthBucket = Int((availableWidth * 2).rounded())
        let messageIdentity = message.messageId.map(String.init) ?? message.runtimeUUID
        let mediaResource = message.video ?? message.image ?? ""
        let tsFlag = message.showTimestamp ? "1" : "0"
        let fingerprint = [
            messageIdentity,
            String(message.chatId ?? 0),
            String(message.sendType ?? -1),
            String(message.msgType ?? -1),
            tsFlag,
            String(mediaResource.hashValue)
        ].joined(separator: "|")
        return "media|\(fingerprint)|\(widthBucket)" as NSString
    }
}
