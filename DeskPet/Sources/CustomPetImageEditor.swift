import AppKit
import UniformTypeIdentifiers

/// 单个心情预览卡片：显示该情绪当前图片或内置猫咪占位与情绪名，高亮当前选中项并支持点击切换
final class CustomPetPreviewView: NSView {
    let mood: Mood
    var title: String = "" {
        didSet {
            setAccessibilityLabel(title)
            needsDisplay = true
        }
    }
    var image: NSImage? {
        didSet { needsDisplay = true }
    }
    var placeholder = "" {
        didSet { needsDisplay = true }
    }
    var isActive = false {
        didSet { needsDisplay = true }
    }
    var onClick: ((Mood) -> Void)?

    init(frame frameRect: NSRect, mood: Mood) {
        self.mood = mood
        super.init(frame: frameRect)
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        onClick?(mood)
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .pointingHand)
    }

    override func accessibilityPerformPress() -> Bool {
        onClick?(mood)
        return true
    }

    private func color(for mood: Mood) -> NSColor {
        switch mood {
        case .superHappy: return .systemPink
        case .happy: return .systemOrange
        case .calm: return .systemTeal
        case .sad: return .systemPurple
        case .verySad: return .systemBlue
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        let outer = bounds.insetBy(dx: 1.5, dy: 1.5)
        let card = NSBezierPath(roundedRect: outer, xRadius: 12, yRadius: 12)
        NSColor.controlBackgroundColor.setFill()
        card.fill()

        let imageRect = NSRect(x: outer.minX + 8, y: outer.minY + 28,
                               width: outer.width - 16, height: outer.height - 38)
        if let image = image, image.size.width > 0, image.size.height > 0 {
            let fitRect = CustomPetImageFit.rect(sourceSize: image.size, in: imageRect)
            let hints: [NSImageRep.HintKey: Any] = [.interpolation: NSImageInterpolation.high.rawValue]
            image.draw(in: fitRect, from: .zero, operation: .sourceOver, fraction: 1.0,
                       respectFlipped: false, hints: hints)
        } else {
            let style = NSMutableParagraphStyle()
            style.alignment = .center
            style.lineBreakMode = .byWordWrapping
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 11, weight: .medium),
                .foregroundColor: NSColor.secondaryLabelColor,
                .paragraphStyle: style,
            ]
            let text = NSAttributedString(string: placeholder, attributes: attrs)
            let height = text.size().height
            text.draw(in: NSRect(x: imageRect.minX + 4, y: imageRect.midY - height / 2,
                                 width: imageRect.width - 8, height: height))
        }

        if isActive {
            NSColor.controlAccentColor.setStroke()
            card.lineWidth = 2.5
            card.stroke()
        } else {
            NSColor.separatorColor.setStroke()
            card.lineWidth = 1
            card.stroke()
        }

        let dot = NSBezierPath(ovalIn: NSRect(x: outer.minX + 9, y: outer.maxY - 16, width: 7, height: 7))
        color(for: mood).setFill()
        dot.fill()

        let style = NSMutableParagraphStyle()
        style.alignment = .center
        style.lineBreakMode = .byTruncatingTail
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12, weight: isActive ? .semibold : .medium),
            .foregroundColor: isActive ? NSColor.labelColor : NSColor.secondaryLabelColor,
            .paragraphStyle: style,
        ]
        NSAttributedString(string: title, attributes: attrs).draw(
            in: NSRect(x: outer.minX + 6, y: outer.minY + 6, width: outer.width - 12, height: 18)
        )
    }
}

/// 图库中的一张缩略图：绘制图片、已分配情绪的小色点、当前标签选中项的高亮边框，并支持右键菜单
final class CustomPetLibraryItemView: NSView {
    let item: CustomPetImageLibraryItem
    var assignedMoods: [Mood] = [] {
        didSet { needsDisplay = true }
    }
    var isActiveAssignment = false {
        didSet { needsDisplay = true }
    }
    var menuProvider: ((String) -> NSMenu?)?
    var onClick: ((String) -> Void)?

    init(frame frameRect: NSRect, item: CustomPetImageLibraryItem) {
        self.item = item
        super.init(frame: frameRect)
        toolTip = item.id
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        onClick?(item.id)
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .pointingHand)
    }

    override func accessibilityPerformPress() -> Bool {
        onClick?(item.id)
        return true
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        menuProvider?(item.id)
    }

    private func color(for mood: Mood) -> NSColor {
        switch mood {
        case .superHappy: return .systemPink
        case .happy: return .systemOrange
        case .calm: return .systemTeal
        case .sad: return .systemPurple
        case .verySad: return .systemBlue
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        let outer = bounds.insetBy(dx: 1.5, dy: 1.5)
        let background = NSBezierPath(roundedRect: outer, xRadius: 12, yRadius: 12)
        NSColor.controlBackgroundColor.setFill()
        background.fill()
        NSColor.separatorColor.setStroke()
        background.lineWidth = 1
        background.stroke()

        if item.image.size.width > 0, item.image.size.height > 0 {
            let fit = CustomPetImageFit.rect(sourceSize: item.image.size, in: bounds.insetBy(dx: 7, dy: 7))
            let hints: [NSImageRep.HintKey: Any] = [.interpolation: NSImageInterpolation.high.rawValue]
            item.image.draw(in: fit, from: .zero, operation: .sourceOver, fraction: 1.0,
                            respectFlipped: false, hints: hints)
        }

        if isActiveAssignment {
            let highlight = NSBezierPath(roundedRect: outer, xRadius: 12, yRadius: 12)
            NSColor.controlAccentColor.setStroke()
            highlight.lineWidth = 2.5
            highlight.stroke()
        }

        // 已分配情绪的小色点，方便看出这张图复用了哪些心情
        for (index, mood) in assignedMoods.enumerated() {
            let dotRect = NSRect(x: 7 + CGFloat(index) * 10, y: bounds.maxY - 17, width: 8, height: 8)
            let dot = NSBezierPath(ovalIn: dotRect)
            color(for: mood).setFill()
            dot.fill()
            NSColor.windowBackgroundColor.setStroke()
            dot.lineWidth = 1
            dot.stroke()
        }
    }
}

/// 横向自动换行、纵向滚动的图库网格
final class CustomPetLibraryGridView: NSView {
    override var isFlipped: Bool { true }

    func reload(items: [CustomPetImageLibraryItem],
                assignments: [Mood: String],
                activeMood: Mood,
                width: CGFloat,
                onClick: @escaping (String) -> Void,
                menuProvider: @escaping (String) -> NSMenu?) {
        subviews.forEach { $0.removeFromSuperview() }
        let columns = 6
        let side: CGFloat = 92
        let spacing: CGFloat = 12
        let margin: CGFloat = 10
        let rows = max(1, (items.count + columns - 1) / columns)
        let gridWidth = max(width, CGFloat(columns) * side + CGFloat(columns - 1) * spacing + margin * 2)
        let contentHeight = margin * 2 + CGFloat(rows) * side + CGFloat(max(0, rows - 1)) * spacing
        frame = NSRect(x: 0, y: 0, width: gridWidth, height: max(contentHeight, 160))

        let moodOrder = Array(Mood.allCases.reversed())
        for (index, item) in items.enumerated() {
            let column = index % columns
            let row = index / columns
            let x = margin + CGFloat(column) * (side + spacing)
            let y = margin + CGFloat(row) * (side + spacing)
            let view = CustomPetLibraryItemView(frame: NSRect(x: x, y: y, width: side, height: side), item: item)
            view.assignedMoods = moodOrder.filter { assignments[$0] == item.id }
            view.isActiveAssignment = assignments[activeMood] == item.id
            view.onClick = onClick
            view.menuProvider = menuProvider
            addSubview(view)
        }
    }
}

/// 「外观 → 自定义图片…」弹窗：顶部五种情绪 Tab + 五个心情预览卡片 + 图片库（添加即保存；情绪分配点保存生效）
final class CustomPetImageEditorController: NSObject, NSWindowDelegate {
    private let window: NSWindow
    private let strings: Strings
    private let orderedMoods: [Mood] = Array(Mood.allCases.reversed())
    private var libraryItems: [CustomPetImageLibraryItem]
    private var assignments: [Mood: String]
    private let onSave: (CustomPetImageLibrary) -> Bool
    private let onPersistItems: ([CustomPetImageLibraryItem]) -> Bool
    private var activeMood: Mood

    private var tabControl: NSSegmentedControl!
    private var previewViews: [Mood: CustomPetPreviewView] = [:]
    private var clearCurrentButton: NSButton!
    private var libraryTitleLabel: NSTextField!
    private var libraryScrollView: NSScrollView!
    private var libraryGrid: CustomPetLibraryGridView!
    private var emptyLibraryLabel: NSTextField!
    private var statusLabel: NSTextField!

    init(initialLibrary: CustomPetImageLibrary,
         onSave: @escaping (CustomPetImageLibrary) -> Bool,
         persistItems: @escaping ([CustomPetImageLibraryItem]) -> Bool = { CustomPetImageStore.addItems($0) }) {
        self.libraryItems = initialLibrary.items
        self.assignments = initialLibrary.assignments
        self.onSave = onSave
        self.onPersistItems = persistItems
        self.strings = Strings.current
        self.activeMood = Mood.allCases.reversed().first ?? .superHappy
        self.window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 720, height: 640),
                               styleMask: [.titled, .closable],
                               backing: .buffered,
                               defer: false)
        super.init()
        window.title = strings.customImageEditorTitle
        window.isReleasedWhenClosed = false
        window.level = .floating
        window.delegate = self
        buildContent()
        updateActiveMoodUI()
    }

    private func label(_ text: String, font: NSFont, color: NSColor, frame: NSRect) -> NSTextField {
        let field = NSTextField(labelWithString: text)
        field.font = font
        field.textColor = color
        field.lineBreakMode = .byTruncatingTail
        field.frame = frame
        return field
    }

    private func buildContent() {
        let content = NSView(frame: NSRect(x: 0, y: 0, width: 720, height: 640))
        content.autoresizingMask = [.width, .height]
        window.contentView = content

        // 顶部心情 Tab
        let tab = NSSegmentedControl(labels: orderedMoods.map { strings.moodTitle($0) },
                                     trackingMode: .selectOne,
                                     target: self,
                                     action: #selector(tabChanged(_:)))
        tab.frame = NSRect(x: 24, y: 586, width: 672, height: 30)
        tab.selectedSegment = 0
        tab.segmentStyle = .automatic
        tab.font = .systemFont(ofSize: 13, weight: .medium)
        tab.setAccessibilityLabel(strings.customImageEditorHint)
        content.addSubview(tab)
        tabControl = tab

        // 五个心情预览卡片：一次看全所有情绪的当前图片，点击卡片也可切换心情
        let cardSpacing: CGFloat = 10
        let cardWidth: CGFloat = 126
        let cardHeight: CGFloat = 140
        for (index, mood) in orderedMoods.enumerated() {
            let preview = CustomPetPreviewView(
                frame: NSRect(x: 24 + CGFloat(index) * (cardWidth + cardSpacing), y: 424,
                              width: cardWidth, height: cardHeight),
                mood: mood
            )
            preview.title = strings.moodTitle(mood)
            preview.placeholder = strings.customImageEditorBuiltInPlaceholder
            preview.onClick = { [weak self] mood in
                self?.selectMood(mood)
            }
            content.addSubview(preview)
            previewViews[mood] = preview
        }

        // 图库标题、当前情绪恢复按钮与添加按钮
        let libTitle = label("",
                             font: .systemFont(ofSize: 13.5, weight: .semibold),
                             color: .labelColor,
                             frame: NSRect(x: 24, y: 378, width: 330, height: 20))
        content.addSubview(libTitle)
        libraryTitleLabel = libTitle

        let clearButton = NSButton(title: strings.customImageEditorClearCurrentButton,
                                   target: self,
                                   action: #selector(clearCurrentMood))
        clearButton.bezelStyle = .rounded
        clearButton.font = .systemFont(ofSize: 13)
        clearButton.frame = NSRect(x: 368, y: 375, width: 196, height: 28)
        content.addSubview(clearButton)
        clearCurrentButton = clearButton

        let addButton = NSButton(title: strings.customImageEditorAddButton,
                                 target: self,
                                 action: #selector(addImages(_:)))
        addButton.bezelStyle = .rounded
        addButton.font = .systemFont(ofSize: 13)
        addButton.frame = NSRect(x: 578, y: 375, width: 118, height: 28)
        content.addSubview(addButton)

        // 图库滚动区域
        let scroll = NSScrollView(frame: NSRect(x: 24, y: 126, width: 672, height: 232))
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.borderType = .bezelBorder
        scroll.drawsBackground = true
        scroll.backgroundColor = .controlBackgroundColor
        let grid = CustomPetLibraryGridView(frame: NSRect(x: 0, y: 0, width: 650, height: 160))
        scroll.documentView = grid
        content.addSubview(scroll)
        libraryScrollView = scroll
        libraryGrid = grid

        let emptyLabel = NSTextField(wrappingLabelWithString: strings.customImageEditorEmptyLibrary)
        emptyLabel.font = .systemFont(ofSize: 12.5, weight: .regular)
        emptyLabel.textColor = .secondaryLabelColor
        emptyLabel.alignment = .center
        emptyLabel.frame = NSRect(x: 60, y: 218, width: 600, height: 48)
        content.addSubview(emptyLabel)
        emptyLibraryLabel = emptyLabel

        // 文字提示移到弹窗底部
        let hint = NSTextField(wrappingLabelWithString: strings.customImageEditorLibraryHint)
        hint.font = .systemFont(ofSize: 12.5, weight: .regular)
        hint.textColor = .secondaryLabelColor
        hint.frame = NSRect(x: 24, y: 66, width: 672, height: 36)
        content.addSubview(hint)

        // 底部状态与按钮
        let status = label("",
                           font: .systemFont(ofSize: 11.5, weight: .regular),
                           color: .secondaryLabelColor,
                           frame: NSRect(x: 24, y: 22, width: 470, height: 16))
        content.addSubview(status)
        statusLabel = status

        let cancelButton = NSButton(title: strings.customImageEditorCancelButton,
                                    target: self,
                                    action: #selector(cancelPressed))
        cancelButton.bezelStyle = .rounded
        cancelButton.font = .systemFont(ofSize: 13)
        cancelButton.frame = NSRect(x: 520, y: 16, width: 84, height: 30)
        cancelButton.keyEquivalent = "\u{1b}"
        content.addSubview(cancelButton)

        let saveButton = NSButton(title: strings.customImageEditorSaveButton,
                                  target: self,
                                  action: #selector(savePressed))
        saveButton.bezelStyle = .rounded
        saveButton.font = .systemFont(ofSize: 13)
        saveButton.frame = NSRect(x: 612, y: 16, width: 84, height: 30)
        saveButton.keyEquivalent = "\r"
        content.addSubview(saveButton)
    }

    private func updateActiveMoodUI() {
        for mood in orderedMoods {
            let assignedItem: CustomPetImageLibraryItem? = assignments[mood].flatMap { id in
                libraryItems.first { $0.id == id }
            }
            if let preview = previewViews[mood] {
                preview.image = assignedItem?.image
                preview.isActive = mood == activeMood
                preview.setAccessibilityValue(assignedItem == nil
                    ? strings.customImageEditorBuiltInPlaceholder
                    : strings.customImageEditorCurrentImageLabel(mood))
            }
        }
        let activeAssigned = assignments[activeMood].flatMap { id in
            libraryItems.first { $0.id == id }
        }
        clearCurrentButton?.isEnabled = activeAssigned != nil
        libraryTitleLabel?.stringValue = strings.customImageEditorLibraryTitle(count: libraryItems.count)
        emptyLibraryLabel?.isHidden = !libraryItems.isEmpty

        let availableWidth = libraryScrollView?.contentSize.width ?? 0
        let gridWidth = availableWidth > 0 ? availableWidth : 632
        libraryGrid?.reload(items: libraryItems,
                            assignments: assignments,
                            activeMood: activeMood,
                            width: gridWidth,
                            onClick: { [weak self] id in
            self?.assignToActiveMood(id)
        }, menuProvider: { [weak self] id in
            self?.makeContextMenu(for: id)
        })
    }

    private func makeContextMenu(for itemID: String) -> NSMenu {
        let menu = NSMenu()
        let header = NSMenuItem(title: strings.customImageEditorSetAsHeader, action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        for mood in orderedMoods {
            let item = NSMenuItem(title: strings.customImageEditorAssignToMood(mood),
                                  action: #selector(assignFromMenu(_:)),
                                  keyEquivalent: "")
            item.target = self
            item.tag = mood.rawValue
            item.representedObject = itemID
            item.state = assignments[mood] == itemID ? .on : .off
            menu.addItem(item)
        }
        menu.addItem(.separator())
        let remove = NSMenuItem(title: strings.customImageEditorRemoveFromLibrary,
                                action: #selector(removeFromMenu(_:)),
                                keyEquivalent: "")
        remove.target = self
        remove.representedObject = itemID
        menu.addItem(remove)
        return menu
    }

    func runModal() -> Bool {
        NSApp.activate(ignoringOtherApps: true)
        window.center()
        window.makeKeyAndOrderFront(nil)
        return NSApp.runModal(for: window) == .OK
    }

    func windowWillClose(_ notification: Notification) {
        NSApp.stopModal(withCode: .cancel)
    }

    private func setStatus(_ message: String, isError: Bool) {
        statusLabel?.stringValue = message
        statusLabel?.textColor = isError ? .systemRed : .secondaryLabelColor
    }

    private func selectMood(_ mood: Mood) {
        activeMood = mood
        if let index = orderedMoods.firstIndex(of: mood) {
            tabControl.selectedSegment = index
        }
        updateActiveMoodUI()
        setStatus("", isError: false)
    }

    @objc private func tabChanged(_ sender: NSSegmentedControl) {
        let index = sender.selectedSegment
        guard index >= 0, index < orderedMoods.count else { return }
        selectMood(orderedMoods[index])
    }

    @objc private func clearCurrentMood() {
        assignments.removeValue(forKey: activeMood)
        updateActiveMoodUI()
        setStatus("", isError: false)
    }

    @objc private func addImages(_ sender: NSButton) {
        let panel = NSOpenPanel()
        panel.title = strings.customImagePanelTitle
        panel.message = strings.customImagePanelMessage
        panel.prompt = strings.customImagePanelPrompt
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.canCreateDirectories = false
        panel.beginSheetModal(for: window) { [weak self] response in
            guard let self, response == .OK else { return }
            self.importImages(from: panel.urls)
        }
    }

    /// 规范化、去重并立即持久化新添加的图片；情绪分配仍只在点「保存」时提交
    func importImages(from urls: [URL]) {
        var skipped = 0
        var newItems: [CustomPetImageLibraryItem] = []
        for url in urls {
            guard let data = CustomPetImageStore.normalizedPNGData(from: url),
                  let image = NSImage(data: data) else {
                skipped += 1
                continue
            }
            if libraryItems.contains(where: { $0.data == data }) ||
                newItems.contains(where: { $0.data == data }) {
                continue
            }
            let id = "img-\(UUID().uuidString.lowercased())"
            newItems.append(CustomPetImageLibraryItem(id: id, data: data, image: image))
        }
        guard !newItems.isEmpty else {
            if skipped > 0 {
                setStatus(strings.customImageEditorImportSkipped(count: skipped), isError: true)
            }
            updateActiveMoodUI()
            return
        }
        guard onPersistItems(newItems) else {
            setStatus(strings.customImageSaveFailedBubble, isError: true)
            updateActiveMoodUI()
            return
        }
        libraryItems.append(contentsOf: newItems)
        if skipped > 0 {
            setStatus(strings.customImageEditorImportSkipped(count: skipped), isError: true)
        } else {
            setStatus("", isError: false)
        }
        updateActiveMoodUI()
    }

    private func assignToActiveMood(_ itemID: String) {
        guard libraryItems.contains(where: { $0.id == itemID }) else { return }
        assignments[activeMood] = itemID
        updateActiveMoodUI()
        setStatus("", isError: false)
    }

    @objc private func assignFromMenu(_ sender: NSMenuItem) {
        guard let itemID = sender.representedObject as? String,
              libraryItems.contains(where: { $0.id == itemID }),
              let mood = Mood(rawValue: sender.tag) else { return }
        assignments[mood] = itemID
        selectMood(mood)
    }

    @objc private func removeFromMenu(_ sender: NSMenuItem) {
        guard let itemID = sender.representedObject as? String else { return }
        libraryItems.removeAll { $0.id == itemID }
        var nextAssignments = assignments
        for (mood, assignedID) in assignments where assignedID == itemID {
            nextAssignments.removeValue(forKey: mood)
        }
        assignments = nextAssignments
        updateActiveMoodUI()
        setStatus("", isError: false)
    }

    @objc private func cancelPressed() {
        NSApp.stopModal(withCode: .cancel)
        window.orderOut(nil)
    }

    @objc private func savePressed() {
        let library = CustomPetImageLibrary(items: libraryItems, assignments: assignments)
        if onSave(library) {
            NSApp.stopModal(withCode: .OK)
            window.orderOut(nil)
        } else {
            setStatus(strings.customImageSaveFailedBubble, isError: true)
        }
    }
}
