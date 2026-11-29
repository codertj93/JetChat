//
//  AppErrorTracker.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import RxSwift
import RxCocoa

/// 响应式错误追踪器
public class AppErrorTracker: SharedSequenceConvertibleType {
    public typealias Element = Error
    public typealias SharingStrategy = SignalSharingStrategy

    private let _subject = PublishSubject<Error>()

    public init() { }

    func trackError<O: ObservableConvertibleType>(from source: O) -> Observable<O.Element> {
        return source.asObservable().do(onError: onError)
    }

    public func asSharedSequence() -> SharedSequence<SharingStrategy, Element> {
        return _subject.asSignal(onErrorRecover: { _ in .empty() })
    }

    public func asObservable() -> Observable<Element> {
        return _subject.asObservable()
    }

    private func onError(_ error: Error) {
        _subject.onNext(error)
    }

    deinit {
        _subject.onCompleted()
    }
}

extension ObservableConvertibleType {
    public func trackError(_ errorTracker: AppErrorTracker) -> Observable<Element> {
        return errorTracker.trackError(from: self)
    }
}
