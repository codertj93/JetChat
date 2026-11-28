//
//  String+Extension.swift
//  JetChat
//
//  Created by iOS.Jet on 2017/10/18.
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit
import CoreText

// MARK: - UTF-16 长度与数值转换

extension String {

    /// 字符串在 UTF-16 编码下的长度（适配 Emoji 与复合 Unicode 字符的排版测距）
    public var length: Int {
        return utf16.count
    }

    /// 双精度浮点数值转换
    public var doubleValue: Double {
        return (self as NSString).doubleValue
    }

    /// 布尔值转换
    public var boolValue: Bool {
        return (self as NSString).boolValue
    }
}

// MARK: - URL 转换协议与扩展

/// 可转换为 URL 的协议
public protocol URLConvertibleProtocol {
    /// 转换为可选 URL 实例
    var URLValue: URL? { get }
}

extension String: URLConvertibleProtocol {

    /// 转换为 URL 实例（自动处理合法字符编码）
    public var URLValue: URL? {
        if let url = URL(string: self) {
            return url
        }
        let allowed = CharacterSet.urlHostAllowed
            .union(.urlPathAllowed)
            .union(.urlQueryAllowed)
            .union(.urlFragmentAllowed)
        return addingPercentEncoding(withAllowedCharacters: allowed).flatMap { URL(string: $0) }
    }
}

// MARK: - 空白字符判断

extension String {

    /// 判断字符串是否全为空白字符或空字符串
    public var isBlank: Bool {
        return allSatisfy { $0.isWhitespace }
    }
}

extension Optional where Wrapped == String {

    /// 判断可选字符串是否为 nil 或全为空白字符
    public var isBlank: Bool {
        return self?.isBlank ?? true
    }
}

// MARK: - 剪贴板交互

extension String {

    /// 将字符串内容复制到系统通用剪贴板
    public func copyToPasteboard() {
        guard !isEmpty else { return }
        UIPasteboard.general.string = self
        MBConfiguredHUD.showSuccess(L10n.commonCopied)
    }

    /// 字符串复制（保持历史业务调用一致性）
    public func stringGeneral() {
        copyToPasteboard()
    }
}

// MARK: - 文本排版测距与分行计算

extension String {

    /// 获取文本在指定最大宽度和字体下的绘制尺寸
    ///
    /// - Parameters:
    ///   - maxWidth: 最大限制宽度
    ///   - font: 绘制字体
    /// - Returns: 计算出的向上取整尺寸
    public func textSize(_ maxWidth: CGFloat, font: UIFont) -> CGSize {
        let constraint = CGSize(width: maxWidth, height: .greatestFiniteMagnitude)
        let rect = (self as NSString).boundingRect(
            with: constraint,
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: font],
            context: nil
        )
        return CGSize(width: ceil(rect.width), height: ceil(rect.height))
    }

    /// 计算文本在限制宽度下排版生成的每行子字符串
    ///
    /// - Parameters:
    ///   - maxWidth: 最大限制宽度
    ///   - font: 绘制字体
    /// - Returns: 每一行的文本数组
    public func textLines(_ maxWidth: CGFloat, font: UIFont) -> [String] {
        guard !isEmpty else { return [] }

        let ctFont = CTFontCreateWithName(font.fontName as CFString, font.pointSize, nil)
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineBreakMode = .byCharWrapping

        let attributed = NSMutableAttributedString(string: self, attributes: [
            .paragraphStyle: paragraphStyle,
            NSAttributedString.Key(kCTFontAttributeName as String): ctFont
        ])

        let framesetter = CTFramesetterCreateWithAttributedString(attributed)
        let path = CGMutablePath()
        path.addRect(CGRect(x: 0, y: 0, width: maxWidth, height: 100000), transform: .identity)

        let frame = CTFramesetterCreateFrame(framesetter, CFRangeMake(0, 0), path, nil)
        guard let lines = CTFrameGetLines(frame) as? [CTLine] else { return [] }

        var result: [String] = []
        for line in lines {
            let lineRange = CTLineGetStringRange(line)
            let nsRange = NSRange(location: lineRange.location, length: lineRange.length)
            let lineString = (self as NSString).substring(with: nsRange)
            result.append(lineString)
        }
        return result
    }
}
