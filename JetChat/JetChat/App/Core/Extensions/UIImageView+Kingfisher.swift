//
//  UIImageView+Kingfisher.swift
//  JetChat
//
//  Created by iOS.Jet on 2019/2/28.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit
import Foundation
import Kingfisher

extension UIImageView {

    /// 设置网络图片
    ///
    /// - Parameter url: 网络图片资源url
    func setImageWithURL(
        _ url: String,
        style: ImagePresentationStyle = .content,
        completion: ((Result<RetrieveImageResult, KingfisherError>) -> Void)? = nil
    ) {
        if let localImage = DemoImageCatalog.localImage(for: url, style: style) {
            kf.cancelDownloadTask()
            image = localImage
            return
        }

        guard let imageURL = url.URLValue else {
            kf.cancelDownloadTask()
            image = DemoImageCatalog.fallbackImage(for: url, style: style)
            return
        }

        let fallbackImage = DemoImageCatalog.fallbackImage(for: url, style: style)
        kf.setImage(
            with: imageURL,
            placeholder: fallbackImage,
            options: imageLoadingOptions(for: style)
        ) { [weak self] result in
            if case let .failure(error) = result, !error.isTaskCancelled {
                self?.image = fallbackImage
            }
            completion?(result)
        }
    }

    /// 设置网络图片及占位图
    ///
    /// - Parameters:
    ///   - url: 网络图片资源url
    ///   - placeholder: 占位图片
    func setImageWithURL(
        _ url: String,
        placeholder: UIImage,
        style: ImagePresentationStyle = .content
    ) {
        if let localImage = DemoImageCatalog.localImage(for: url, style: style) {
            kf.cancelDownloadTask()
            image = localImage
            return
        }

        guard let imageURL = url.URLValue else {
            setPlaceholderImage(placeholder)
            return
        }

        let fallbackImage = DemoImageCatalog.fallbackImage(for: url, style: style)
        kf.setImage(
            with: imageURL,
            placeholder: placeholder,
            options: imageLoadingOptions(for: style)
        ) { [weak self] result in
            if case let .failure(error) = result, !error.isTaskCancelled {
                self?.image = fallbackImage
            }
        }
    }

    /// 设置网络图片及占位图名称
    ///
    /// - Parameters:
    ///   - url: 网络图片资源url
    ///   - placeholder: 占位图片名称
    func setImageWithURL(
        _ url: String,
        placeholder: String,
        style: ImagePresentationStyle = .content
    ) {
        if let localImage = DemoImageCatalog.localImage(for: url, style: style) {
            kf.cancelDownloadTask()
            image = localImage
            return
        }

        guard let imageURL = url.URLValue else {
            image = DemoImageCatalog.fallbackImage(for: url, style: style)
            return
        }

        let fallbackImage = DemoImageCatalog.fallbackImage(for: url, style: style)
        kf.setImage(
            with: imageURL,
            placeholder: UIImage(named: placeholder),
            options: imageLoadingOptions(for: style)
        ) { [weak self] result in
            if case let .failure(error) = result, !error.isTaskCancelled {
                self?.image = fallbackImage
            }
        }
    }

    func setPlaceholderImage(_ image: UIImage) {
        guard !Thread.isMainThread else {
            self.image = image
            return
        }
        DispatchQueue.main.async { [weak self] in
            self?.image = image
        }
    }

    /// 根据图片用途生成降采样参数，避免将原图完整解码进内存。
    private func imageLoadingOptions(for style: ImagePresentationStyle) -> KingfisherOptionsInfo {
        let maxPixelSize: CGFloat = style == .avatar ? 144 : 1_024
        return [
            .processor(DownsamplingImageProcessor(size: CGSize(
                width: maxPixelSize,
                height: maxPixelSize
            ))),
            .scaleFactor(UIScreen.main.scale),
            .cacheOriginalImage,
            .backgroundDecode,
            .transition(.fade(0.15))
        ]
    }
}
