//
//  ScanQRCodeViewModel.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2026/11/27.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

/// 二维码扫描结果解析类型
enum ScanQRResult: Equatable {
    case openURL(URL)
    case message(String)
}

/// 二维码扫描业务逻辑层 ViewModel。
/// 遵循 RxSwift + MVVM 架构规范，负责二维码扫描结果的业务解析、有效性校验与事件驱动。
final class ScanQRCodeViewModel: BaseViewModel, ViewModelType {

    struct Input {
        /// 扫描捕获到原始字符串
        let scannedCodeTrigger: Observable<String>
    }

    struct Output {
        /// 解析完成结果通知
        let scanResult: Signal<ScanQRResult>
    }

    private let scanResultPublish = PublishRelay<ScanQRResult>()

    func transform(input: Input) -> Output {
        input.scannedCodeTrigger
            .compactMap { [weak self] rawCode -> ScanQRResult? in
                guard let self = self else { return nil }
                return self.parseScannedCode(rawCode)
            }
            .bind(to: scanResultPublish)
            .disposed(by: rx.disposeBag)

        return Output(
            scanResult: scanResultPublish.asSignal()
        )
    }

    /// 解析扫码内容
    func parseScannedCode(_ rawString: String) -> ScanQRResult {
        let trimmed = rawString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return .message("无法识别的内容".rLocalized())
        }

        if let directURL = URL(string: trimmed), directURL.scheme != nil {
            return .openURL(directURL)
        }

        if trimmed.lowercased().hasPrefix("www.") || trimmed.contains(".com") || trimmed.contains(".cn") || trimmed.contains(".org") {
            if let webURL = URL(string: "https://" + trimmed) {
                return .openURL(webURL)
            }
        }

        return .message(trimmed)
    }
}
