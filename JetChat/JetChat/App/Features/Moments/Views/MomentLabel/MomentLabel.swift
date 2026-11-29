//
//  MomentLabel.swift
//
//  Created by Jett on 2022/04/28.
//  Copyright 2022 Jett. All rights reserved.
//

import UIKit

typealias ElementTuple = (range: NSRange, element: MomentLabelElement, type: MomentLabelType)

/// 朋友圈富文本标签组件，支持电话号码、网址链接与 @用户名高亮识别及点击交互。
open class MomentLabel: UILabel {

    override public init(frame: CGRect) {
        super.init(frame: frame)
        setupLabel()
    }

    required public init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        setupLabel()
    }
    open override func awakeFromNib() {
        super.awakeFromNib()
        updateTextStorage()
    }
    // MARK: 公用 属性
    open var enabledTypes: [MomentLabelType] = [.URL, .phone, .hashtag, .mention]

    open var hashtagColor : UIColor = .blue{
        didSet {updateTextStorage(updateString: false)}
    }
    open var hashtagSelectColor : UIColor = UIColor.blue.withAlphaComponent(0.5) {
        didSet {updateTextStorage(updateString: false)}
    }

    open var mentionColor : UIColor = .blue{
        didSet {updateTextStorage(updateString: false)}
    }
    open var mentionSelectColor : UIColor = UIColor.blue.withAlphaComponent(0.5){
        didSet {updateTextStorage(updateString: false)}
    }

    open var URLColor : UIColor = .blue{
        didSet {updateTextStorage(updateString: false)}
    }
    open var URLSelectColor : UIColor = UIColor.blue.withAlphaComponent(0.5){
        didSet {updateTextStorage(updateString: false)}
    }

    open var customColor : [MomentLabelType : UIColor] = [:] {
        didSet {updateTextStorage(updateString: false)}
    }
    open var customSelectColor : [MomentLabelType : UIColor] = [:] {
        didSet {updateTextStorage(updateString: false)}
    }

    // MARK: 重写
    override open var text: String? {
        didSet {updateTextStorage()}
    }
    override open var attributedText: NSAttributedString?{
        didSet {updateTextStorage()}
    }
    override open var font: UIFont! {
        didSet {updateTextStorage(updateString: false)}
    }
    override open var textColor: UIColor! {
        didSet {updateTextStorage(updateString: false)}
    }
    override open var textAlignment: NSTextAlignment {
        didSet {updateTextStorage(updateString: false)}
    }
    open override var numberOfLines: Int {
        didSet { textContainer.maximumNumberOfLines = numberOfLines }
    }
    /// 行间距
    open var lineSpacing : CGFloat = 0 {
        didSet {updateTextStorage(updateString: false)}
    }
    /// 段间距
    open var paragraphSpacing : CGFloat = 0 {
        didSet {updateTextStorage(updateString: false)}
    }

    // MARK: 私有属性
    /*
     NSTextStorage保存并管理UITextView要展示的文字内容，该类是NSMutableAttributedString的子类，由于可以灵活地往文字添加或修改属性，所以非常适用于保存并修改文字属性。
     NSLayoutManager用于管理NSTextStorage其中的文字内容的排版布局。
     NSTextContainer则定义了一个矩形区域用于存放已经进行了排版并设置好属性的文字。
     以上三者是相互包含相互作用的层次关系。
     NSTextStorage -> NSLayoutManager -> NSTextContainer
     */
    fileprivate var textStorage : NSTextStorage =  NSTextStorage()
    fileprivate var layoutManager : NSLayoutManager =  NSLayoutManager()
    fileprivate var textContainer : NSTextContainer =  NSTextContainer()

    fileprivate lazy var elementDict = [MomentLabelType: [ElementTuple]]()
    fileprivate var selectedElementTuple : ElementTuple?

    public typealias LabelCallBack = (String) -> ()
    fileprivate var hashNormalHandler: LabelCallBack?
    fileprivate var hashtagTapHandler: LabelCallBack?
    fileprivate var mentionTapHandler: LabelCallBack?
    fileprivate var urlTapHandler: LabelCallBack?
    fileprivate var phoneTapHandler: LabelCallBack?
    fileprivate var customHandler: [MomentLabelType : LabelCallBack] = [:]

    // MARK: 公用 方法
    /// 文本点击事件 （响应除`enabledTypes`属性设置外的点击事件
    open func handleNormalTap(_ handler: @escaping LabelCallBack) {
        hashNormalHandler = handler
    }
    /// 标签点击事件
    open func handleHashtagTap(_ handler: @escaping LabelCallBack) {
        hashtagTapHandler = handler
    }
    /// 提醒点击事件
    open func handleMentionTap(_ handler: @escaping LabelCallBack) {
        mentionTapHandler = handler
    }
    /// URL 点击事件
    open func handleURLTap(_ handler: @escaping LabelCallBack) {
        urlTapHandler = handler
    }
    /// URL 点击事件
    open func handlePhoneTap(_ handler: @escaping LabelCallBack) {
        phoneTapHandler = handler
    }
    /// 自定义 点击事件
    open func handleCustomTap(_ type: MomentLabelType, handler: @escaping LabelCallBack) {
        customHandler[type] = handler
    }

    fileprivate var drawBeginY : CGFloat = 0
    override open func drawText(in rect: CGRect) {
        let range = NSRange(location: 0, length: textStorage.length)
        textContainer.size = rect.size
        let newRect = layoutManager.usedRect(for: textContainer)
        drawBeginY = (rect.size.height - newRect.size.height) / 2
        let newOrigin = CGPoint(x: rect.origin.x, y: drawBeginY)

        layoutManager.drawGlyphs(forGlyphRange: range, at: newOrigin)
    }

    override open func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else {return}
        onTouch(touch)
    }

    override open func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else {return}
        onTouch(touch)
    }

    override open func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else {return}
        onTouch(touch)
    }

    override open func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        updateWhenSelected(false)
        selectedElementTuple = nil
    }
    /// 是否允许长按复制
    var enableLongPress: Bool? {
        didSet {
            isUserInteractionEnabled = enableLongPress ?? false
            if oldValue != nil && enableLongPress != true {
                removeGestureRecognizer(longPress)
            } else if oldValue == nil && enableLongPress == true {
                addGestureRecognizer(longPress)
            }
        }
    }

    fileprivate lazy var longPress: UILongPressGestureRecognizer = {
        return UILongPressGestureRecognizer(target: self, action: #selector(longPressAction(_:)))
    }()

    fileprivate lazy var editMenuInteraction = UIEditMenuInteraction(delegate: self)
}
// MARK: - init
fileprivate extension MomentLabel {
    func setupLabel()  {
        numberOfLines = 1
        textStorage.addLayoutManager(layoutManager)
        layoutManager.addTextContainer(textContainer)
        textContainer.maximumNumberOfLines = numberOfLines
        textContainer.lineFragmentPadding = 0
        textContainer.lineBreakMode = .byWordWrapping
        isUserInteractionEnabled = true
        addInteraction(editMenuInteraction)
        enableLongPress = true
    }
    func updateTextStorage(updateString: Bool = true) {
        selectedElementTuple = nil
        guard let attributedText = attributedText, attributedText.length > 0 else {
            textStorage.setAttributedString(NSAttributedString())
            clearElementTupleDict()
            setNeedsDisplay()
            return
        }

        let mutAttrString = addOrdinarilyAttributes(attributedText)
        if updateString {
            clearElementTupleDict()
            getElementTupleDict(mutAttrString)
        }

        addPatternAttributes(mutAttrString)
        textStorage.setAttributedString(mutAttrString)

        setNeedsDisplay()
    }
    func clearElementTupleDict() {
        for (type, _) in elementDict {
            elementDict[type]?.removeAll()
        }
    }
    /// 核心方法,配置elementDict
    func getElementTupleDict(_ mutAttrString : NSMutableAttributedString) {
        let textString = mutAttrString.string
        let totalLength = mutAttrString.length
        guard totalLength > 0 else { return }
        let range = NSRange(location: 0, length: totalLength)

        for type in enabledTypes {
            elementDict[type] = creatElementTupleArr(type: type, from: textString, range: range)
        }
    }
    // 给所有字符串添加文字属性
    func addOrdinarilyAttributes(_ attrString : NSAttributedString) -> NSMutableAttributedString {
        let mutAttrString = NSMutableAttributedString(attributedString: attrString)
        let totalLength = mutAttrString.length
        if totalLength == 0 {
            return mutAttrString
        }

        let fullRange = NSRange(location: 0, length: totalLength)
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineBreakMode = NSLineBreakMode.byWordWrapping
        paragraphStyle.alignment = textAlignment
        paragraphStyle.lineSpacing = lineSpacing
        paragraphStyle.paragraphSpacing = paragraphSpacing

        mutAttrString.addAttributes([
            .font: font ?? UIFont.systemFont(ofSize: 14),
            .foregroundColor: textColor ?? UIColor.black,
            .paragraphStyle: paragraphStyle
        ], range: fullRange)

        return mutAttrString
    }
    /// 给目标字符串添加文字属性
    func addPatternAttributes(_ mutAttrString : NSMutableAttributedString) {
        let totalLength = mutAttrString.length
        guard totalLength > 0 else { return }

        for (type, elements) in elementDict {
            var attributes = [NSAttributedString.Key: Any]()
            switch type {
            case .hashtag:
                attributes[.foregroundColor] = hashtagColor
            case .mention:
                attributes[.foregroundColor] = mentionColor
            case .URL:
                attributes[.foregroundColor] = URLColor
            case .phone:
                attributes[.foregroundColor] = URLColor
            case .custom:
                attributes[.foregroundColor] = customColor[type] ?? textColor
            }

            for element in elements {
                let range = element.range
                guard range.location >= 0,
                      range.length > 0,
                      range.location + range.length <= totalLength else {
                    continue
                }
                mutAttrString.addAttributes(attributes, range: range)
            }
        }
    }

    func creatElementTupleArr(type: MomentLabelType, from textString: String, range: NSRange) -> [ElementTuple] {

        var elementTupleArr = [ElementTuple]()
        let nsstring = textString as NSString

        let matches = MomentLabelRegex.getMatches(type: type, from: textString, range: range)
        for match in matches {
            let start = match.range.location + type.startIndex
            let len = match.range.length + type.tenderLength - type.startIndex
            guard start >= 0, len > 0, start + len <= nsstring.length else { continue }
            let range = NSRange(location: start, length: len)
            let word = nsstring.substring(with: range)
            guard !word.isEmpty else { continue }
            elementTupleArr.append((range, MomentLabelElement.creat(with: type, text: word), type))
        }
        return elementTupleArr
    }
}

// MARK: - touch
fileprivate extension MomentLabel {

    func updateWhenSelected(_ isSelected :Bool){
        guard let elementTuple = selectedElementTuple else {return}
        let totalLength = textStorage.length
        guard totalLength > 0 else {
            selectedElementTuple = nil
            return
        }

        let range = elementTuple.range
        guard range.location >= 0,
              range.length > 0,
              range.location + range.length <= totalLength else {
            selectedElementTuple = nil
            return
        }

        //给指定索引的字符返回属性
        var attributes = textStorage.attributes(at: range.location, effectiveRange: nil)
        if isSelected {
            switch elementTuple.type {
            case .hashtag:
                attributes[NSAttributedString.Key.foregroundColor] = hashtagSelectColor
            case .mention:
                attributes[NSAttributedString.Key.foregroundColor] = mentionSelectColor
            case .URL    :
                attributes[NSAttributedString.Key.foregroundColor] = URLSelectColor
            case .phone  :
                attributes[NSAttributedString.Key.foregroundColor] = URLSelectColor
            case .custom :
                var color = self.customSelectColor[elementTuple.type] ?? self.customColor[elementTuple.type]
                color = color ?? textColor
                attributes[NSAttributedString.Key.foregroundColor] = color
            }
        } else {
            switch elementTuple.type {
            case .hashtag: attributes[NSAttributedString.Key.foregroundColor] = hashtagColor
            case .mention: attributes[NSAttributedString.Key.foregroundColor] = mentionColor
            case .URL    : attributes[NSAttributedString.Key.foregroundColor] = URLColor
            case .phone  : attributes[NSAttributedString.Key.foregroundColor] = URLColor
            case .custom : attributes[NSAttributedString.Key.foregroundColor] = customColor[elementTuple.type] ?? textColor
            }
        }

        textStorage.addAttributes(attributes, range: range)
        setNeedsDisplay()
    }

    func getSelectElementTuple(_ index: Int) -> ElementTuple? {
        guard index >= 0, index < textStorage.length else { return nil }
        for elementTuples in elementDict.values {
            for elementTuple in elementTuples {
                guard index >= elementTuple.range.location else { continue }
                guard index < elementTuple.range.location + elementTuple.range.length else { continue }
                return elementTuple
            }
        }
        return nil
    }

    func onTouch(_ touch : UITouch) {
        guard textStorage.length > 0 else { return }
        var location = touch.location(in: self)
        location.y -= drawBeginY

        let textRect = layoutManager.boundingRect(forGlyphRange: NSRange(location: 0, length: textStorage.length), in: textContainer)
        guard textRect.contains(location) else {
            if selectedElementTuple != nil {
                updateWhenSelected(false)
                selectedElementTuple = nil
            }
            return
        }

        let index = layoutManager.glyphIndex(for: location, in: textContainer)
        let elementTuple = getSelectElementTuple(index)

        switch touch.phase {
        case .began,.moved:
            if elementTuple?.range.location != selectedElementTuple?.range.location {
                updateWhenSelected(false)
                selectedElementTuple = elementTuple
                updateWhenSelected(true)
            }
        case .ended:
            guard let elementTuple = elementTuple else {
                updateWhenSelected(false)
                selectedElementTuple = nil
                if let text = text {
                    hashNormalHandler?(text)
                }
                return
            }
            updateWhenSelected(false)
            selectedElementTuple = nil
            switch elementTuple.element {
            case .hashtag(let hashtag)  : didTapHashtag(hashtag)
            case .mention(let mention)  : didTapMention(mention)
            case .URL(let URL)          : didTapURL(URL)
            case .phone(let phone)      : didTapPhone(phone)
            case .custom(let custom)    : didTapCustom(elementTuple.type, custom: custom)
            }
        default:
            updateWhenSelected(false)
            selectedElementTuple = nil
        }
    }
    /// 点击的是标签
    func didTapHashtag(_ hashtagString : String) -> Void {
        hashtagTapHandler?(hashtagString)
    }
    /// 点击的是提醒
    func didTapMention(_ mentionString : String) -> Void {
        mentionTapHandler?(mentionString)
    }
    /// 点击的是URL
    func didTapURL(_ URLString : String) -> Void {
        urlTapHandler?(URLString)
    }
    /// 点击的是phone
    func didTapPhone(_ phoneString : String) -> Void {
        phoneTapHandler?(phoneString)
    }
    /// 点击的是自定义
    func didTapCustom(_ type : MomentLabelType,custom : String) -> Void {
        guard let customHandler = customHandler[type] else {return}
        customHandler(custom)
    }
}
private var showFavorKey: Void?
public extension MomentLabel {
    var showFavor: (()->Void)? {
        set {
            objc_setAssociatedObject(self, &showFavorKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }
        get {
            return objc_getAssociatedObject(self, &showFavorKey) as? (()->Void)? ?? nil
        }
    }
}
// MARK: 手势
fileprivate extension MomentLabel {
    @objc func longPressAction(_ sender: UIGestureRecognizer) {
        guard sender.state == .began else {
            return
        }
        let configuration = UIEditMenuConfiguration(
            identifier: nil,
            sourcePoint: sender.location(in: self)
        )
        editMenuInteraction.presentEditMenu(with: configuration)
    }
    func copyText() {
        UIPasteboard.general.string = self.text
    }
    func favor() {
        showFavor?()
    }
}

extension MomentLabel: UIEditMenuInteractionDelegate {
    public func editMenuInteraction(
        _ interaction: UIEditMenuInteraction,
        menuFor configuration: UIEditMenuConfiguration,
        defaultMenu: UIMenu?
    ) -> UIMenu? {
        var actions = [
            UIAction(title: AppStrings.commonCopy, image: UIImage(systemName: "doc.on.doc")) {
                [weak self] _ in
                self?.copyText()
            }
        ]
        if showFavor != nil {
            actions.append(
                UIAction(title: AppStrings.chatMenuCollection, image: UIImage(systemName: "star")) {
                    [weak self] _ in
                    self?.favor()
                }
            )
        }
        return UIMenu(children: actions)
    }
}
