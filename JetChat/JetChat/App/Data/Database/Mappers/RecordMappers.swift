//
//  RecordMappers.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation

/// 数据库记录与业务实体双向映射转换器
enum RecordMappers {

    static func mapToContact(from chatModel: MessageChatModel) -> Contact {
        return Contact(
            id: chatModel.uid ?? (chatModel.identifier ?? 0),
            name: chatModel.name ?? "",
            nickName: chatModel.nickName ?? "",
            avatar: chatModel.avatar ?? "",
            isShowName: chatModel.isShowName,
            chatType: chatModel.chatType ?? 1
        )
    }

    static func mapToChatModel(from contact: Contact) -> MessageChatModel {
        let model = MessageChatModel()
        model.uid = contact.id
        model.name = contact.name
        model.nickName = contact.nickName
        model.avatar = contact.avatar
        model.isShowName = contact.isShowName
        model.chatType = contact.chatType
        return model
    }

    static func mapToMessage(from item: MessageItem) -> Message {
        return Message(
            id: item.messageId ?? 0,
            chatId: item.chatId ?? 0,
            content: item.message ?? "",
            type: MessageType(rawValue: item.msgType ?? 1) ?? .text,
            direction: MessageDirection(rawValue: item.sendType ?? 0) ?? .outgoing,
            senderName: item.name ?? "",
            senderAvatar: item.avatar ?? "",
            timestamp: item.date ?? Date().timestampString,
            imageURL: item.image ?? "",
            videoURL: item.video ?? "",
            chatType: item.chatType ?? 1
        )
    }

    static func mapToMessageItem(from message: Message) -> MessageItem {
        let item = MessageItem()
        if message.id > 0 {
            item.messageId = message.id
        }
        item.chatId = message.chatId
        item.message = message.content
        item.msgType = message.type.rawValue
        item.sendType = message.direction.rawValue
        item.name = message.senderName
        item.avatar = message.senderAvatar
        item.date = message.timestamp
        item.image = message.imageURL
        item.video = message.videoURL
        item.chatType = message.chatType
        return item
    }

    static func mapToConversation(from item: MessageItem) -> Conversation {
        let type = MessageType(rawValue: item.msgType ?? 1) ?? .text
        let subtitle: String
        switch type {
        case .text:
            subtitle = item.message ?? ""
        case .image:
            subtitle = AppStrings.chatMessageTagImage
        case .video:
            subtitle = AppStrings.chatMessageTagVideo
        }

        let nick = item.nickName ?? ""
        let fallbackName = item.name ?? ""
        let title = nick.isBlank ? fallbackName : nick

        return Conversation(
            chatId: item.chatId ?? 0,
            title: title,
            subtitle: subtitle,
            avatar: item.avatar ?? "",
            lastTimestamp: item.date ?? "",
            unreadCount: item.unReadCount ?? 0,
            chatType: item.chatType ?? 1,
            latestMessageType: type
        )
    }
}
