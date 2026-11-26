//
//  FYMessageViewModel.swift
//  FY-JetChat
//
//  Created by fangyuan on 2020/1/3.
//  Copyright © 2020 iOS.Jet. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa
import HandyJSON
import JXPhotoBrowser
import Kingfisher
import AVKit

/// 纯 Swift 媒体浏览数据项（支持图片与视频）
public class FYMediaBrowseItem: NSObject {
    public let isVideo: Bool
    public let mediaURL: URL?
    public let coverURL: URL?
    public weak var sourceView: UIView?

    public init(isVideo: Bool, mediaURL: URL?, coverURL: URL? = nil, sourceView: UIView? = nil) {
        self.isVideo = isVideo
        self.mediaURL = mediaURL
        self.coverURL = coverURL
        self.sourceView = sourceView
        super.init()
    }
}

/// 基于 `JXPhotoBrowser` 的纯 Swift 图片与视频缩放转场浏览器管理器
public final class FYPhotoBrowserManager: NSObject, JXPhotoBrowserDelegate {
    public static let shared = FYPhotoBrowserManager()

    private var items: [FYMediaBrowseItem] = []
    private var dynamicSourceProvider: ((Int) -> UIView?)?

    /// 展示纯 Swift `JXPhotoBrowser` 图片/视频浏览控制器
    /// - Parameters:
    ///   - items: 媒体项列表
    ///   - initialIndex: 初始展示索引
    ///   - fromVC: 宿主控制器
    ///   - sourceProvider: 按索引动态返回源缩略图视图以支持 Zoom 缩放转场
    public func present(
        items: [FYMediaBrowseItem],
        initialIndex: Int = 0,
        from fromVC: UIViewController? = nil,
        sourceProvider: ((Int) -> UIView?)? = nil
    ) {
        guard !items.isEmpty else { return }
        let safeIndex = max(0, min(initialIndex, items.count - 1))
        let targetItem = items[safeIndex]

        guard let presenter = fromVC ?? UIViewController.currentViewController() else { return }

        // 视频项：使用系统原生 AVPlayerViewController 流畅播放本地与网络视频
        if targetItem.isVideo, let videoURL = targetItem.mediaURL {
            let playerVC = AVPlayerViewController()
            playerVC.player = AVPlayer(url: videoURL)
            presenter.present(playerVC, animated: true) {
                playerVC.player?.play()
            }
            return
        }

        self.items = items
        self.dynamicSourceProvider = sourceProvider

        let browser = JXPhotoBrowserViewController()
        browser.delegate = self
        browser.initialIndex = safeIndex
        browser.transitionType = .zoom
        browser.isLoopingEnabled = items.count > 1

        let indicator = JXPageIndicatorOverlay()
        indicator.position = .bottom(padding: max(20, kSafeAreaBottom + 12))
        indicator.hidesForSinglePage = true
        browser.addOverlay(indicator)

        browser.present(from: presenter)
    }

    /// 便捷展示一组图片 URL 字符串
    public func presentImages(
        urls: [String],
        initialIndex: Int = 0,
        from fromVC: UIViewController? = nil,
        sourceProvider: ((Int) -> UIView?)? = nil
    ) {
        let mediaItems = urls.enumerated().map { idx, urlStr in
            FYMediaBrowseItem(
                isVideo: false,
                mediaURL: urlStr.URLValue,
                coverURL: urlStr.URLValue,
                sourceView: sourceProvider?(idx)
            )
        }
        present(items: mediaItems, initialIndex: initialIndex, from: fromVC, sourceProvider: sourceProvider)
    }

    // MARK: - JXPhotoBrowserDelegate

    public func numberOfItems(in browser: JXPhotoBrowserViewController) -> Int {
        return items.count
    }

    public func photoBrowser(_ browser: JXPhotoBrowserViewController, cellForItemAt index: Int, at indexPath: IndexPath) -> JXPhotoBrowserAnyCell {
        let cell = browser.dequeueReusableCell(withReuseIdentifier: JXZoomImageCell.reuseIdentifier, for: indexPath) as! JXZoomImageCell
        if let item = items[safe: index] {
            let thumbImage = (thumbnailView(at: index) as? UIImageView)?.image ?? R.image.ic_placeholder()
            if let url = item.mediaURL {
                cell.imageView.kf.setImage(with: url, placeholder: thumbImage) { [weak cell] _ in
                    cell?.setNeedsLayout()
                }
            } else {
                cell.imageView.image = thumbImage
            }
        }
        return cell
    }

    public func photoBrowser(_ browser: JXPhotoBrowserViewController, thumbnailViewAt index: Int) -> UIView? {
        return thumbnailView(at: index)
    }

    private func thumbnailView(at index: Int) -> UIView? {
        if let view = dynamicSourceProvider?(index) {
            return view
        }
        return items[safe: index]?.sourceView
    }
}

public enum ChatDataType {
    case none
    case text
    case image
    case video
    case autoSend
}

public enum BrowserTypeData {
    case none
    case image
    case video
}

class FYMessageViewModel: BaseViewModel, ViewModelType {

    /// 消息类型
    var messageType = BehaviorRelay<ChatDataType>(value: .none)
    /// 浏览图片&视频类型
    var browserType = BehaviorRelay<BrowserTypeData>(value: .none)

    /// 文本
    var content = BehaviorRelay<String>(value: "")
    /// 用户从相册选择的真实图片本地缓存 URL（为空时回退至默认示例图片）
    var pickedImageURL = BehaviorRelay<String?>(value: nil)
    /// 用户从相册选择的视频本地缓存 URL
    var pickedVideoURL = BehaviorRelay<String?>(value: nil)
    /// 用户从相册选择的视频缩略图本地缓存 URL
    var pickedVideoCoverURL = BehaviorRelay<String?>(value: nil)
    /// 图片索引
    var imageIndex = BehaviorRelay<Int>(value: 0)

    weak var tableView: UITableView?
    var chatModel: FYMessageChatModel?

    /// 图片视频浏览
    var dataSource = BehaviorRelay<[FYMessageItem]>.init(value: [])
    var browserIndexs = BehaviorRelay<[Int: Int]>.init(value: [:])

    // MARK: - Transform

    struct Input {
        let makeMessage: Observable<Void>
        let makeBrowser: Observable<Void>
    }

    struct Output {
        let message: BehaviorRelay<FYMessageItem>
        let browser: BehaviorRelay<[AnyObject]>
    }

    func transform(input: FYMessageViewModel.Input) -> FYMessageViewModel.Output {
        let outMessage = BehaviorRelay<FYMessageItem>(value: FYMessageItem())
        let outBrowsers = BehaviorRelay<[AnyObject]>(value: [])

        // 发送消息
        input.makeMessage.flatMapLatest ({ [weak self]() -> Single<FYMessageItem> in
            guard let self = self else {
                return Single.never()
            }

            if (self.messageType.value == .text) {
                return self.makeChatTextMessage().trackActivity(self.loading).asSingle()
            }else if (self.messageType.value == .image) {
                return self.makeChatImageMessage().trackActivity(self.loading).asSingle()
            }else if (self.messageType.value == .video) {
                return self.makeChatVideoMessage().trackActivity(self.loading).asSingle()
            }else if (self.messageType.value == .autoSend) {
                return self.makeChatGroupAutoSend().trackActivity(self.loading).asSingle()
            }else {
                return Single.never()
            }
        })
            .asObservable()
            .subscribe(onNext: { (data) in
                outMessage.accept(data)
            }).disposed(by: rx.disposeBag)

        // 浏览图片
        input.makeBrowser.flatMapLatest ({ [weak self]() -> Single<[AnyObject]> in
            guard let self = self else {
                return Single.never()
            }

            if (self.browserType.value == .image) {
                return self.makeBrowserImagesData().trackActivity(self.loading).asSingle()
            }else if (self.browserType.value == .video) {
                return self.makeBrowserVideosData().trackActivity(self.loading).asSingle()
            }else {
                return Single.never()
            }
        })
            .asObservable()
            .subscribe(onNext: { (objects) in
                outBrowsers.accept(objects)
            }).disposed(by: rx.disposeBag)

        return Output(message: outMessage, browser: outBrowsers)
    }

    // MARK: - init

    init(chatModel: FYMessageChatModel) {
        super.init()

        self.chatModel = chatModel
    }
}

// MARK: - Configuration Message

extension FYMessageViewModel {

    /// 文本消息
    private func makeChatTextMessage() -> Single<FYMessageItem> {
        return Single<FYMessageItem>.create { [weak self] single in
            guard let self = self else {
                return Disposables.create()
            }
            let random = arc4random() % 9
            let msgItem = FYMessageItem()
            msgItem.message = self.content.value
            msgItem.chatId = self.chatModel?.uid
            if self.chatModel?.chatType == 1 {
                msgItem.sendType = random % 2 == 0 ? 1 : 0
                if self.chatModel?.nickName.isBlank == false {
                    msgItem.name = random % 2 == 0 ? self.chatModel?.nickName : "逆流而上"
                }else {
                    msgItem.name = random % 2 == 0 ? self.chatModel?.name : "逆流而上"
                }
                msgItem.avatar = random % 2 == 0 ? self.chatModel?.avatar : "https://img2.woyaogexing.com/2019/11/27/d1dddb1e1faf4b578f12b28a08b04174!400x400.jpeg"
            }else {
                msgItem.sendType = 0
                msgItem.name = "逆流而上"
                msgItem.avatar = "https://img2.woyaogexing.com/2019/11/27/d1dddb1e1faf4b578f12b28a08b04174!400x400.jpeg"
            }

            msgItem.date = Date().string(withFormat: "yyyy-MM-dd HH:mm:ss")
            msgItem.msgType = 1 //文字
            msgItem.chatType = self.chatModel?.chatType

            single(.success(msgItem))
            return Disposables.create()
        }
    }


    /// 图片消息
    private func makeChatImageMessage() -> Single<FYMessageItem> {
        return Single<FYMessageItem>.create { [weak self] single in
            guard let self = self else {
                return Disposables.create()
            }
            let random = arc4random() % 9
            let msgItem = FYMessageItem()
            msgItem.chatId = self.chatModel?.uid

            if self.chatModel?.chatType == 1 {
                msgItem.sendType = random % 2 == 0 ? 1 : 0
                if self.chatModel?.nickName.isBlank == false {
                    msgItem.name = random % 2 == 0 ? self.chatModel?.nickName : "逆流而上"
                    msgItem.nickName = random % 2 == 0 ? self.chatModel?.nickName : "逆流而上"
                }else {
                    msgItem.name = random % 2 == 0 ? self.chatModel?.name : "逆流而上"
                }
                msgItem.avatar = random % 2 == 0 ? self.chatModel?.avatar : "https://img2.woyaogexing.com/2019/11/27/d1dddb1e1faf4b578f12b28a08b04174!400x400.jpeg"
            }else {
                msgItem.sendType = 0
                msgItem.name = "逆流而上"
                msgItem.avatar = "https://img2.woyaogexing.com/2019/11/27/d1dddb1e1faf4b578f12b28a08b04174!400x400.jpeg"
            }

            msgItem.date = Date().string(withFormat: "yyyy-MM-dd HH:mm:ss")
            if let customImageURL = self.pickedImageURL.value, !customImageURL.isEmpty {
                msgItem.image = customImageURL
                msgItem.sendType = 0
                msgItem.name = "逆流而上"
                msgItem.avatar = "https://img2.woyaogexing.com/2019/11/27/d1dddb1e1faf4b578f12b28a08b04174!400x400.jpeg"
                self.pickedImageURL.accept(nil)
            } else {
                msgItem.image = random % 2 == 0 ? "http://img2.woyaogexing.com/2022/04/27/76d9d570d2004c9ba326587045dede07!360x640.jpeg" : "http://img2.woyaogexing.com/2022/04/27/fcc7c52df7454e1680a6625cc3fea7b0.jpeg"
            }
            msgItem.msgType = 2 //图片
            msgItem.message = "【图片】"
            msgItem.chatType = self.chatModel?.chatType

            single(.success(msgItem))
            return Disposables.create()
        }
    }


    /// 视频消息
    private func makeChatVideoMessage() -> Single<FYMessageItem> {
        return Single<FYMessageItem>.create { [weak self] single in
            guard let self = self else {
                return Disposables.create()
            }
            let random = arc4random() % 9
            let msgItem = FYMessageItem()
            msgItem.chatId = self.chatModel?.uid

            if self.chatModel?.chatType == 1 {
                msgItem.sendType = random % 2 == 0 ? 1 : 0
                if self.chatModel?.nickName.isBlank == false {
                    msgItem.name = random % 2 == 0 ? self.chatModel?.nickName : "逆流而上"
                    msgItem.nickName = random % 2 == 0 ? self.chatModel?.nickName : "逆流而上"
                }else {
                    msgItem.name = random % 2 == 0 ? self.chatModel?.name : "逆流而上"
                }
                msgItem.avatar = random % 2 == 0 ? self.chatModel?.avatar : "https://img2.woyaogexing.com/2019/11/27/d1dddb1e1faf4b578f12b28a08b04174!400x400.jpeg"
            }else {
                msgItem.sendType = 0
                msgItem.name = "逆流而上"
                msgItem.avatar = "https://img2.woyaogexing.com/2019/11/27/d1dddb1e1faf4b578f12b28a08b04174!400x400.jpeg"
            }

            msgItem.date = Date().string(withFormat: "yyyy-MM-dd HH:mm:ss")
            if let customVideoURL = self.pickedVideoURL.value, !customVideoURL.isEmpty {
                msgItem.video = customVideoURL
                msgItem.image = self.pickedVideoCoverURL.value
                msgItem.sendType = 0
                msgItem.name = "逆流而上"
                msgItem.avatar = "https://img2.woyaogexing.com/2019/11/27/d1dddb1e1faf4b578f12b28a08b04174!400x400.jpeg"
                self.pickedVideoURL.accept(nil)
                self.pickedVideoCoverURL.accept(nil)
            } else {
                msgItem.image = random % 2 == 0 ? "http://img2.woyaogexing.com/2022/04/25/e484edc5029c41fda2e0dbf1b4310818.jpeg" : "http://img2.woyaogexing.com/2022/04/28/69f49803d9ea443c84c88907e8e76879.jpeg"
                msgItem.video = random % 2 == 0 ? "localVideo0.mp4" : "https://aweme.snssdk.com/aweme/v1/playwm/?video_id=v0200ff00000bdkpfpdd2r6fb5kf6m50&line=0.mp4"
            }
            msgItem.msgType = 3 //视频
            msgItem.message = "【视频】"
            msgItem.chatType = self.chatModel?.chatType


            single(.success(msgItem))
            return Disposables.create()
        }
    }


    /// 自动发送文本信息
    private func makeChatAutoSendText() -> Single<FYMessageItem> {

        return Single<FYMessageItem>.create { [weak self] single in
            guard let self = self else {
                return Disposables.create()
            }
            let random = arc4random() % 20
            let msgItem = FYMessageItem()
            msgItem.message = random % 2 == 0 ? "😬😬😬😬😬😬你觉得今天天气如何呢？" : "周末一起去郊游吧😸😸😸😸😸"
            msgItem.chatId = self.chatModel?.uid
            msgItem.sendType = 1
            msgItem.name = random % 2 == 0 ? "彩虹天堂🌈" : "惊鸿一面🍎"
            msgItem.avatar = random % 2 == 0 ? "https://img2.woyaogexing.com/2019/11/23/593796f9c01c43ca8c44b6501a45db90!400x400.jpeg" : "https://img2.woyaogexing.com/2019/11/11/4f3352cc750c4648a1c7e320cf045fbc!400x400.jpeg"
            msgItem.date = Date().string(withFormat: "yyyy-MM-dd HH:mm:ss")
            msgItem.msgType = 1 //文字
            msgItem.chatType = self.chatModel?.chatType


            single(.success(msgItem))
            return Disposables.create()
        }
    }


    /// 模拟群组群员自动发送消息
    private func makeChatGroupAutoSend() -> Single<FYMessageItem> {
        let random = arc4random() % 3

        switch random {
        case 0:
            return makeChatImageMessage()
        case 1:
            return makeChatVideoMessage()
        default:
            return makeChatAutoSendText()
        }
    }
}


// MARK: - Configuration ImageData

extension FYMessageViewModel {

    private func makeBrowserImagesData() -> Single<[AnyObject]> {
        return Single<[AnyObject]>.create { [weak self] single in
            guard let self = self else {
                return Disposables.create()
            }
            var indexs: [Int: Int] = [:]
            var images: [FYMediaBrowseItem] = []

            var imageIndex = 0
            for (index, model) in self.dataSource.value.enumerated() {
                if model.msgType == 2, let imgUrlStr = model.image {
                    let data = FYMediaBrowseItem(
                        isVideo: false,
                        mediaURL: imgUrlStr.URLValue,
                        coverURL: imgUrlStr.URLValue,
                        sourceView: self.projectiveViewAtRow(index)
                    )
                    images.append(data)
                    imageIndex += 1 //图片索引
                }

                indexs[index] = imageIndex
            }

            self.browserIndexs.accept(indexs)

            single(.success(images))
            return Disposables.create()
        }
    }

    private func makeBrowserVideosData() -> Single<[AnyObject]> {
        return Single<[AnyObject]>.create { [weak self] single in
            guard let self = self else {
                return Disposables.create()
            }
            var videos: [FYMediaBrowseItem] = []
            var indexs: [Int: Int] = [:]

            var videoIndex = 0
            for (index, model) in self.dataSource.value.enumerated() {
                if model.msgType == 3, let videoStr = model.video {
                    let projective = self.projectiveViewAtRow(index)
                    if let videoURL = self.resolveVideoURL(videoStr) {
                        let data = FYMediaBrowseItem(
                            isVideo: true,
                            mediaURL: videoURL,
                            coverURL: model.image?.URLValue,
                            sourceView: projective
                        )
                        videos.append(data)
                        videoIndex += 1
                    }
                }

                indexs[index] = videoIndex
            }

            self.browserIndexs.accept(indexs)

            single(.success(videos))
            return Disposables.create()
        }
    }

    private func resolveVideoURL(_ rawValue: String) -> URL? {
        if let url = URL(string: rawValue),
           let scheme = url.scheme?.lowercased(),
           scheme == "http" || scheme == "https" {
            return url
        }

        if let url = URL(string: rawValue), url.isFileURL {
            return FileManager.default.fileExists(atPath: url.path) ? url : nil
        }

        if let path = Bundle.main.path(
            forResource: rawValue.deletingPathExtension,
            ofType: rawValue.pathExtension
        ) {
            return URL(fileURLWithPath: path)
        }

        return nil
    }


    private func projectiveViewAtRow(_ row: Int) -> UIView {
        guard let table = tableView else {
            return UIView()
        }

        let indexPath = IndexPath(row: row, section: 0)
        if let imageCell = table.cellForRow(at: indexPath) as? FYImageMessageCell {
            return imageCell.pictureView
        }else {
            let videoCell = table.cellForRow(at: indexPath) as? FYVideoMessageCell
            return videoCell?.videoImageView ?? UIView()
        }
    }
}
