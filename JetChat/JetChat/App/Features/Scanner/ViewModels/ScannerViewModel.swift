//
//  ScannerViewModel.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

/// 二维码扫描结果解析类型
public enum ScannerResult: Equatable {
    case openURL(URL)
    case message(String)
}

/// 扫一扫业务逻辑层 ViewModel（RxSwift + Clean Architecture）
public final class ScannerViewModel: AppBaseViewModel, AppViewModelType {

    public struct Input {
        public let scannedCodeTrigger: Observable<String>
    }

    public struct Output {
        public let scanResult: Signal<ScannerResult>
    }

    private let scanResultPublish = PublishRelay<ScannerResult>()

    public func transform(input: Input) -> Output {
        input.scannedCodeTrigger
            .compactMap { [weak self] rawCode -> ScannerResult? in
                guard let self = self else { return nil }
                return self.parseScannedCode(rawCode)
            }
            .bind(to: scanResultPublish)
            .disposed(by: disposeBag)

        return Output(
            scanResult: scanResultPublish.asSignal()
        )
    }

    public func parseScannedCode(_ rawString: String) -> ScannerResult {
        let trimmed = rawString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return .message(AppStrings.scannerUnrecognizedContent)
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
