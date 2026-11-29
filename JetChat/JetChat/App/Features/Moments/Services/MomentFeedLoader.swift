//
//  MomentFeedLoader.swift
//  JetChat
//
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation
import SmartCodable

/// 朋友圈数据加载错误。
enum MomentFeedLoaderError: LocalizedError {
    case resourceNotFound(String)
    case invalidPayload

    var errorDescription: String? {
        switch self {
        case let .resourceNotFound(resource):
            return AppStrings.format("moments_error_resource_not_found_format", resource)
        case .invalidPayload:
            return AppStrings.momentsErrorInvalidData
        }
    }
}

/// 朋友圈分页加载接口，隔离控制器与本地 JSON 读取实现。
protocol MomentFeedLoading {
    func load(resource: String) async throws -> [MomentInfo]
}

/// 从 App Bundle 加载朋友圈 JSON。
///
/// 文件读取、JSON 解析和 SmartCodable 映射均放在后台任务，避免首次进入朋友圈时阻塞主线程。
struct MomentFeedLoader: MomentFeedLoading {
    func load(resource: String) async throws -> [MomentInfo] {
        guard let url = Bundle.main.url(forResource: resource, withExtension: "json") else {
            throw MomentFeedLoaderError.resourceNotFound(resource)
        }

        return try await Task.detached(priority: .userInitiated) {
            let data = try Data(contentsOf: url, options: .mappedIfSafe)
            guard let jsonString = String(data: data, encoding: .utf8),
                  let models = [MomentInfo].deserialize(from: jsonString) else {
                throw MomentFeedLoaderError.invalidPayload
            }
            return models.compactMap { $0 }
        }.value
    }
}
