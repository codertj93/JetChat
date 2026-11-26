//
//  JetChatWidget.swift
//  JetChatWidget
//
//  Created by Jett on 2022/5/7.
//  Copyright © 2022 Jett. All rights reserved.
//

import SwiftUI
import WidgetKit

private enum WidgetConstants {
    static let kind = "JetChatWidget"
    static let suiteName = "group.com.jetchat.2022.JetChatWidget"
    static let messageKey = "widgetKey"
    static let deepLinkScheme = "jetchat"
}

/// Widget 时间线入口，统一承载最近消息与本地预览占位数据。
struct JetChatWidgetEntry: TimelineEntry {
    let date: Date
    let conversation: WidgetMsgItem?

    static let placeholder = JetChatWidgetEntry(
        date: Date(),
        conversation: .placeholderConversation
    )

    static let empty = JetChatWidgetEntry(date: Date(), conversation: nil)
}

/// 从 App Group 读取最近聊天，并在系统允许的刷新窗口内更新展示。
struct JetChatWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> JetChatWidgetEntry {
        .placeholder
    }

    func getSnapshot(
        in context: Context,
        completion: @escaping (JetChatWidgetEntry) -> Void
    ) {
        let storedConversation = WidgetMessageStore.load()
        let conversation = context.isPreview
            ? storedConversation ?? .placeholderConversation
            : storedConversation
        completion(JetChatWidgetEntry(date: Date(), conversation: conversation))
    }

    func getTimeline(
        in context: Context,
        completion: @escaping (Timeline<JetChatWidgetEntry>) -> Void
    ) {
        let now = Date()
        let entry = JetChatWidgetEntry(date: now, conversation: WidgetMessageStore.load())
        let refreshDate = Calendar.current.date(byAdding: .minute, value: 30, to: now)
            ?? now.addingTimeInterval(30 * 60)
        completion(Timeline(entries: [entry], policy: .after(refreshDate)))
    }
}

/// 最近聊天 Widget 的响应式布局入口。
struct JetChatWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family

    let entry: JetChatWidgetEntry

    private var conversation: WidgetMsgItem? {
        entry.conversation
    }

    private var deepLinkURL: URL {
        guard let chatId = conversation?.chatId, chatId > 0 else {
            return URL(string: "\(WidgetConstants.deepLinkScheme)://")!
        }

        var components = URLComponents()
        components.scheme = WidgetConstants.deepLinkScheme
        components.host = "chat"
        components.queryItems = [URLQueryItem(name: "chatId", value: String(chatId))]
        return components.url ?? URL(string: "\(WidgetConstants.deepLinkScheme)://")!
    }

    var body: some View {
        Group {
            if let conversation {
                switch family {
                case .systemMedium:
                    MediumConversationLayout(conversation: conversation)
                default:
                    SmallConversationLayout(conversation: conversation)
                }
            } else {
                EmptyConversationLayout(isCompact: family != .systemMedium)
            }
        }
        .containerBackground(for: .widget) {
            WidgetSurface()
        }
        .widgetURL(deepLinkURL)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint("轻触打开最近聊天")
        .accessibilityAddTraits(.isButton)
    }

    private var accessibilityLabel: String {
        guard let conversation else {
            return "JetChat，暂无最近聊天"
        }

        let unreadText = conversation.unreadCount > 0
            ? "，\(conversation.unreadCount) 条未读消息"
            : ""
        return "JetChat，最近聊天，\(conversation.displayName)，\(conversation.displayMessage)，\(conversation.displayTime)\(unreadText)"
    }
}

private struct SmallConversationLayout: View {
    let conversation: WidgetMsgItem

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 7) {
                JetChatBrandMark(size: 25)

                Text("JetChat")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Color.white.opacity(0.9))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .layoutPriority(1)

                Spacer(minLength: 4)

                WidgetStatusBadge(conversation: conversation)
            }

            HStack(alignment: .top, spacing: 9) {
                ConversationAvatar(conversation: conversation, size: 34)

                VStack(alignment: .leading, spacing: 3) {
                    Text(conversation.displayName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.white)
                        .lineLimit(1)

                    Text(conversation.displayMessage)
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.74))
                        .lineLimit(2)
                        .privacySensitive()
                }
            }

            Spacer(minLength: 0)

            HStack(spacing: 5) {
                Image(systemName: "clock.arrow.circlepath")
                Text("最近聊天")
                Spacer(minLength: 4)
                Text("打开")
                Image(systemName: "chevron.right")
                    .font(.system(size: 8, weight: .bold))
            }
            .font(.caption2.weight(.medium))
            .foregroundStyle(Color.white.opacity(0.68))
        }
        .padding(13)
    }
}

private struct MediumConversationLayout: View {
    let conversation: WidgetMsgItem

    var body: some View {
        HStack(spacing: 15) {
            VStack(spacing: 9) {
                JetChatBrandMark(size: 42)

                Text("JetChat")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.white.opacity(0.82))

                Spacer(minLength: 0)

                Image(systemName: "bubble.left.and.text.bubble.right.fill")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.54))
            }
            .frame(width: 54)

            Rectangle()
                .fill(Color.white.opacity(0.16))
                .frame(width: 1)
                .padding(.vertical, 3)

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .center, spacing: 9) {
                    ConversationAvatar(conversation: conversation, size: 36)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(conversation.displayName)
                            .font(.headline)
                            .foregroundStyle(Color.white)
                            .lineLimit(1)

                        Text(conversation.displayTime)
                            .font(.caption2)
                            .foregroundStyle(Color.white.opacity(0.62))
                    }

                    Spacer(minLength: 8)

                    WidgetStatusBadge(conversation: conversation)
                }

                Text(conversation.displayMessage)
                    .font(.subheadline)
                    .foregroundStyle(Color.white.opacity(0.84))
                    .lineLimit(3)
                    .privacySensitive()

                Spacer(minLength: 0)

                HStack(spacing: 5) {
                    Circle()
                        .fill(Color(red: 0.33, green: 0.88, blue: 0.66))
                        .frame(width: 6, height: 6)

                    Text("最近聊天")

                    Spacer(minLength: 8)

                    Text("继续聊天")
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 9, weight: .bold))
                }
                .font(.caption2.weight(.medium))
                .foregroundStyle(Color.white.opacity(0.68))
            }
        }
        .padding(15)
    }
}

private struct EmptyConversationLayout: View {
    let isCompact: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: isCompact ? 10 : 12) {
            HStack(spacing: 8) {
                JetChatBrandMark(size: 28)

                Text("JetChat")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.white.opacity(0.9))

                Spacer()

                Image(systemName: "sparkles")
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.55))
            }

            Spacer(minLength: 0)

            Text("从一句问候开始")
                .font(isCompact ? .subheadline.weight(.semibold) : .title3.weight(.semibold))
                .foregroundStyle(Color.white)

            Text("打开 JetChat，继续最近的聊天。")
                .font(.caption)
                .foregroundStyle(Color.white.opacity(0.68))
                .lineLimit(2)

            HStack(spacing: 5) {
                Text("打开应用")
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 9, weight: .bold))
            }
            .font(.caption2.weight(.semibold))
            .foregroundStyle(Color.white.opacity(0.82))
        }
        .padding(15)
    }
}

private struct JetChatBrandMark: View {
    let size: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.30, green: 0.69, blue: 1.0),
                            Color(red: 0.40, green: 0.30, blue: 0.98)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Image(systemName: "bubble.left.and.bubble.right.fill")
                .font(.system(size: size * 0.43, weight: .semibold))
                .foregroundStyle(Color.white)
        }
        .frame(width: size, height: size)
        .shadow(color: Color.black.opacity(0.16), radius: 5, y: 2)
    }
}

private struct ConversationAvatar: View {
    let conversation: WidgetMsgItem
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(0.16))

            Circle()
                .stroke(Color.white.opacity(0.2), lineWidth: 1)

            Text(conversation.avatarInitial)
                .font(.system(size: size * 0.39, weight: .bold, design: .rounded))
                .foregroundStyle(Color.white)
        }
        .frame(width: size, height: size)
    }
}

private struct WidgetStatusBadge: View {
    let conversation: WidgetMsgItem

    var body: some View {
        if conversation.unreadCount > 0 {
            Text(conversation.unreadText)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundStyle(Color(red: 0.29, green: 0.19, blue: 0.65))
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(Color.white, in: Capsule())
        } else {
            Text(conversation.displayTime)
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.66))
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(Color.white.opacity(0.1), in: Capsule())
        }
    }
}

private struct WidgetSurface: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.11, green: 0.17, blue: 0.35),
                    Color(red: 0.20, green: 0.15, blue: 0.45),
                    Color(red: 0.10, green: 0.28, blue: 0.40)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(Color(red: 0.35, green: 0.68, blue: 1.0).opacity(0.24))
                .frame(width: 150, height: 150)
                .blur(radius: 34)
                .offset(x: 72, y: -62)

            Circle()
                .fill(Color(red: 0.62, green: 0.35, blue: 1.0).opacity(0.2))
                .frame(width: 120, height: 120)
                .blur(radius: 38)
                .offset(x: -70, y: 74)
        }
    }
}

@main
struct JetChatWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetConstants.kind, provider: JetChatWidgetProvider()) { entry in
            JetChatWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("最近聊天")
        .description("快速查看最近聊天，并继续未完成的对话。")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

private enum WidgetMessageStore {
    static func load(
        key: String = WidgetConstants.messageKey,
        suiteName: String = WidgetConstants.suiteName
    ) -> WidgetMsgItem? {
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            return nil
        }

        if let data = defaults.data(forKey: key) {
            return try? JSONDecoder().decode(WidgetMsgItem.self, from: data)
        }

        guard let object = defaults.object(forKey: key),
              JSONSerialization.isValidJSONObject(object),
              let data = try? JSONSerialization.data(withJSONObject: object) else {
            return nil
        }
        return try? JSONDecoder().decode(WidgetMsgItem.self, from: data)
    }
}

/// App 与 Widget 共享的最近消息模型，兼容历史字段缺失与后台数据迁移。
struct WidgetMsgItem: Decodable {
    var chatId: Int?
    var name: String
    var message: String
    var date: String
    var unReadCount: Int

    private enum CodingKeys: String, CodingKey {
        case chatId
        case name
        case message
        case date
        case unReadCount
    }

    init(
        chatId: Int? = nil,
        name: String = "",
        message: String = "",
        date: String = "",
        unReadCount: Int = 0
    ) {
        self.chatId = chatId
        self.name = name
        self.message = message
        self.date = date
        self.unReadCount = unReadCount
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        chatId = try container.decodeIfPresent(Int.self, forKey: .chatId)
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? ""
        message = try container.decodeIfPresent(String.self, forKey: .message) ?? ""
        date = try container.decodeIfPresent(String.self, forKey: .date) ?? ""
        unReadCount = try container.decodeIfPresent(Int.self, forKey: .unReadCount) ?? 0
    }

    var displayName: String {
        let normalizedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return normalizedName.isEmpty ? "JetChat 好友" : normalizedName
    }

    var displayMessage: String {
        let normalizedMessage = message.trimmingCharacters(in: .whitespacesAndNewlines)
        return normalizedMessage.isEmpty ? "发一条消息，继续这段对话。" : normalizedMessage
    }

    var displayTime: String {
        guard let parsedDate = WidgetDateFormatter.parse(date) else {
            let normalizedDate = date.trimmingCharacters(in: .whitespacesAndNewlines)
            return normalizedDate.isEmpty ? "刚刚" : normalizedDate
        }
        return WidgetDateFormatter.displayString(for: parsedDate)
    }

    var avatarInitial: String {
        String(displayName.prefix(1)).uppercased()
    }

    var unreadCount: Int {
        max(0, unReadCount)
    }

    var unreadText: String {
        unreadCount > 99 ? "99+" : String(unreadCount)
    }
}

private enum WidgetDateFormatter {
    private static let inputFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter
    }()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter
    }()

    private static let shortDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.setLocalizedDateFormatFromTemplate("MMMd")
        return formatter
    }()

    private static let fullDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.setLocalizedDateFormatFromTemplate("yMMMd")
        return formatter
    }()

    static func parse(_ value: String) -> Date? {
        inputFormatter.date(from: value)
    }

    static func displayString(for date: Date, relativeTo now: Date = Date()) -> String {
        let calendar = Calendar.current
        if calendar.isDate(date, inSameDayAs: now) {
            return timeFormatter.string(from: date)
        }
        if calendar.component(.year, from: date) == calendar.component(.year, from: now) {
            return shortDateFormatter.string(from: date)
        }
        return fullDateFormatter.string(from: date)
    }
}

private extension Date {
    var widgetTimestamp: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.string(from: self)
    }
}

private extension WidgetMsgItem {
    static var placeholderConversation: WidgetMsgItem {
        WidgetMsgItem(
            chatId: 1,
            name: "林夏",
            message: "今晚的设计稿已经同步，有时间一起看一下。",
            date: Date().widgetTimestamp,
            unReadCount: 2
        )
    }
}

struct JetChatWidget_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            JetChatWidgetEntryView(
                entry: JetChatWidgetEntry(
                    date: Date(),
                    conversation: .placeholderConversation
                )
            )
            .previewContext(WidgetPreviewContext(family: .systemSmall))

            JetChatWidgetEntryView(
                entry: JetChatWidgetEntry(
                    date: Date(),
                    conversation: .placeholderConversation
                )
            )
            .previewContext(WidgetPreviewContext(family: .systemMedium))
        }
    }
}
