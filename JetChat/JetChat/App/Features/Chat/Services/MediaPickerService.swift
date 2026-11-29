//
//  MediaPickerService.swift
//  JetChat
//
//  Copyright © 2026 Jett. All rights reserved.
//

import AVFoundation
import OSLog
import Photos
import UIKit
import ZLPhotoBrowser

/// 相册媒体选择模式。
enum MediaPickerMode {
    case image
    case video
}

/// 已经从系统相册提取并缓存到应用沙盒的媒体文件。
enum SelectedMedia {
    /// 聊天图片的本地 `file://` 地址。
    case image(URL)
    /// 聊天视频及其本地缩略图地址；缩略图生成失败时允许为空。
    case video(videoURL: URL, coverURL: URL?)
}

/// 相册媒体选择错误。
enum MediaPickerError: LocalizedError {
    case unsupportedAsset
    case exportSessionUnavailable
    case exportFailed(String)
    case fileWriteFailed

    var errorDescription: String? {
        switch self {
        case .unsupportedAsset:
            return AppStrings.mediaErrorUnsupportedType
        case .exportSessionUnavailable:
            return AppStrings.mediaErrorExportSessionFailed
        case let .exportFailed(message):
            return AppStrings.format("media_error_export_failed_format", message)
        case .fileWriteFailed:
            return AppStrings.mediaErrorWriteFailed
        }
    }
}

/// 基于 `ZLPhotoBrowser` 的相册图片与视频选择服务。
///
/// 服务负责隔离第三方选择器的配置、生命周期和媒体导出逻辑，调用方只接收可直接持久化的本地 URL。
@MainActor
final class MediaPickerService {

    private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "JetChat", category: "MediaPicker")
    private let mediaDirectoryName = "ChatMedia"
    private var picker: ZLPhotoPicker?
    private var completion: ((Result<SelectedMedia, Error>) -> Void)?

    deinit {
        picker = nil
        completion = nil
    }

    /// 从指定控制器展示相册选择器。
    /// - Parameters:
    ///   - presenter: 负责展示选择器的控制器。
    ///   - mode: 只允许选择图片或只允许选择视频。
    ///   - completion: 在主线程返回缓存后的媒体文件或结构化错误。
    func present(
        from presenter: UIViewController,
        mode: MediaPickerMode,
        completion: @escaping (Result<SelectedMedia, Error>) -> Void
    ) {
        guard presenter.presentedViewController == nil else {
            logger.warning("Media picker presentation skipped because another controller is already presented.")
            return
        }

        configurePhotoBrowser(for: mode)

        let picker = ZLPhotoPicker()
        self.picker = picker
        self.completion = completion

        picker.selectImageBlock = { [weak self] results, _ in
            guard let self = self else { return }
            guard let result = results.first else {
                self.finish(with: .failure(MediaPickerError.unsupportedAsset))
                return
            }

            switch (mode, result.asset.mediaType) {
            case (.image, .image):
                self.cachePickedImage(result.image)
            case (.video, .video):
                self.cachePickedVideo(result)
            default:
                self.finish(with: .failure(MediaPickerError.unsupportedAsset))
            }
        }

        picker.selectImageRequestErrorBlock = { [weak self] _, _ in
            self?.finish(with: .failure(MediaPickerError.unsupportedAsset))
        }

        picker.cancelBlock = { [weak self] in
            self?.clearSelection()
        }

        picker.showPhotoLibrary(sender: presenter)
    }

    private func configurePhotoBrowser(for mode: MediaPickerMode) {
        // ZLPhotoBrowser 使用进程级单例配置，因此在每次展示前显式覆盖所有会影响媒体类型的选项。
        let configuration = ZLPhotoConfiguration.default()
        configuration.maxSelectCount = 1
        configuration.allowMixSelect = false
        configuration.allowSelectImage = mode == .image
        configuration.allowSelectVideo = mode == .video
        configuration.allowSelectGif = mode == .image
        configuration.allowSelectLivePhoto = false
        configuration.allowSelectOriginal = true
        configuration.allowEditImage = false
        configuration.allowEditVideo = false
        configuration.allowTakePhotoInLibrary = false
        configuration.downloadVideoBeforeSelecting = false
    }

    private func cachePickedImage(_ image: UIImage) {
        do {
            guard let data = image.jpegData(compressionQuality: 0.88) else {
                throw MediaPickerError.fileWriteFailed
            }
            let fileURL = try makeMediaFileURL(prefix: "chat_image", extension: "jpg")
            try data.write(to: fileURL, options: .atomic)
            finish(with: .success(.image(fileURL)))
        } catch {
            logger.error("Failed to cache selected image: \(error.localizedDescription, privacy: .public)")
            finish(with: .failure(error))
        }
    }

    private func cachePickedVideo(_ result: ZLResultModel) {
        let options = PHVideoRequestOptions()
        options.deliveryMode = .highQualityFormat
        // 用户明确选择 iCloud 视频时允许下载，避免本地无缓存导致静默失败。
        options.isNetworkAccessAllowed = true

        PHImageManager.default().requestAVAsset(forVideo: result.asset, options: options) { [weak self] asset, _, info in
            Task { @MainActor [weak self] in
                guard let self = self else { return }

                if let error = info?[PHImageErrorKey] as? Error {
                    self.finish(with: .failure(error))
                    return
                }

                guard let asset = asset else {
                    self.finish(with: .failure(MediaPickerError.unsupportedAsset))
                    return
                }

                self.exportVideo(asset, coverImage: result.image)
            }
        }
    }

    private func exportVideo(_ asset: AVAsset, coverImage: UIImage) {
        // 如果资源本身就是本地存在的标准 mp4 或 mov 文件，直接复制提高性能并避免转码失败
        if let urlAsset = asset as? AVURLAsset {
            let originalURL = urlAsset.url
            if originalURL.isFileURL {
                let ext = originalURL.pathExtension.lowercased()
                if ext == "mp4" || ext == "mov" {
                    do {
                        let targetURL = try makeMediaFileURL(prefix: "chat_video", extension: ext)
                        if FileManager.default.fileExists(atPath: targetURL.path) {
                            try FileManager.default.removeItem(at: targetURL)
                        }
                        try FileManager.default.copyItem(at: originalURL, to: targetURL)
                        let coverURL = try cacheVideoCover(coverImage)
                        finish(with: .success(.video(videoURL: targetURL, coverURL: coverURL)))
                        return
                    } catch {
                        // 复制失败时继续走导出流程
                    }
                }
            }
        }

        guard let exportSession = AVAssetExportSession(
            asset: asset,
            presetName: AVAssetExportPresetHighestQuality
        ) else {
            finish(with: .failure(MediaPickerError.exportSessionUnavailable))
            return
        }

        let fileExtension: String
        if exportSession.supportedFileTypes.contains(.mp4) {
            exportSession.outputFileType = .mp4
            fileExtension = "mp4"
        } else if exportSession.supportedFileTypes.contains(.mov) {
            exportSession.outputFileType = .mov
            fileExtension = "mov"
        } else if let supportedType = exportSession.supportedFileTypes.first {
            exportSession.outputFileType = supportedType
            fileExtension = (supportedType == .mov) ? "mov" : "mp4"
        } else {
            finish(with: .failure(MediaPickerError.exportSessionUnavailable))
            return
        }

        do {
            let videoURL = try makeMediaFileURL(prefix: "chat_video", extension: fileExtension)
            nonisolated(unsafe) let exporter = exportSession
            exporter.outputURL = videoURL
            let coverURL = try cacheVideoCover(coverImage)

            exporter.exportAsynchronously { [weak self] in
                let didComplete = exporter.status == .completed
                let wasCancelled = exporter.status == .cancelled
                let errorDescription = exporter.error?.localizedDescription

                Task { @MainActor [weak self] in
                    guard let self = self else { return }

                    switch (didComplete, wasCancelled) {
                    case (true, _):
                        self.finish(with: .success(.video(videoURL: videoURL, coverURL: coverURL)))
                    case (_, true):
                        try? FileManager.default.removeItem(at: videoURL)
                        if let coverURL = coverURL {
                            try? FileManager.default.removeItem(at: coverURL)
                        }
                        self.clearSelection()
                    default:
                        let message = errorDescription ?? AppStrings.mediaErrorExportIncomplete
                        self.logger.error("Video export failed: \(message, privacy: .public)")
                        try? FileManager.default.removeItem(at: videoURL)
                        if let coverURL = coverURL {
                            try? FileManager.default.removeItem(at: coverURL)
                        }
                        self.finish(with: .failure(MediaPickerError.exportFailed(message)))
                    }
                }
            }
        } catch {
            logger.error("Failed to prepare video export: \(error.localizedDescription, privacy: .public)")
            finish(with: .failure(error))
        }
    }

    private func cacheVideoCover(_ image: UIImage) throws -> URL? {
        guard let data = image.jpegData(compressionQuality: 0.82) else {
            return nil
        }
        let coverURL = try makeMediaFileURL(prefix: "chat_video_cover", extension: "jpg")
        try data.write(to: coverURL, options: .atomic)
        return coverURL
    }

    private func makeMediaFileURL(prefix: String, extension fileExtension: String) throws -> URL {
        let directory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(mediaDirectoryName, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
            .appendingPathComponent("\(prefix)_\(UUID().uuidString)")
            .appendingPathExtension(fileExtension)
    }

    private func finish(with result: Result<SelectedMedia, Error>) {
        let callback = completion
        clearSelection()
        callback?(result)
    }

    private func clearSelection() {
        picker = nil
        completion = nil
    }
}
