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
    func setImageWithURL(_ url: String, style: FYImagePresentationStyle = .content) {
        if let localImage = FYDemoImageCatalog.localImage(for: url, style: style) {
            kf.cancelDownloadTask()
            image = localImage
            return
        }

        guard let imageURL = url.URLValue else {
            kf.cancelDownloadTask()
            image = FYDemoImageCatalog.fallbackImage(for: url, style: style)
            return
        }

        let fallbackImage = FYDemoImageCatalog.fallbackImage(for: url, style: style)
        kf.setImage(with: imageURL, placeholder: fallbackImage) { [weak self] result in
            if case let .failure(error) = result, !error.isTaskCancelled {
                self?.image = fallbackImage
            }
        }
    }


    /// 设置网络图片及占位图
    ///
    /// - Parameters:
    ///   - url: 网络图片资源url
    ///   - placeholder: 占位图片
    func setImageWithURL(
        _ url: String,
        placeholder: UIImage = UIImage(),
        style: FYImagePresentationStyle = .content
    ) {
        if let localImage = FYDemoImageCatalog.localImage(for: url, style: style) {
            kf.cancelDownloadTask()
            image = localImage
            return
        }

        guard let imageURL = url.URLValue else {
            self.setPlaceholderImage(placeholder)
            return
        }

        let fallbackImage = FYDemoImageCatalog.fallbackImage(for: url, style: style)
        kf.setImage(with: imageURL, placeholder: placeholder) { [weak self] result in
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
        style: FYImagePresentationStyle = .content
    ) {
        if let localImage = FYDemoImageCatalog.localImage(for: url, style: style) {
            kf.cancelDownloadTask()
            image = localImage
            return
        }

        guard let imageURL = url.URLValue else {
            self.image = FYDemoImageCatalog.fallbackImage(for: url, style: style)
            return
        }

        let fallbackImage = FYDemoImageCatalog.fallbackImage(for: url, style: style)
        kf.setImage(with: imageURL, placeholder: UIImage(named: placeholder)) { [weak self] result in
            if case let .failure(error) = result, !error.isTaskCancelled {
                self?.image = fallbackImage
            }
        }
    }

    func setPlaceholderImage(_ image: UIImage) {
        DispatchQueue.main.async {
            self.image = image
        }
    }

    func setPlaceholderImageNamed(_ named: String) {
        DispatchQueue.main.async {
            if let placeholder = UIImage(named: named) {
                self.image = placeholder
            }
        }
    }

    /// 下载网络图片资源
    ///
    /// - Parameters:
    ///   - url: 网络图片资源url
    ///   - placeholder: 占位图片名称
    ///   - callback: 下载完成回调
    func downloadImageWithURL(_ url: String,
                              placeholder: UIImage = UIImage(),
                              callback:(@escaping (ImageResult) -> ())) {
        guard let imageURL = URL(string: url) else {
            return
        }

        kf.setImage(with: imageURL, options: [.memoryCacheExpiration(.expired)]) { result in
            switch result {
            case .success(let value):
                printLog("Task done for: \(value.source.url?.absoluteString ?? "")")
                callback(ImageResult.success(value.image))
            case .failure(let error):
                printLog("Job failed: \(error.localizedDescription)")
                callback(ImageResult.failure("Job failed: \(error.localizedDescription)"))
            }
        }
    }
}
