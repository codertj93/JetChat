//
//  FYMomentFeedLoader.swift
//  FY-JetChat
//
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation

/// 朋友圈数据加载错误。
enum FYMomentFeedLoaderError: LocalizedError {
    case resourceNotFound(String)
    case invalidPayload

    var errorDescription: String? {
        switch self {
        case let .resourceNotFound(resource):
            return "朋友圈资源不存在：\(resource).json"
        case .invalidPayload:
            return "朋友圈数据结构无效"
        }
    }
}

/// 朋友圈分页加载接口，隔离控制器与本地 JSON 读取实现。
protocol FYMomentFeedLoading {
    func load(resource: String) async throws -> [FYMomentInfo]
}

/// 从 App Bundle 加载朋友圈 JSON。
///
/// 文件读取、JSON 解析和 HandyJSON 映射均放在后台任务，避免首次进入朋友圈时阻塞主线程。
struct FYMomentFeedLoader: FYMomentFeedLoading {
    func load(resource: String) async throws -> [FYMomentInfo] {
        guard let url = Bundle.main.url(forResource: resource, withExtension: "json") else {
            throw FYMomentFeedLoaderError.resourceNotFound(resource)
        }

        return try await Task.detached(priority: .userInitiated) {
            let data = try Data(contentsOf: url, options: .mappedIfSafe)
            guard let jsonArray = (try? JSONSerialization.jsonObject(with: data)) as? NSArray,
                  let models = [FYMomentInfo].deserialize(from: jsonArray) else {
                throw FYMomentFeedLoaderError.invalidPayload
            }
            return models.compactMap { $0 }
        }.value
    }
}
