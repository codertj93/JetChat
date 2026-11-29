//
//  MomentBindingSection.swift
//  JetChat
//
//  Created by Jett on 2022/4/28.
//  Copyright © 2022 Jett. All rights reserved.
//

import UIKit
import IGListKit
import IGListDiffKit

private enum MomentSectionItemType: String {
    case top, header, image_single, location, bottom, comment
}

/// 朋友圈动态 Section 控制器，管理动态头部、正文、图片九宫格、点赞评论等复合视图的自适应渲染。
class MomentBindingSection: ListBindingSectionController<ListDiffable> {
    override init() {
        super.init()
        inset = UIEdgeInsets(top: 0, left: 0, bottom: 8, right: 0)
        dataSource = self
        selectionDelegate = self
    }

    override func didUpdate(to object: Any) {
        guard let obj = object as? MomentInfo else { return }
        super.didUpdate(to: obj)
    }

    // MARK: cell
    func momentTopCell(at index: Int) -> MomentTopCell {
        let cell = collectionContext?.dequeueReusableCell(
            of: MomentTopCell.self,
            for: self,
            at: index
        ) as? MomentTopCell ?? MomentTopCell(frame: .zero)
        if let object = object {
            cell.bindViewModel(object)
        }
        return cell
    }

    func momentHeaderCell(at index: Int) -> MomentHeaderCell {
        let cell = collectionContext?.dequeueReusableCell(
            of: MomentHeaderCell.self,
            for: self,
            at: index
        ) as? MomentHeaderCell ?? MomentHeaderCell(frame: .zero)
        if let object = object {
            cell.bindViewModel(object)
        }
        cell.onClick = {[weak self] idx in
            self?.toExpend()
        }
        return cell
    }

    func momentHeaderImageCell(at index: Int) -> MomentHeaderImageCell {
        let cell = collectionContext?.dequeueReusableCell(
            of: MomentHeaderImageCell.self,
            for: self,
            at: index
        ) as? MomentHeaderImageCell ?? MomentHeaderImageCell(
            frame: .zero
        )
        if let object = object {
            cell.bindViewModel(object)
        }
        cell.onClick = {[weak self] idx in
            self?.toExpend()
        }
        return cell
    }

    func momentLocationCell(at index: Int) -> MomentLocationCell {
        let cell = collectionContext?.dequeueReusableCell(
            of: MomentLocationCell.self,
            for: self,
            at: index
        ) as? MomentLocationCell ?? MomentLocationCell(
            frame: .zero
        )
        if let object = object {
            cell.bindViewModel(object)
        }
        return cell
    }

    func momentBottomCell(at index: Int) -> MomentBottomCell {
        let cell = collectionContext?.dequeueReusableCell(
            of: MomentBottomCell.self,
            for: self,
            at: index
        ) as? MomentBottomCell ?? MomentBottomCell(
            frame: .zero
        )
        if let object = object {
            cell.bindViewModel(object)
        }
        cell.onClick = {[weak self] action in
            guard let self = self else { return }
            switch action {
            case .thumbup:
                self.toFavor()
            case .delete:
                self.toDelete()
            case .comment(let text):
                self.toComment(text)
            case .commentDraft(let text):
                self.toSaveDraft(text)
            }
        }

        cell.onRelativeRect = { [weak cell] () -> CGRect in
            return cell?.frame ?? .zero
        }
        return cell
    }

    func momentCommentCell(at index: Int) -> MomentCommentCell {
        let cell = collectionContext?.dequeueReusableCell(
            of: MomentCommentCell.self,
            for: self,
            at: index
        ) as? MomentCommentCell ?? MomentCommentCell(
            frame: .zero
        )
        if let object = object {
            cell.bindViewModel(object)
        }
        cell.actionDelegate = self
        return cell
    }
}


extension MomentBindingSection: ListBindingSectionControllerDataSource, ListBindingSectionControllerSelectionDelegate {

    func sectionController(_ sectionController: ListBindingSectionController<ListDiffable>, viewModelsFor object: Any) -> [ListDiffable] {
        guard let object = object as? MomentInfo else { return [] }
        if object.userInfo?.background_url != nil || object.userInfo != nil {
            return [MomentSectionItemType.top.rawValue as ListDiffable]
        }
        var results: [ListDiffable] = []
        if object.images.count == 1 {
            results.append(MomentSectionItemType.image_single.rawValue as ListDiffable)
        } else {
            results.append(MomentSectionItemType.header.rawValue as ListDiffable)
        }
        if !object.location.isEmpty {
            results.append(MomentSectionItemType.location.rawValue as ListDiffable)
        }
        results.append(MomentSectionItemType.bottom.rawValue as ListDiffable)
        results.append(MomentSectionItemType.comment.rawValue as ListDiffable)
        return results
    }

    func sectionController(_ sectionController: ListBindingSectionController<ListDiffable>, cellForViewModel viewModel: Any, at index: Int) -> UICollectionViewCell & ListBindable {

        guard let rawViewModel = viewModel as? String,
              let resolvedViewModel = MomentSectionItemType(rawValue: rawViewModel) else {
            return momentTopCell(at: index)
        }
        switch resolvedViewModel {
        case .top:
            return momentTopCell(at: index)
        case .image_single:
            return momentHeaderImageCell(at: index)
        case .header:
            return momentHeaderCell(at: index)
        case .location:
            return momentLocationCell(at: index)
        case .bottom:
            return momentBottomCell(at: index)
        case .comment:
            return momentCommentCell(at: index)
        }
    }

    func sectionController(_ sectionController: ListBindingSectionController<ListDiffable>, sizeForViewModel viewModel: Any, at index: Int) -> CGSize {
        guard let object = object as? MomentInfo,
              let rawViewModel = viewModel as? String,
              let resolvedViewModel = MomentSectionItemType(rawValue: rawViewModel),
              let collectionContext = collectionContext else {
            return .zero
        }
        let width: CGFloat = collectionContext.containerSize(for: self).width
        switch resolvedViewModel {
        case .top:
            return CGSize(width: width, height: 340)
        case .header, .image_single:
            return CGSize(width: width, height: object.cellHeight)
        case .location:
            return CGSize(width: width, height: 30)
        case .bottom:
            return CGSize(width: width, height: 30)
        case .comment:
            var height = object.contentHeight
            height += object.contentHeight > 0 ? 20 : 10
            return CGSize(width: width, height: height)
        }
    }

    func sectionController(_ sectionController: ListBindingSectionController<ListDiffable>, didSelectItemAt index: Int, viewModel: Any) {

    }

    func sectionController(_ sectionController: ListBindingSectionController<ListDiffable>, didDeselectItemAt index: Int, viewModel: Any) {

    }

    func sectionController(_ sectionController: ListBindingSectionController<ListDiffable>, didHighlightItemAt index: Int, viewModel: Any) {

    }

    func sectionController(_ sectionController: ListBindingSectionController<ListDiffable>, didUnhighlightItemAt index: Int, viewModel: Any) {

    }
}

fileprivate extension MomentBindingSection {
    func toExpend() {
        guard let object = object as? MomentInfo else { return }
        object.isTextExpend = !object.isTextExpend
        self.didUpdate(to: object)
        self.collectionContext?.performBatch(animated: false, updates: { (context) in
            context.reload(self)
        }, completion: nil)
    }
    func toDelete() {
        NotificationCenter.default.post(name: NSNotification.Name.list.delete, object: object)
    }
    /// 点赞
    func toFavor() {
        guard let object = object as? MomentInfo else { return }
        let currentUserId = 99999
        if let idx = object.comments.firstIndex(where: { $0.user_id == currentUserId && $0.comment.isEmpty }) {
            object.comments.remove(at: idx)
        } else {
            let likeItem = CommentInfo()
            likeItem.user_id = currentUserId
            likeItem.person = "逆流而上"
            likeItem.comment = "👍"
            likeItem.avatar_url = "https://img2.woyaogexing.com/2019/11/27/d1dddb1e1faf4b578f12b28a08b04174!400x400.jpeg"
            object.comments.append(likeItem)
        }
        self.didUpdate(to: object)
        self.collectionContext?.performBatch(animated: false, updates: { (context) in
            context.reload(self)
        }, completion: nil)
    }
    /// 评论
    func toComment(_ text: String, replyTo: String? = nil) {
        guard !text.isBlank, let object = object as? MomentInfo else { return }
        let newComment = CommentInfo()
        newComment.user_id = 99999
        newComment.person = "逆流而上"
        newComment.comment = text
        newComment.reply = replyTo
        newComment.avatar_url = "https://img2.woyaogexing.com/2019/11/27/d1dddb1e1faf4b578f12b28a08b04174!400x400.jpeg"
        object.comments.append(newComment)

        self.didUpdate(to: object)
        self.collectionContext?.performBatch(animated: false, updates: { (context) in
            context.reload(self)
        }, completion: nil)
    }
    func toSaveDraft(_ text: String) {
        appLogDebug("朋友圈评论文本已更新")
    }
}

extension MomentBindingSection: MomentCommentDelegate {

    func contentDidSelected(_ model: CommentInfo, action: CommentContentClickAction) {
        switch action {
        case .avatar:
            break
        case .title:
            break
        case .reply:
            break
        case .bg:
            break
        case .comment(let text):
            toComment(text, replyTo: model.person)
        case .commentDraft(let text):
            toSaveDraft(text)
        }
    }

    func thumbDidSelected(_ model: CommentInfo) {
        appLogDebug("朋友圈点赞头像被选中")
    }
}
