//
//  FYFYMomentBindingSection.swift
//  FY-JetChat
//
//  Created by Jett on 2022/4/28.
//  Copyright © 2022 Jett. All rights reserved.
//

import UIKit
import IGListKit
import IGListDiffKit

enum ViewModelEnum: String {
    case top, header, image_single, location, bottom, comment
}

class FYMomentBindingSection: ListBindingSectionController<ListDiffable> {
    var momentInfo: FYMomentInfo!

    override init() {
        super.init()
        dataSource = self
        selectionDelegate = self
    }

    override func didUpdate(to object: Any) {
        guard let obj = object as? FYMomentInfo else { return }
        momentInfo = obj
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

        cell.onRelativeRect = { [weak self] () -> CGRect in
            guard let self = self else { return .zero }
            let first = self.cellForItem(at: 0).frame
            let last = self.cellForItem(at: index).frame
            let rect = CGRect(x: 0, y: first.minY, width: first.width, height: last.maxY-first.minY)
            return rect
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


extension FYMomentBindingSection: ListBindingSectionControllerDataSource, ListBindingSectionControllerSelectionDelegate {

    func sectionController(_ sectionController: ListBindingSectionController<ListDiffable>, viewModelsFor object: Any) -> [ListDiffable] {
        guard let object = object as? FYMomentInfo else { return [] }
        var results: [ListDiffable] = []
        if object.userInfo?.background_url != nil {
            results.append(ViewModelEnum.top.rawValue as ListDiffable)
        }
        if object.images.count == 1 {
            results.append(ViewModelEnum.image_single.rawValue as ListDiffable)
        }else {
            results.append(ViewModelEnum.header.rawValue as ListDiffable)
        }
        if !object.location.isEmpty {
            results.append(ViewModelEnum.location.rawValue as ListDiffable)
        }
        if object.userInfo == nil {
            results.append(ViewModelEnum.bottom.rawValue as ListDiffable)
            results.append(ViewModelEnum.comment.rawValue as ListDiffable)
        }
        return results
    }

    func sectionController(_ sectionController: ListBindingSectionController<ListDiffable>, cellForViewModel viewModel: Any, at index: Int) -> UICollectionViewCell & ListBindable {

        guard let rawViewModel = viewModel as? String,
              let resolvedViewModel = ViewModelEnum(rawValue: rawViewModel) else {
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
        guard let object = object as? FYMomentInfo,
              let rawViewModel = viewModel as? String,
              let resolvedViewModel = ViewModelEnum(rawValue: rawViewModel),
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

fileprivate extension FYMomentBindingSection {
    func toExpend() {
        guard let object = object as? FYMomentInfo else { return }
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
        guard let object = object as? FYMomentInfo else { return }
        let currentUserId = 99999
        if let idx = object.comments.firstIndex(where: { $0.user_id == currentUserId && $0.comment.isEmpty }) {
            object.comments.remove(at: idx)
        } else {
            let likeItem = FYCommentInfo()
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
        guard !text.isBlank, let object = object as? FYMomentInfo else { return }
        let newComment = FYCommentInfo()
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
        print("comment draft: \(text)")
    }
}

extension FYMomentBindingSection: MomentCommentDelegate {

    func contentDidSelected(_ model: FYCommentInfo, action: CommentContentClickAction) {
        print(action, model)
        switch action {
        case .avatar:
            print("点击头像")
        case .title:
            print("点击title")
        case .reply:
            print("回复的标题")
        case .bg(let isSelf):
            print("点击背景 \(isSelf)")
        case .comment(let text):
            print("评论: \(text)")
            toComment(text, replyTo: model.person)
        case .commentDraft(let text):
            print("评论草稿: \(text)")
        }
    }

    func thumbDidSelected(_ model: FYCommentInfo) {
        print(model)
    }
}
