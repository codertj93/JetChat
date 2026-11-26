//
//  ChatEmoticon.swift
//  FY-JetChat
//
//  Created by iOS.Jet on 2019/11/18.
//  Copyright © 2019 Jett. All rights reserved.
//

import UIKit

/// 聊天表情实体模型（兼容 Apple Emoji Unicode 码点与微信自定义 PNG 表情）
@objcMembers
final class ChatEmoticon: NSObject {

    // MARK: - Properties

    var type: String?
    var chs: String?
    var text: String?

    /// 表情对应的图片名称（设置后自动生成 `Expression.bundle` 完整路径）
    var image: String? {
        didSet {
            if let image = image, !image.isEmpty {
                imgPath = Bundle.main.bundlePath + "/Expression.bundle/" + image + ".png"
            }
        }
    }

    /// 十六进制 Emoji Unicode 编码（设置后自动解析为 Emoji 字符）
    var code: String? {
        didSet {
            if let code = code, !code.isEmpty {
                emojiCode = String.scannerEmoji(code)
            }
        }
    }

    /// 解析后的 Emoji 字符
    var emojiCode: String?
    /// 本地表情图片绝对路径
    var imgPath: String?
    /// 是否为删除回退键
    var isDelete: Bool = false
    /// 是否为占位空白格
    var isSpace: Bool = false

    // MARK: - Initializers

    init(dict: [String: String]) {
        super.init()
        setValuesForKeys(dict)
    }

    init(isDelete: Bool) {
        super.init()
        self.isDelete = isDelete
    }

    init(isSpace: Bool) {
        super.init()
        self.isSpace = isSpace
    }

    override func setValue(_ value: Any?, forUndefinedKey key: String) {}
}
