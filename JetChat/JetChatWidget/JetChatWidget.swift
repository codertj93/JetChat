//
//  JetChatWidget.swift
//  JetChatWidget
//
//  Created by Jett on 2022/5/7.
//  Copyright © 2022 Jett. All rights reserved.
//

import WidgetKit
import SwiftUI
import Intents

struct Provider: IntentTimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        fileSimpleModel(Date(), configuration: FYConfigurationIntent())
    }

    func getSnapshot(for configuration: FYConfigurationIntent, in context: Context, completion: @escaping (SimpleEntry) -> ()) {
        let entry = fileSimpleModel(Date(), configuration: configuration)
        completion(entry)
    }

    func getTimeline(for configuration: FYConfigurationIntent, in context: Context, completion: @escaping (Timeline<Entry>) -> ()) {
        var entries: [SimpleEntry] = []

        // Generate a timeline consisting of five entries an hour apart, starting from the current date.
        let currentDate = Date()
        for hourOffset in 0 ..< 5 {
            let entryDate = Calendar.current.date(byAdding: .hour, value: hourOffset, to: currentDate) ?? currentDate
            let entry = fileSimpleModel(entryDate, configuration: configuration)
            entries.append(entry)
        }

        let timeline = Timeline(entries: entries, policy: .atEnd)
        completion(timeline)
    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let object: WidgetMsgItem
    let configuration: FYConfigurationIntent
}

// 读取最近聊天消息
func readWidgetMessageItem(_ widgetKey: String = "widgetKey", suiteName: String = "group.com.jetchat.2022.JetChatWidget") -> WidgetMsgItem? {
    let userDefaults = UserDefaults(suiteName: suiteName)
    guard let object = userDefaults?.object(forKey: widgetKey) else {
        return nil
    }
    if let rawData = object as? Data {
        return try? JSONDecoder().decode(WidgetMsgItem.self, from: rawData)
    }
    guard JSONSerialization.isValidJSONObject(object),
          let data = try? JSONSerialization.data(withJSONObject: object, options: .fragmentsAllowed) else {
        return nil
    }
    return try? JSONDecoder().decode(WidgetMsgItem.self, from: data)
}

//从UserDefault中取值
func fileSimpleModel(_ entryDate: Date, configuration: FYConfigurationIntent = .init()) -> SimpleEntry
{
    if let object = readWidgetMessageItem() {
        return SimpleEntry(date: entryDate, object: object, configuration: configuration)
    }
    return SimpleEntry(date: entryDate, object: WidgetMsgItem(), configuration: configuration)
}

struct JetChatWidgetEntryView : View {
    var entry: Provider.Entry

    var msgItem: WidgetMsgItem {
        entry.object
    }

    private var displayName: String {
        if let nick = msgItem.nickName, !nick.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return nick
        }
        return msgItem.name
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("最近聊天")
                .foregroundColor(Color.green)
                .font(.system(size: 20))
                .padding(EdgeInsets(top:10, leading: 15, bottom: 10, trailing: 15))

            Text(msgItem.date)
                .foregroundColor(Color.white)
                .lineLimit(1)
                .font(.system(size: 14))
                .padding(EdgeInsets(top: 5, leading: 15, bottom: 5, trailing: 15))

            Text(displayName.isEmpty ? "暂无聊天记录" : "\(displayName)：\(msgItem.message)")
                .foregroundColor(Color.white)
                .lineLimit(4)
                .font(.system(size: 13))
                .padding(EdgeInsets(top:10, leading: 15, bottom: 5, trailing: 15))

        }.frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .leading)
            .padding(5)
            //widget背景图片
            .background(
                Image("icon_widget_bg")
                    .scaledToFill()
            ).widgetURL(URL(string: String(format: "https://www.jetchat.com/chatId=%ld", msgItem.chatId ?? -1)))

    }
}

@main
struct JetChatWidget: Widget {
    let kind: String = "JetChatWidget"

    var body: some WidgetConfiguration {
        IntentConfiguration(kind: kind, intent: FYConfigurationIntent.self, provider: Provider()) { entry in
            JetChatWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("JetChat Widget")
        .description("This is an jetchat widget.")
    }
}

struct JetChatWidget_Previews: PreviewProvider {
    static var previews: some View {
        JetChatWidgetEntryView(entry: SimpleEntry(date: Date(), object: WidgetMsgItem(), configuration: FYConfigurationIntent()))
            .previewContext(WidgetPreviewContext(family: .systemSmall))
    }
}

struct WidgetMsgItem: Codable {
    /// 聊天会话id
    var chatId: Int?
    /// 用户名
    var name: String = ""
    /// 最近消息
    var message: String = ""
    /// 消息发送时间
    var date: String = ""
    /// 昵称备注名称
    var nickName: String? = ""
}
