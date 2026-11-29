//
//  DataRepositories.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxRelay
import WCDBSwift

// MARK: - WCDBContactRepository

/// 联系人数据仓库实现类，负责通过 WCDB 底层对联系人信息进行增删改查与响应式流派发。
public final class WCDBContactRepository: ContactRepositoryType {

    private let contactsRelay = BehaviorRelay<[Contact]>(value: [])
    private let database = DatabaseProvider.shared

    public init() {
        reloadContacts()
    }

    public func observeContacts() -> Observable<[Contact]> {
        return contactsRelay.asObservable()
    }

    public func getContact(byId id: Int) -> Observable<Contact?> {
        return Observable.create { [weak self] observer in
            guard let self = self else { return Disposables.create() }
            self.database.performAsync { db in
                let query = MessageChatModel.Properties.uid == id
                let result = (try? db.getObject(fromTable: DatabaseProvider.chatTable, where: query)) as MessageChatModel?
                let contact = result.map { RecordMappers.mapToContact(from: $0) }
                observer.onNext(contact)
                observer.onCompleted()
            }
            return Disposables.create()
        }
    }

    public func updateRemark(id: Int, newRemark: String) -> Observable<Void> {
        return Observable.create { [weak self] observer in
            guard let self = self else { return Disposables.create() }
            self.database.performAsync { db in
                let query = MessageChatModel.Properties.uid == id
                if let model: MessageChatModel = try? db.getObject(fromTable: DatabaseProvider.chatTable, where: query) {
                    model.nickName = newRemark
                    try? db.update(table: DatabaseProvider.chatTable, on: MessageChatModel.Properties.nickName, with: model, where: query)
                }

                // 同步更新会话表中的昵称
                let sessionQuery = MessageItem.Properties.chatId == id
                if let session: MessageItem = try? db.getObject(fromTable: DatabaseProvider.sessionTable, where: sessionQuery) {
                    session.nickName = newRemark
                    try? db.update(table: DatabaseProvider.sessionTable, on: MessageItem.Properties.nickName, with: session, where: sessionQuery)
                }

                self.reloadContacts()
                observer.onNext(())
                observer.onCompleted()
            }
            return Disposables.create()
        }
    }

    public func addMockContact() -> Observable<Void> {
        return Observable.create { [weak self] observer in
            guard let self = self else { return Disposables.create() }
            let uid = Int.random(in: 10000...99999)
            let chat = MessageChatModel()
            chat.uid = uid
            chat.name = AppStrings.contactsUsernamePrefix + "\(uid)"
            chat.nickName = AppStrings.contactsUsernamePrefix + "\(uid)"
            chat.avatar = "http://img.duoziwang.com/2019/02/04232036664241.jpg"
            chat.isShowName = true
            chat.chatType = 1
            DataBaseQueryHelper.shared.insertFromChat(chat)
            self.reloadContacts()
            observer.onNext(())
            observer.onCompleted()
            return Disposables.create()
        }
    }

    public func clearAllContacts() -> Observable<Void> {
        return Observable.create { [weak self] observer in
            guard let self = self else { return Disposables.create() }
            DataBaseQueryHelper.shared.deleteFromChatsWithType(1)
            self.reloadContacts()
            observer.onNext(())
            observer.onCompleted()
            return Disposables.create()
        }
    }

    private func reloadContacts() {
        database.performAsync { [weak self] db in
            let query = MessageChatModel.Properties.chatType == 1
            let models: [MessageChatModel] = (try? db.getObjects(fromTable: DatabaseProvider.chatTable, where: query)) ?? []
            let contacts = models.map { RecordMappers.mapToContact(from: $0) }
            self?.contactsRelay.accept(contacts)
        }
    }
}

// MARK: - WCDBConversationRepository

/// 会话数据仓库实现类，负责管理会话记录的持久化、未读数统计及响应式更新。
public final class WCDBConversationRepository: ConversationRepositoryType {

    private let conversationsRelay = BehaviorRelay<[Conversation]>(value: [])
    private let database = DatabaseProvider.shared

    public init() {
        reloadConversations()
    }

    public func observeConversations() -> Observable<[Conversation]> {
        return conversationsRelay.asObservable()
    }

    public func observeTotalUnreadCount() -> Observable<Int> {
        return conversationsRelay
            .map { list in list.reduce(0) { $0 + $1.unreadCount } }
    }

    public func markAllAsRead() -> Observable<Void> {
        return Observable.create { [weak self] observer in
            guard let self = self else { return Disposables.create() }
            self.database.performAsync { db in
                DataBaseQueryHelper.shared.clearAllUnreadCounts()
                self.reloadConversations()
                observer.onNext(())
                observer.onCompleted()
            }
            return Disposables.create()
        }
    }

    public func deleteConversation(chatId: Int) -> Observable<Void> {
        return Observable.create { [weak self] observer in
            guard let self = self else { return Disposables.create() }
            self.database.performAsync { db in
                let query = MessageItem.Properties.chatId == chatId
                try? db.delete(fromTable: DatabaseProvider.sessionTable, where: query)
                self.reloadConversations()
                observer.onNext(())
                observer.onCompleted()
            }
            return Disposables.create()
        }
    }

    public func reloadConversations() {
        database.performAsync { [weak self] db in
            let items: [MessageItem] = (try? db.getObjects(fromTable: DatabaseProvider.sessionTable)) ?? []
            let conversations = items.map { RecordMappers.mapToConversation(from: $0) }
            self?.conversationsRelay.accept(conversations)
        }
    }
}

// MARK: - WCDBMessageRepository

/// 聊天消息数据仓库实现类，负责消息的存储、分页查询、发送状态流转与本地缓存。
public final class WCDBMessageRepository: MessageRepositoryType {

    private let database = DatabaseProvider.shared

    public init() { }

    public func observeMessages(forChatId chatId: Int) -> Observable<[Message]> {
        return Observable.create { [weak self] observer in
            guard let self = self else { return Disposables.create() }
            self.database.performAsync { db in
                let query = MessageItem.Properties.chatId == chatId
                let items: [MessageItem] = (try? db.getObjects(
                    fromTable: DatabaseProvider.messageTable,
                    where: query,
                    orderBy: [MessageItem.Properties.messageId.asOrder(by: .ascending)]
                )) ?? []
                let messages = items.map { RecordMappers.mapToMessage(from: $0) }
                observer.onNext(messages)
                observer.onCompleted()
            }
            return Disposables.create()
        }
    }

    public func sendMessage(_ message: Message) -> Observable<Void> {
        return Observable.create { [weak self] observer in
            guard let self = self else { return Disposables.create() }
            self.database.performAsync { _ in
                let item = RecordMappers.mapToMessageItem(from: message)
                DataBaseQueryHelper.shared.insertFromMessage(item)
                observer.onNext(())
                observer.onCompleted()
            }
            return Disposables.create()
        }
    }

    public func forwardMessage(_ message: Message, toChatId targetChatId: Int, chatType: Int) -> Observable<Void> {
        let forwarded = Message(
            chatId: targetChatId,
            content: message.content,
            type: message.type,
            direction: .outgoing,
            senderName: message.senderName,
            senderAvatar: message.senderAvatar,
            timestamp: Date().timestampString,
            imageURL: message.imageURL,
            videoURL: message.videoURL,
            chatType: chatType
        )
        return sendMessage(forwarded)
    }
}

// MARK: - WCDBGroupRepository

/// 群组数据仓库实现类，负责群组列表拉取、群成员信息及群聊天数据管理。
public final class WCDBGroupRepository: GroupRepositoryType {

    private let groupsRelay = BehaviorRelay<[Contact]>(value: [])
    private let database = DatabaseProvider.shared

    public init() {
        reloadGroups()
    }

    public func observeGroups() -> Observable<[Contact]> {
        return groupsRelay.asObservable()
    }

    public func addMockGroup() -> Observable<Void> {
        return Observable.create { [weak self] observer in
            guard let self = self else { return Disposables.create() }
            let uid = Int.random(in: 10000...99999)
            let chat = MessageChatModel()
            chat.uid = uid
            chat.name = AppStrings.groupNamePrefix + "\(uid)"
            chat.nickName = AppStrings.groupNamePrefix + "\(uid)"
            chat.avatar = "http://img.duoziwang.com/2019/02/04232036664241.jpg"
            chat.isShowName = true
            chat.chatType = 2
            DataBaseQueryHelper.shared.insertFromChat(chat)
            self.reloadGroups()
            observer.onNext(())
            observer.onCompleted()
            return Disposables.create()
        }
    }

    public func clearAllGroups() -> Observable<Void> {
        return Observable.create { [weak self] observer in
            guard let self = self else { return Disposables.create() }
            DataBaseQueryHelper.shared.deleteFromChatsWithType(2)
            self.reloadGroups()
            observer.onNext(())
            observer.onCompleted()
            return Disposables.create()
        }
    }

    private func reloadGroups() {
        database.performAsync { [weak self] db in
            let query = MessageChatModel.Properties.chatType == 2
            let models: [MessageChatModel] = (try? db.getObjects(fromTable: DatabaseProvider.chatTable, where: query)) ?? []
            let groups = models.map { RecordMappers.mapToContact(from: $0) }
            self?.groupsRelay.accept(groups)
        }
    }
}

// MARK: - LocalMomentRepository

/// 朋友圈数据仓库实现类，负责朋友圈动态的分页加载、点赞评论状态持久化与本地缓存调度。
public final class LocalMomentRepository: MomentRepositoryType {

    private let momentsRelay = BehaviorRelay<[Moment]>(value: [])
    private var nextMomentId = 1000

    public init() { }

    public func loadMoments(page: Int) -> Observable<[Moment]> {
        return Observable.create { [weak self] observer in
            guard let self = self else { return Disposables.create() }
            let resourceName = page <= 1 ? "moments1" : "moments2"
            guard let url = Bundle.main.url(forResource: resourceName, withExtension: "json"),
                  let data = try? Data(contentsOf: url) else {
                observer.onError(NSError(domain: "MomentRepository", code: 404, userInfo: [NSLocalizedDescriptionKey: AppStrings.format("moments_error_resource_not_found_format", resourceName)]))
                return Disposables.create()
            }

            do {
                let decoder = JSONDecoder()
                var rawMoments = try decoder.decode([Moment].self, from: data)
                for index in 0..<rawMoments.count {
                    self.nextMomentId += 1
                    var item = rawMoments[index]
                    item = Moment(
                        id: self.nextMomentId,
                        authorName: item.authorName,
                        authorAvatar: item.authorAvatar,
                        content: item.content,
                        location: item.location,
                        publishTime: item.publishTime,
                        imageURLs: item.imageURLs,
                        comments: item.comments,
                        userInfo: item.userInfo
                    )
                    rawMoments[index] = item
                }
                if page <= 1 {
                    self.momentsRelay.accept(rawMoments)
                } else {
                    var current = self.momentsRelay.value
                    current.append(contentsOf: rawMoments)
                    self.momentsRelay.accept(current)
                }
                observer.onNext(self.momentsRelay.value)
                observer.onCompleted()
            } catch {
                observer.onError(error)
            }
            return Disposables.create()
        }
    }

    public func likeMoment(momentId: Int, userName: String) -> Observable<Void> {
        return Observable.create { [weak self] observer in
            guard let self = self else { return Disposables.create() }
            var current = self.momentsRelay.value
            if let index = current.firstIndex(where: { $0.id == momentId }) {
                var moment = current[index]
                if !moment.comments.contains(where: { $0.person == userName && $0.comment == "👍" }) {
                    let like = MomentComment(person: userName, comment: "👍")
                    moment.comments.append(like)
                    current[index] = moment
                    self.momentsRelay.accept(current)
                }
            }
            observer.onNext(())
            observer.onCompleted()
            return Disposables.create()
        }
    }

    public func addComment(momentId: Int, comment: MomentComment) -> Observable<Void> {
        return Observable.create { [weak self] observer in
            guard let self = self else { return Disposables.create() }
            var current = self.momentsRelay.value
            if let index = current.firstIndex(where: { $0.id == momentId }) {
                var moment = current[index]
                moment.comments.append(comment)
                current[index] = moment
                self.momentsRelay.accept(current)
            }
            observer.onNext(())
            observer.onCompleted()
            return Disposables.create()
        }
    }

    public func deleteMoment(momentId: Int) -> Observable<Void> {
        return Observable.create { [weak self] observer in
            guard let self = self else { return Disposables.create() }
            var current = self.momentsRelay.value
            current.removeAll { $0.id == momentId }
            self.momentsRelay.accept(current)
            observer.onNext(())
            observer.onCompleted()
            return Disposables.create()
        }
    }
}
