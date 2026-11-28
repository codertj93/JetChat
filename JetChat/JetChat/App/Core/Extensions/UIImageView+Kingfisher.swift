//
//  UIImageView+Kingfisher.swift
//  MK-MChain
//
//  Created by iOS.Jet on 2019/2/28.
//  Copyright © 2019 miku. All rights reserved.
//

import UIKit
import Foundation
import Kingfisher
import SwiftTheme
import RxCocoa
import RxSwift

enum ImageResult {
    case success(UIImage)
    case failure(String)
}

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
            self.setPlaceholderImage(placeholder)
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

    /// 设置网络图片及占位图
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
            self.image = DemoImageCatalog.fallbackImage(for: url, style: style)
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

    func setPlaceholderImageNamed(_ named: String) {
        guard let placeholder = UIImage(named: named) else { return }
        setPlaceholderImage(placeholder)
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

    /// 下载图片并返回降采样后的结果。
    ///
    /// - Parameters:
    ///   - url: 图片地址。
    ///   - placeholder: 占位图片。
    ///   - callback: 成功或失败回调。
    func downloadImageWithURL(
        _ url: String,
        placeholder: UIImage = UIImage(),
        callback: @escaping (ImageResult) -> Void
    ) {
        guard let imageURL = URL(string: url) else {
            callback(.failure("图片地址无效"))
            return
        }

        kf.setImage(
            with: imageURL,
            placeholder: placeholder,
            options: imageLoadingOptions(for: .content)
        ) { result in
            switch result {
            case let .success(value):
                appLogDebug("图片加载完成：\(value.source.url?.absoluteString ?? "")")
                callback(.success(value.image))
            case let .failure(error):
                appLogError("图片加载失败：\(error.localizedDescription)")
                callback(.failure(error.localizedDescription))
            }
        }
    }
}
