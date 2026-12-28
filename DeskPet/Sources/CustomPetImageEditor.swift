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
    var isAnimated = false {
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
        let card = NSBezierPath(roundedRect: outer, xRadius: 10, yRadius: 10)
        SettingsPalette.cardBackground.setFill()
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
            card.lineWidth = 2
            card.stroke()
        } else {
            SettingsPalette.hairline.setStroke()
            card.lineWidth = 1
            card.stroke()
        }

        let dot = NSBezierPath(ovalIn: NSRect(x: outer.minX + 9, y: outer.maxY - 16, width: 7, height: 7))
        color(for: mood).setFill()
        dot.fill()

        if isAnimated {
            let badgeRect = NSRect(x: outer.maxX - 34, y: outer.maxY - 20, width: 27, height: 13)
            NSColor.controlAccentColor.setFill()
            NSBezierPath(roundedRect: badgeRect, xRadius: 4, yRadius: 4).fill()
            let badgeStyle = NSMutableParagraphStyle()
            badgeStyle.alignment = .center
            let badgeAttrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 8, weight: .bold),
                .foregroundColor: NSColor.white,
                .paragraphStyle: badgeStyle,
            ]
            NSAttributedString(string: "GIF", attributes: badgeAttrs).draw(
                in: NSRect(x: badgeRect.minX, y: badgeRect.minY + 1, width: badgeRect.width, height: 11)
            )
        }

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
        let background = NSBezierPath(roundedRect: outer, xRadius: 10, yRadius: 10)
        SettingsPalette.windowBackground.setFill()
        background.fill()
        SettingsPalette.hairline.setStroke()
        background.lineWidth = 1
        background.stroke()

        if item.image.size.width > 0, item.image.size.height > 0 {
            let fit = CustomPetImageFit.rect(sourceSize: item.image.size, in: bounds.insetBy(dx: 7, dy: 7))
            let hints: [NSImageRep.HintKey: Any] = [.interpolation: NSImageInterpolation.high.rawValue]
            item.image.draw(in: fit, from: .zero, operation: .sourceOver, fraction: 1.0,
                            respectFlipped: false, hints: hints)
        }

        if isActiveAssignment {
            let highlight = NSBezierPath(roundedRect: outer, xRadius: 10, yRadius: 10)
            NSColor.controlAccentColor.setStroke()
            highlight.lineWidth = 2
            highlight.stroke()
        }

        if item.isAnimated {
            let badgeRect = NSRect(x: bounds.maxX - 31, y: bounds.maxY - 20, width: 24, height: 13)
            NSColor.controlAccentColor.withAlphaComponent(0.92).setFill()
            NSBezierPath(roundedRect: badgeRect, xRadius: 4, yRadius: 4).fill()
            let style = NSMutableParagraphStyle()
            style.alignment = .center
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 8, weight: .bold),
                .foregroundColor: NSColor.white,
                .paragraphStyle: style,
            ]
            NSAttributedString(string: "GIF", attributes: attrs).draw(
                in: NSRect(x: badgeRect.minX, y: badgeRect.minY + 1, width: badgeRect.width, height: 11)
            )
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

/// 横向自动换行、纵向滚动的图库网格（根据可用宽度自动决定列数）
final class CustomPetLibraryGridView: NSView {
    override var isFlipped: Bool { true }
    /// 当前内容需要的最小高度；滚动区域变高时用它撑满文档视图
    private(set) var contentMinimumHeight: CGFloat = 160

    func reload(items: [CustomPetImageLibraryItem],
                assignments: [Mood: String],
                activeMood: Mood,
                width: CGFloat,
                onClick: @escaping (String) -> Void,
                menuProvider: @escaping (String) -> NSMenu?) {
        subviews.forEach { $0.removeFromSuperview() }
        let side: CGFloat = 80
        let spacing: CGFloat = 10
        let margin: CGFloat = 8
        let columns = max(1, Int(floor((max(width, 1) - margin * 2 + spacing) / (side + spacing))))
        let rows = max(1, (items.count + columns - 1) / columns)
        let minWidth = CGFloat(columns) * side + CGFloat(columns - 1) * spacing + margin * 2
        let gridWidth = max(width, minWidth)
        let contentHeight = margin * 2 + CGFloat(rows) * side + CGFloat(max(0, rows - 1)) * spacing
        contentMinimumHeight = max(contentHeight, 160)
        frame = NSRect(x: 0, y: 0, width: gridWidth, height: contentMinimumHeight)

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

/// 嵌入式自定义图片管理器的持久化状态（用于设置窗口语言重建时保留待保存的编辑）
struct CustomPetImageLibraryState {
    var items: [CustomPetImageLibraryItem]
    var assignments: [Mood: String]
    var savedAssignments: [Mood: String]
    var savedItemIDs: Set<String>

    init(library: CustomPetImageLibrary) {
        self.items = library.items
        self.assignments = library.assignments
        self.savedAssignments = library.assignments
        self.savedItemIDs = Set(library.items.map { $0.id })
    }

    init(items: [CustomPetImageLibraryItem], assignments: [Mood: String],
         savedAssignments: [Mood: String], savedItemIDs: Set<String>) {
        self.items = items
        self.assignments = assignments
        self.savedAssignments = savedAssignments
        self.savedItemIDs = savedItemIDs
    }
}

/// 图库滚动区域的圆角卡片底色
final class CustomPetLibraryBackdropView: NSView {
    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds, xRadius: 10, yRadius: 10)
        SettingsPalette.cardBackground.setFill()
        path.fill()
    }
}

/// 嵌入设置窗口的「自定义图片」页：五种心情预览 + 图库（左键/右键分配、添加即保存）+ 保存/还原
final class CustomPetImageManagerView: NSView {
    override var isFlipped: Bool { true }

    private let orderedMoods: [Mood] = Array(Mood.allCases.reversed())
    private var state: CustomPetImageLibraryState
    private let onSave: (CustomPetImageLibrary) -> Bool
    private let onPersistItems: ([CustomPetImageLibraryItem]) -> Bool
    private let onReloadLibrary: () -> CustomPetImageLibrary
    private let onRestoreBuiltIn: () -> Void
    private let onStateChanged: () -> Void
    private var activeMood: Mood

    private var previewViews: [Mood: CustomPetPreviewView] = [:]
    private var libraryTitleLabel: NSTextField?
    private var clearButton: NSButton?
    private var addButton: NSButton?
    private var samplePackButton: NSButton?
    private var backdropView: CustomPetLibraryBackdropView?
    private var libraryScrollView: NSScrollView?
    private var libraryGrid: CustomPetLibraryGridView?
    private var emptyLabel: NSTextField?
    private var revertButton: NSButton?
    private var saveButton: NSButton?
    private var restoreButton: NSButton?
    private var statusLabel: NSTextField?
    private var hintLabel: NSTextField?

    init(state: CustomPetImageLibraryState,
         onSave: @escaping (CustomPetImageLibrary) -> Bool,
         onPersistItems: @escaping ([CustomPetImageLibraryItem]) -> Bool,
         onReloadLibrary: @escaping () -> CustomPetImageLibrary,
         onRestoreBuiltIn: @escaping () -> Void,
         onStateChanged: @escaping () -> Void) {
        self.state = state
        self.onSave = onSave
        self.onPersistItems = onPersistItems
        self.onReloadLibrary = onReloadLibrary
        self.onRestoreBuiltIn = onRestoreBuiltIn
        self.onStateChanged = onStateChanged
        self.activeMood = orderedMoods.first ?? .superHappy
        super.init(frame: NSRect(x: 0, y: 0, width: 492, height: 436))
        buildUI()
        updateUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func exportState() -> CustomPetImageLibraryState {
        state
    }

    private var isDirty: Bool {
        state.assignments != state.savedAssignments ||
            Set(state.items.map { $0.id }) != state.savedItemIDs
    }

    private func assignedItem(for mood: Mood) -> CustomPetImageLibraryItem? {
        state.assignments[mood].flatMap { id in
            state.items.first { $0.id == id }
        }
    }

    // MARK: - UI 构建

    private func buildUI() {
        subviews.forEach { $0.removeFromSuperview() }
        previewViews = [:]
        let t = Strings.current
        let width = bounds.width

        let cardSpacing: CGFloat = 8
        let cardWidth: CGFloat = 92
        for (index, mood) in orderedMoods.enumerated() {
            let preview = CustomPetPreviewView(
                frame: NSRect(x: CGFloat(index) * (cardWidth + cardSpacing), y: 0,
                              width: cardWidth, height: 116),
                mood: mood
            )
            preview.title = t.moodTitle(mood)
            preview.placeholder = t.customImageEditorBuiltInPlaceholder
            preview.onClick = { [weak self] mood in
                self?.selectMood(mood)
            }
            addSubview(preview)
            previewViews[mood] = preview
        }

        let title = makeLabel("", font: .systemFont(ofSize: 13, weight: .semibold),
                              color: .labelColor, frame: NSRect(x: 0, y: 132, width: 164, height: 20))
        addSubview(title)
        libraryTitleLabel = title

        let clear = makeButton(t.customImageEditorClearCurrentButton, x: 170, y: 128, width: 210,
                               action: #selector(clearCurrentMood))
        clear.font = .systemFont(ofSize: 12.5)
        addSubview(clear)
        clearButton = clear

        let add = makeButton(t.customImageEditorAddButton, x: 388, y: 128, width: 104,
                             action: #selector(addImages))
        add.font = .systemFont(ofSize: 12.5)
        addSubview(add)
        addButton = add

        let backdrop = CustomPetLibraryBackdropView(frame: NSRect(x: 0, y: 162, width: width, height: 176))
        addSubview(backdrop)
        backdropView = backdrop

        let scroll = NSScrollView(frame: NSRect(x: 4, y: 166, width: width - 8, height: 168))
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.borderType = .noBorder
        scroll.drawsBackground = false
        scroll.backgroundColor = .clear
        let grid = CustomPetLibraryGridView(frame: NSRect(x: 0, y: 0, width: width - 8, height: 160))
        scroll.documentView = grid
        addSubview(scroll)
        libraryScrollView = scroll
        libraryGrid = grid

        let empty = NSTextField(wrappingLabelWithString: t.customImageEditorEmptyLibrary)
        empty.font = .systemFont(ofSize: 12.5, weight: .regular)
        empty.textColor = .secondaryLabelColor
        empty.alignment = .center
        empty.frame = NSRect(x: 12, y: 228, width: width - 24, height: 44)
        addSubview(empty)
        emptyLabel = empty

        let restore = makeButton(t.useBuiltInCat, x: 0, y: 350, width: 130,
                                 action: #selector(restoreBuiltInTapped))
        restore.font = .systemFont(ofSize: 12.5)
        addSubview(restore)
        restoreButton = restore

        let sample = makeButton(t.customImageEditorSamplePackButton, x: 138, y: 350, width: 132,
                                action: #selector(samplePackTapped))
        sample.font = .systemFont(ofSize: 12.5)
        sample.toolTip = t.customImageEditorSamplePackTooltip
        sample.setAccessibilityLabel(t.customImageEditorSamplePackTooltip)
        addSubview(sample)
        samplePackButton = sample

        let revert = makeButton(t.customImageEditorRevertButton, x: 288, y: 350, width: 80,
                                action: #selector(revertTapped))
        revert.font = .systemFont(ofSize: 12.5)
        addSubview(revert)
        revertButton = revert

        let save = makeButton(t.customImageEditorSaveChangesButton, x: 376, y: 350, width: 116,
                              action: #selector(saveTapped))
        save.font = .systemFont(ofSize: 12.5, weight: .semibold)
        save.bezelColor = .controlAccentColor
        addSubview(save)
        saveButton = save

        let status = makeLabel("", font: .systemFont(ofSize: 11.5, weight: .regular),
                               color: .secondaryLabelColor, frame: NSRect(x: 0, y: 386, width: width, height: 16))
        status.lineBreakMode = .byTruncatingTail
        addSubview(status)
        statusLabel = status

        let hint = NSTextField(wrappingLabelWithString: t.customImageEditorLibraryHint)
        hint.font = .systemFont(ofSize: 11.5, weight: .regular)
        hint.textColor = .secondaryLabelColor
        hint.frame = NSRect(x: 0, y: 404, width: width, height: 32)
        addSubview(hint)
        hintLabel = hint
        layoutContent()
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        layoutContent()
    }

    /// 根据当前可用高度重排页面：顶部心情预览与按钮固定，图库区域随高度伸展，底部操作区贴近窗口底部。
    private func layoutContent() {
        let width = bounds.width
        let height = bounds.height
        guard width > 0, height > 0, !previewViews.isEmpty else { return }
        let cardSpacing: CGFloat = 8
        let cardWidth: CGFloat = 92
        for (index, mood) in orderedMoods.enumerated() {
            previewViews[mood]?.frame = NSRect(x: CGFloat(index) * (cardWidth + cardSpacing), y: 0,
                                               width: cardWidth, height: 116)
        }
        libraryTitleLabel?.frame = NSRect(x: 0, y: 132, width: 164, height: 20)
        clearButton?.frame = NSRect(x: 170, y: 128, width: 210, height: 30)
        addButton?.frame = NSRect(x: 388, y: 128, width: 104, height: 30)

        // 底部信息区固定三行：操作按钮 / 状态 / 两行提示，给足高度避免英文提示被裁切
        let hintHeight: CGFloat = 40
        let hintY = height - hintHeight - 4
        let statusY = hintY - 20
        let actionsY = statusY - 36
        let backdropY: CGFloat = 162
        let backdropBottom = max(backdropY + 96, actionsY - 12)
        let backdropHeight = backdropBottom - backdropY
        backdropView?.frame = NSRect(x: 0, y: backdropY, width: width, height: backdropHeight)
        libraryScrollView?.frame = NSRect(x: 4, y: backdropY + 4, width: width - 8, height: max(72, backdropHeight - 8))
        emptyLabel?.frame = NSRect(x: 12, y: backdropY + (backdropHeight - 44) / 2, width: width - 24, height: 44)

        restoreButton?.frame = NSRect(x: 0, y: actionsY, width: 130, height: 30)
        samplePackButton?.frame = NSRect(x: 138, y: actionsY, width: 132, height: 30)
        revertButton?.frame = NSRect(x: 288, y: actionsY, width: 80, height: 30)
        saveButton?.frame = NSRect(x: 376, y: actionsY, width: 116, height: 30)
        statusLabel?.frame = NSRect(x: 0, y: statusY, width: width, height: 16)
        hintLabel?.frame = NSRect(x: 0, y: hintY, width: width, height: hintHeight)
        syncGridHeight()
    }

    private func syncGridHeight() {
        guard let scroll = libraryScrollView, let grid = libraryGrid else { return }
        let target = max(grid.contentMinimumHeight, scroll.contentSize.height)
        if abs(grid.frame.height - target) > 0.5 {
            grid.frame.size.height = target
        }
    }

    private func makeLabel(_ text: String, font: NSFont, color: NSColor, frame: NSRect) -> NSTextField {
        let field = NSTextField(labelWithString: text)
        field.font = font
        field.textColor = color
        field.lineBreakMode = .byTruncatingTail
        field.frame = frame
        return field
    }

    private func makeButton(_ title: String, x: CGFloat, y: CGFloat, width: CGFloat,
                            action: Selector) -> NSButton {
        let button = NSButton(title: title, target: self, action: action)
        button.bezelStyle = .rounded
        button.font = .systemFont(ofSize: 13)
        button.frame = NSRect(x: x, y: y, width: width, height: 30)
        return button
    }

    private func setStatus(_ message: String, isError: Bool) {
        statusLabel?.stringValue = message
        statusLabel?.textColor = isError ? .systemRed : .secondaryLabelColor
    }

    // MARK: - 状态刷新

    func updateUI() {
        let t = Strings.current
        for mood in orderedMoods {
            guard let preview = previewViews[mood] else { continue }
            let item = assignedItem(for: mood)
            preview.image = item?.image
            preview.isAnimated = item?.isAnimated ?? false
            preview.isActive = mood == activeMood
            preview.setAccessibilityValue(item == nil
                ? t.customImageEditorBuiltInPlaceholder
                : t.customImageEditorCurrentImageLabel(mood))
        }
        libraryTitleLabel?.stringValue = t.customImageEditorLibraryTitle(count: state.items.count)
        clearButton?.isEnabled = assignedItem(for: activeMood) != nil
        emptyLabel?.isHidden = !state.items.isEmpty
        revertButton?.isEnabled = isDirty
        saveButton?.isEnabled = isDirty
        restoreButton?.isEnabled = !state.items.isEmpty

        if let scroll = libraryScrollView, let grid = libraryGrid {
            let availableWidth = scroll.contentSize.width > 0 ? scroll.contentSize.width : bounds.width - 8
            grid.reload(items: state.items, assignments: state.assignments, activeMood: activeMood,
                        width: availableWidth,
                        onClick: { [weak self] id in self?.assignToActiveMood(id) },
                        menuProvider: { [weak self] id in self?.makeContextMenu(for: id) })
            syncGridHeight()
        }
    }

    private func selectMood(_ mood: Mood) {
        activeMood = mood
        updateUI()
        setStatus("", isError: false)
    }

    func reloadFromDisk(clearStatus: Bool = true) {
        let disk = onReloadLibrary()
        state = CustomPetImageLibraryState(library: disk)
        if clearStatus { setStatus("", isError: false) }
        updateUI()
        onStateChanged()
    }

    func discardPendingChanges() {
        guard isDirty else { return }
        reloadFromDisk(clearStatus: true)
    }

    // MARK: - 菜单与点击分配

    private func makeContextMenu(for itemID: String) -> NSMenu {
        let t = Strings.current
        let menu = NSMenu()
        let header = NSMenuItem(title: t.customImageEditorSetAsHeader, action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        for mood in orderedMoods {
            let item = NSMenuItem(title: t.customImageEditorAssignToMood(mood),
                                  action: #selector(assignFromMenu(_:)),
                                  keyEquivalent: "")
            item.target = self
            item.tag = mood.rawValue
            item.representedObject = itemID
            item.state = state.assignments[mood] == itemID ? .on : .off
            menu.addItem(item)
        }
        menu.addItem(.separator())
        let remove = NSMenuItem(title: t.customImageEditorRemoveFromLibrary,
                                action: #selector(removeFromMenu(_:)),
                                keyEquivalent: "")
        remove.target = self
        remove.representedObject = itemID
        menu.addItem(remove)
        return menu
    }

    private func assignToActiveMood(_ itemID: String) {
        guard state.items.contains(where: { $0.id == itemID }) else { return }
        state.assignments[activeMood] = itemID
        updateUI()
        setStatus("", isError: false)
    }

    @objc private func assignFromMenu(_ sender: NSMenuItem) {
        guard let itemID = sender.representedObject as? String,
              state.items.contains(where: { $0.id == itemID }),
              let mood = Mood(rawValue: sender.tag) else { return }
        state.assignments[mood] = itemID
        activeMood = mood
        updateUI()
        setStatus("", isError: false)
    }

    @objc private func removeFromMenu(_ sender: NSMenuItem) {
        guard let itemID = sender.representedObject as? String else { return }
        state.items.removeAll { $0.id == itemID }
        for (mood, id) in state.assignments where id == itemID {
            state.assignments.removeValue(forKey: mood)
        }
        updateUI()
        setStatus("", isError: false)
    }

    // MARK: - 按钮动作

    @objc private func clearCurrentMood() {
        state.assignments.removeValue(forKey: activeMood)
        updateUI()
        setStatus("", isError: false)
    }

    @objc private func addImages() {
        let t = Strings.current
        let panel = NSOpenPanel()
        panel.title = t.customImagePanelTitle
        panel.message = t.customImagePanelMessage
        panel.prompt = t.customImagePanelPrompt
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.canCreateDirectories = false
        let completion: (NSApplication.ModalResponse) -> Void = { [weak self] response in
            guard let self, response == .OK else { return }
            self.importImages(from: panel.urls)
        }
        if let hostWindow = window {
            panel.beginSheetModal(for: hostWindow, completionHandler: completion)
        } else {
            panel.begin(completionHandler: completion)
        }
    }

    /// 规范化、去重并立即持久化新添加的图片；情绪分配仍只在点「保存更改」时提交
    func importImages(from urls: [URL]) {
        var skipped = 0
        var newItems: [CustomPetImageLibraryItem] = []
        for url in urls {
            guard let imported = CustomPetImageStore.importImage(from: url) else {
                skipped += 1
                continue
            }
            if state.items.contains(where: { $0.data == imported.data }) ||
                newItems.contains(where: { $0.data == imported.data }) {
                continue
            }
            let id = "img-\(UUID().uuidString.lowercased())"
            newItems.append(CustomPetImageLibraryItem(id: id, data: imported.data, image: imported.image,
                                                      animation: imported.animation,
                                                      fileExtension: imported.fileExtension))
        }
        guard !newItems.isEmpty else {
            if skipped > 0 {
                setStatus(Strings.current.customImageEditorImportSkipped(count: skipped), isError: true)
            }
            updateUI()
            return
        }
        guard onPersistItems(newItems) else {
            setStatus(Strings.current.customImageSaveFailedBubble, isError: true)
            updateUI()
            return
        }
        state.items.append(contentsOf: newItems)
        state.savedItemIDs.formUnion(newItems.map { $0.id })
        if skipped > 0 {
            setStatus(Strings.current.customImageEditorImportSkipped(count: skipped), isError: true)
        } else {
            setStatus("", isError: false)
        }
        updateUI()
        onStateChanged()
    }

    @objc private func samplePackTapped() {
        addSamplePack(from: MochiSamplePack.bundledDirectory())
    }

    /// 离线内置示例包：解码 5 张心情图 + GIF，新增的立即持久化到图库；未分配的心情自动套用并保存。
    /// 已有自定义情绪分配不会被覆盖，只把图片加入图库，保留用户当前搭配。
    func addSamplePack(from directory: URL?) {
        let t = Strings.current
        guard let loaded = MochiSamplePack.load(from: directory) else {
            setStatus(t.customImageEditorSamplePackUnavailable, isError: true)
            updateUI()
            return
        }
        var newItems: [CustomPetImageLibraryItem] = []
        var idsByFile: [String: String] = [:]
        for (entry, imported) in loaded {
            if let existing = state.items.first(where: { $0.data == imported.data }) {
                idsByFile[entry.fileName] = existing.id
                continue
            }
            if let pending = newItems.first(where: { $0.data == imported.data }) {
                idsByFile[entry.fileName] = pending.id
                continue
            }
            let id = "img-\(UUID().uuidString.lowercased())"
            let item = CustomPetImageLibraryItem(id: id, data: imported.data, image: imported.image,
                                                 animation: imported.animation,
                                                 fileExtension: imported.fileExtension)
            newItems.append(item)
            idsByFile[entry.fileName] = id
        }
        if !newItems.isEmpty {
            guard onPersistItems(newItems) else {
                setStatus(t.customImageEditorSamplePackSaveFailed, isError: true)
                updateUI()
                return
            }
            state.items.append(contentsOf: newItems)
            state.savedItemIDs.formUnion(newItems.map { $0.id })
        }
        var applied = 0
        for (entry, _) in loaded {
            guard let mood = entry.mood, let id = idsByFile[entry.fileName] else { continue }
            if state.assignments[mood] == nil {
                state.assignments[mood] = id
                applied += 1
            }
        }
        if applied > 0 {
            let library = CustomPetImageLibrary(items: state.items, assignments: state.assignments)
            if onSave(library) {
                state.savedAssignments = state.assignments
                state.savedItemIDs = Set(state.items.map { $0.id })
            } else {
                setStatus(t.customImageEditorSamplePackSaveFailed, isError: true)
                updateUI()
                onStateChanged()
                return
            }
        }
        updateUI()
        if newItems.isEmpty && applied == 0 {
            setStatus(t.customImageEditorSamplePackUpToDate, isError: false)
        } else {
            setStatus(t.customImageEditorSamplePackAdded(newCount: newItems.count, appliedCount: applied),
                      isError: false)
        }
        onStateChanged()
    }

    @objc private func revertTapped() {
        reloadFromDisk(clearStatus: true)
    }

    @objc private func saveTapped() {
        let library = CustomPetImageLibrary(items: state.items, assignments: state.assignments)
        if onSave(library) {
            state.savedAssignments = state.assignments
            state.savedItemIDs = Set(state.items.map { $0.id })
            setStatus("", isError: false)
            updateUI()
            onStateChanged()
        } else {
            setStatus(Strings.current.customImageSaveFailedBubble, isError: true)
            updateUI()
        }
    }

    @objc private func restoreBuiltInTapped() {
        onRestoreBuiltIn()
        reloadFromDisk(clearStatus: true)
    }
}
