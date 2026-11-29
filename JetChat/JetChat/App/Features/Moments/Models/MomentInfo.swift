//
//  MomentInfo.swift
//  JetChat
//
//  Created by Jett on 2022/4/28.
//  Copyright © 2022 Jett. All rights reserved.
//

import UIKit
import SmartCodable
import IGListDiffKit

/// 朋友圈单条动态数据模型，整合发布者信息、多图列表、点赞人员与评论集合。
class MomentInfo: SmartCodable {

    var id: Int = 0
    var avatar: String = ""
    var userName: String = ""
    var content: String = "" {
        didSet {
            invalidateTextMetrics()
        }
    }
    var location: String = ""
    var publicTime: String = ""

    /// 图片组
    var limage: String = "" {
        didSet {
            cachedImages = nil
        }
    }

    /// 个人信息
    var userInfo: MomentUserInfo?

    /// 评论数据
    var comments: [CommentInfo] = [] {
        didSet {
            cachedContentHeight = nil
        }
    }

    /// 文字是否展开
    var isTextExpend: Bool = false {
        didSet {
            invalidateTextMetrics()
        }
    }

    private var cachedImages: [String]?
    private var cachedTextWidth: CGFloat = 0
    private var cachedTextNeedsExpansion = false
    private var cachedTextHeight: CGFloat?
    private var cachedContentHeight: CGFloat?

    enum CodingKeys: String, CodingKey {
        case id, avatar, userName, content, location, publicTime, limage, userInfo, comments, isTextExpend
    }

    required init() { }
}

extension MomentInfo {

    /// 图片数组
    var images: [String] {
        if let cachedImages {
            return cachedImages
        }
        let images = limage
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        cachedImages = images
        return images
    }

    var cellHeight: CGFloat {
        var cellHeight: CGFloat = 10 + 20 + 10

        if !content.isEmpty {
            let expendH: CGFloat = isNeedExpend ? 30 : 0
            cellHeight += textHeight + expendH
        }

        if images.count > 0 {
            cellHeight += 10
            cellHeight += momentPicsHeight(images.count)
        }

        return cellHeight
    }

    /// 文字是否需要展开
    var isNeedExpend: Bool {
        refreshTextMetricsIfNeeded()
        return cachedTextNeedsExpansion
    }

    var textHeight: CGFloat {
        refreshTextMetricsIfNeeded()
        return cachedTextHeight ?? 0
    }

    func momentPicsHeight(_ picCount: Int) -> CGFloat {
        let verticalSpace: CGFloat = 5
        if picCount == 1 {
            return mImageW * 2 + verticalSpace
        }
        if picCount <= 3 {
            return mImageW + 2 * verticalSpace
        }
        if picCount <= 6 {
            return 2 * mImageW + 3 * verticalSpace
        }
        return 3 * mImageW + 4 * verticalSpace
    }

    var thumbsHeight: CGFloat {
        let verticalSpace: CGFloat = 5
        let rows = comments.count / 7 + (comments.count % 7 > 0 ? 1 : 0)
        let vertical = CGFloat(rows) * verticalSpace * 2
        return CGFloat(rows) * CommentThumbView.itemWidth + vertical
    }

    var commentHeight: CGFloat {
        guard !comments.isEmpty else { return 0 }
        return comments.reduce(0) { $0 + CommentContentCell.getHeight($1) }
    }

    var contentHeight: CGFloat {
        if let cachedContentHeight {
            return cachedContentHeight
        }
        let height = thumbsHeight + commentHeight
        cachedContentHeight = height
        return height
    }

    private func refreshTextMetricsIfNeeded() {
        let width = MomentHeaderCell.contentW
        guard cachedTextHeight == nil || abs(cachedTextWidth - width) > 0.5 else {
            return
        }

        let font = UIFont.systemFont(ofSize: 17)
        let lines = content.textLines(width, font: font)
        cachedTextWidth = width
        cachedTextNeedsExpansion = lines.count > 3
        let visibleLineCount = cachedTextNeedsExpansion && !isTextExpend ? 3 : lines.count
        cachedTextHeight = font.lineHeight * CGFloat(visibleLineCount)
    }

    private func invalidateTextMetrics() {
        cachedTextHeight = nil
    }
}

extension MomentInfo: ListDiffable {

    func diffIdentifier() -> NSObjectProtocol {
        if userInfo != nil {
            return "moment_top_cover" as NSObjectProtocol
        }
        return "moment_\(id)" as NSObjectProtocol
    }

    func isEqual(toDiffableObject object: ListDiffable?) -> Bool {
        if self === object { return true }
        guard let object = object as? MomentInfo else { return false }
        if userInfo != nil || object.userInfo != nil {
            return userInfo?.background_url == object.userInfo?.background_url
        }
        return id == object.id
            && isTextExpend == object.isTextExpend
            && comments.count == object.comments.count
            && content == object.content
            && limage == object.limage
    }
}
