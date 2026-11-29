//
//  PhotoBrowserManager.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit
import AVKit
import Photos
import Kingfisher
import JXPhotoBrowser

// MARK: - 媒体浏览项模型

/// 纯 Swift 媒体浏览数据项（支持图片与视频缩放转场）
public final class MediaBrowseItem: NSObject {

    // MARK: - Properties

    public let isVideo: Bool
    public let mediaURL: URL?
    public let coverURL: URL?
    public weak var sourceView: UIView?

    // MARK: - Initializer

    public init(
        isVideo: Bool = false,
        mediaURL: URL?,
        coverURL: URL? = nil,
        sourceView: UIView? = nil
    ) {
        self.isVideo = isVideo
        self.mediaURL = mediaURL
        self.coverURL = coverURL
        self.sourceView = sourceView
        super.init()
    }
}

// MARK: - 图片与视频缩放转场浏览器管理器

/// 基于 `JXPhotoBrowser` 的大厂级纯 Swift 图片与视频缩放转场浏览器管理器。
/// 统一管理聊天会话与朋友圈详情的多图缩略图对齐、Zoom 动效、长按保存至相册及本地/网络视频流播放。
public final class PhotoBrowserManager: NSObject, JXPhotoBrowserDelegate {

    // MARK: - Singleton

    public static let shared = PhotoBrowserManager()

    // MARK: - Private Properties

    private var items: [MediaBrowseItem] = []
    private var dynamicSourceProvider: ((Int) -> UIView?)?
    private weak var currentBrowser: JXPhotoBrowserViewController?
    private weak var currentVideoPlayerVC: AVPlayerViewController?
    private var currentVideoURL: URL?

    private override init() {
        super.init()
    }

    // MARK: - Public Presentation Methods

    /// 展示纯 Swift `JXPhotoBrowser` 图片/视频浏览控制器
    /// - Parameters:
    ///   - items: 媒体项列表
    ///   - initialIndex: 初始展示索引
    ///   - fromVC: 宿主控制器
    ///   - sourceProvider: 按索引动态返回源缩略图视图以支持 Zoom 缩放转场
    public func present(
        items: [MediaBrowseItem],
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
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback, options: [])
            try? AVAudioSession.sharedInstance().setActive(true)

            let playerVC = AVPlayerViewController()
            playerVC.player = AVPlayer(url: videoURL)
            playerVC.allowsPictureInPicturePlayback = true
            self.currentVideoPlayerVC = playerVC
            self.currentVideoURL = videoURL

            // 增加视频长按保存手势
            let longPress = UILongPressGestureRecognizer(target: self, action: #selector(handleVideoLongPress(_:)))
            playerVC.view.addGestureRecognizer(longPress)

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
        browser.isLoopingEnabled = false
        self.currentBrowser = browser

        let indicator = JXPageIndicatorOverlay()
        indicator.position = .bottom(padding: max(20, kSafeAreaBottom + 12))
        indicator.hidesForSinglePage = true
        browser.addOverlay(indicator)

        // 增加图片长按保存手势
        let longPress = UILongPressGestureRecognizer(target: self, action: #selector(handlePhotoLongPress(_:)))
        browser.view.addGestureRecognizer(longPress)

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
            MediaBrowseItem(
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
            let rawUrlString = item.mediaURL?.absoluteString ?? item.coverURL?.absoluteString ?? ""
            if !rawUrlString.isEmpty {
                cell.imageView.setImageWithURL(rawUrlString, placeholder: thumbImage ?? R.image.ic_placeholder()!)
            } else {
                cell.imageView.image = thumbImage
            }
            cell.setNeedsLayout()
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

    // MARK: - 长按保存手势与相册写入处理

    @objc private func handlePhotoLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began,
              let browser = currentBrowser else { return }

        var currentImage: UIImage?
        let currentIndex = browser.pageIndex
        let zoomCells = browser.collectionView.visibleCells.compactMap { $0 as? JXZoomImageCell }
        if let cell = zoomCells.first(where: { browser.collectionView.indexPath(for: $0)?.item == currentIndex }) ?? zoomCells.first {
            currentImage = cell.imageView.image
        }

        showMediaActionSheet(
            title: nil,
            message: nil,
            saveActionTitle: AppStrings.photoSaveImage,
            from: browser
        ) { [weak self] in
            guard let self = self else { return }
            if let image = currentImage {
                self.saveImageToAlbum(image)
            } else if let url = self.items[safe: currentIndex]?.mediaURL {
                JTProgressHUD.showStatus(AppStrings.photoDownloadingImage)
                KingfisherManager.shared.retrieveImage(with: url) { [weak self] result in
                    JTProgressHUD.hide()
                    switch result {
                    case .success(let value):
                        self?.saveImageToAlbum(value.image)
                    case .failure(let error):
                        JTProgressHUD.showImageError(AppStrings.format("photo_download_image_failed_format", error.localizedDescription))
                    }
                }
            } else {
                JTProgressHUD.showImageError(AppStrings.photoImageNotReady)
            }
        }
    }

    @objc private func handleVideoLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began,
              let playerVC = currentVideoPlayerVC,
              let videoURL = currentVideoURL else { return }

        showMediaActionSheet(
            title: nil,
            message: nil,
            saveActionTitle: AppStrings.photoSaveVideo,
            from: playerVC
        ) { [weak self] in
            self?.saveVideoToAlbum(videoURL)
        }
    }

    private func showMediaActionSheet(
        title: String?,
        message: String?,
        saveActionTitle: String,
        from vc: UIViewController,
        onSave: @escaping () -> Void
    ) {
        let sheet = ActionSheet(isShowCancel: true, actionTitles: [saveActionTitle])
        sheet.handler = { index in
            if index == 0 {
                onSave()
            }
        }
        vc.present(sheet, animated: true)
    }

    private func saveImageToAlbum(_ image: UIImage) {
        PHPhotoLibrary.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                guard let self = self else { return }
                guard status == .authorized || status == .limited else {
                    JTProgressHUD.showImageError(AppStrings.photoPermissionDenied)
                    return
                }
                UIImageWriteToSavedPhotosAlbum(
                    image,
                    self,
                    #selector(self.image(_:didFinishSavingWithError:contextInfo:)),
                    nil
                )
            }
        }
    }

    @objc private func image(_ image: UIImage, didFinishSavingWithError error: Error?, contextInfo: UnsafeRawPointer) {
        if let error = error {
            JTProgressHUD.showImageError(AppStrings.format("photo_save_failed_format", error.localizedDescription))
        } else {
            JTProgressHUD.showSuccess(AppStrings.photoSavedToAlbum)
        }
    }

    private func saveVideoToAlbum(_ videoURL: URL) {
        PHPhotoLibrary.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                guard let self = self else { return }
                guard status == .authorized || status == .limited else {
                    JTProgressHUD.showImageError(AppStrings.photoPermissionDenied)
                    return
                }

                if videoURL.isFileURL {
                    UISaveVideoAtPathToSavedPhotosAlbum(
                        videoURL.path,
                        self,
                        #selector(self.video(_:didFinishSavingWithError:contextInfo:)),
                        nil
                    )
                } else {
                    JTProgressHUD.showStatus(AppStrings.photoCachingVideo)
                    URLSession.shared.downloadTask(with: videoURL) { [weak self] tempURL, _, error in
                        DispatchQueue.main.async {
                            JTProgressHUD.hide()
                            guard let self = self, let tempURL = tempURL, error == nil else {
                                JTProgressHUD.showImageError(AppStrings.photoDownloadVideoFailed)
                                return
                            }
                            let targetURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("saved_\(Date().timeIntervalSince1970).mp4")
                            try? FileManager.default.copyItem(at: tempURL, to: targetURL)
                            UISaveVideoAtPathToSavedPhotosAlbum(
                                targetURL.path,
                                self,
                                #selector(self.video(_:didFinishSavingWithError:contextInfo:)),
                                nil
                            )
                        }
                    }.resume()
                }
            }
        }
    }

    @objc private func video(_ videoPath: String, didFinishSavingWithError error: Error?, contextInfo: UnsafeRawPointer) {
        if let error = error {
            JTProgressHUD.showImageError(AppStrings.format("photo_save_failed_format", error.localizedDescription))
        } else {
            JTProgressHUD.showSuccess(AppStrings.photoSavedToAlbum)
        }
    }
}
