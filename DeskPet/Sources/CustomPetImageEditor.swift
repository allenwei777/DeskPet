import AppKit
import UniformTypeIdentifiers

/// 图片预览：有图时等比绘制，无图时显示内置猫咪占位
final class CustomPetPreviewView: NSView {
    var image: NSImage? {
        didSet { needsDisplay = true }
    }
    var placeholder = "" {
        didSet { needsDisplay = true }
    }

    override func draw(_ dirtyRect: NSRect) {
        let rect = bounds.insetBy(dx: 0.5, dy: 0.5)
        let path = NSBezierPath(roundedRect: rect, xRadius: 14, yRadius: 14)
        NSColor.controlBackgroundColor.setFill()
        path.fill()
        NSColor.separatorColor.setStroke()
        path.lineWidth = 1
        path.stroke()

        if let image = image, image.size.width > 0, image.size.height > 0 {
            let inset: CGFloat = bounds.height >= 120 ? 10 : 5
            let fitRect = CustomPetImageFit.rect(sourceSize: image.size, in: bounds.insetBy(dx: inset, dy: inset))
            let hints: [NSImageRep.HintKey: Any] = [.interpolation: NSImageInterpolation.high.rawValue]
            image.draw(in: fitRect, from: .zero, operation: .sourceOver, fraction: 1.0,
                       respectFlipped: false, hints: hints)
        } else {
            let fontSize: CGFloat = bounds.height >= 120 ? 14 : 10.5
            let style = NSMutableParagraphStyle()
            style.alignment = .center
            style.lineBreakMode = .byWordWrapping
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: fontSize, weight: .medium),
                .foregroundColor: NSColor.secondaryLabelColor,
                .paragraphStyle: style,
            ]
            let text = NSAttributedString(string: placeholder, attributes: attrs)
            let height = text.size().height
            text.draw(in: NSRect(x: bounds.minX + 6, y: bounds.midY - height / 2,
                                 width: bounds.width - 12, height: height))
        }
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

    init(frame frameRect: NSRect, item: CustomPetImageLibraryItem) {
        self.item = item
        super.init(frame: frameRect)
        toolTip = item.id
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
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
            view.menuProvider = menuProvider
            addSubview(view)
        }
    }
}

/// 「外观 → 自定义图片…」弹窗：顶部五种情绪 Tab + 当前情绪预览 + 图片库（右键设置情绪 / 移除 / 批量添加）
final class CustomPetImageEditorController: NSObject, NSWindowDelegate {
    private let window: NSWindow
    private let strings: Strings
    private let orderedMoods: [Mood] = Array(Mood.allCases.reversed())
    private var libraryItems: [CustomPetImageLibraryItem]
    private var assignments: [Mood: String]
    private let onSave: (CustomPetImageLibrary) -> Bool
    private var activeMood: Mood

    private var tabControl: NSSegmentedControl!
    private var currentPreview: CustomPetPreviewView!
    private var currentTitleLabel: NSTextField!
    private var clearCurrentButton: NSButton!
    private var libraryTitleLabel: NSTextField!
    private var libraryScrollView: NSScrollView!
    private var libraryGrid: CustomPetLibraryGridView!
    private var emptyLibraryLabel: NSTextField!
    private var statusLabel: NSTextField!

    init(initialLibrary: CustomPetImageLibrary, onSave: @escaping (CustomPetImageLibrary) -> Bool) {
        self.libraryItems = initialLibrary.items
        self.assignments = initialLibrary.assignments
        self.onSave = onSave
        self.strings = Strings.current
        self.activeMood = Mood.allCases.reversed().first ?? .superHappy
        self.window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 720, height: 600),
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
        let content = NSView(frame: NSRect(x: 0, y: 0, width: 720, height: 600))
        content.autoresizingMask = [.width, .height]
        window.contentView = content

        // 顶部心情 Tab
        let tab = NSSegmentedControl(labels: orderedMoods.map { strings.moodTitle($0) },
                                     trackingMode: .selectOne,
                                     target: self,
                                     action: #selector(tabChanged(_:)))
        tab.frame = NSRect(x: 24, y: 552, width: 672, height: 30)
        tab.selectedSegment = 0
        tab.segmentStyle = .automatic
        tab.font = .systemFont(ofSize: 13, weight: .medium)
        tab.setAccessibilityLabel(strings.customImageEditorHint)
        content.addSubview(tab)
        tabControl = tab

        content.addSubview(label(strings.customImageEditorHint,
                                 font: .systemFont(ofSize: 12, weight: .regular),
                                 color: .secondaryLabelColor,
                                 frame: NSRect(x: 24, y: 524, width: 672, height: 18)))

        // 当前情绪图片预览
        let preview = CustomPetPreviewView(frame: NSRect(x: 24, y: 304, width: 200, height: 200))
        preview.placeholder = strings.customImageEditorBuiltInPlaceholder
        content.addSubview(preview)
        currentPreview = preview

        let title = label("",
                          font: .systemFont(ofSize: 15, weight: .bold),
                          color: .labelColor,
                          frame: NSRect(x: 248, y: 472, width: 448, height: 22))
        content.addSubview(title)
        currentTitleLabel = title

        let hint = NSTextField(wrappingLabelWithString: strings.customImageEditorLibraryHint)
        hint.font = .systemFont(ofSize: 12.5, weight: .regular)
        hint.textColor = .secondaryLabelColor
        hint.frame = NSRect(x: 248, y: 378, width: 448, height: 76)
        content.addSubview(hint)

        let clearButton = NSButton(title: strings.customImageEditorClearCurrentButton,
                                   target: self,
                                   action: #selector(clearCurrentMood))
        clearButton.bezelStyle = .rounded
        clearButton.font = .systemFont(ofSize: 13)
        clearButton.frame = NSRect(x: 248, y: 320, width: 200, height: 30)
        content.addSubview(clearButton)
        clearCurrentButton = clearButton

        // 图库标题与添加按钮
        let libTitle = label("",
                             font: .systemFont(ofSize: 13.5, weight: .semibold),
                             color: .labelColor,
                             frame: NSRect(x: 24, y: 264, width: 400, height: 20))
        content.addSubview(libTitle)
        libraryTitleLabel = libTitle

        let addButton = NSButton(title: strings.customImageEditorAddButton,
                                 target: self,
                                 action: #selector(addImages(_:)))
        addButton.bezelStyle = .rounded
        addButton.font = .systemFont(ofSize: 13)
        addButton.frame = NSRect(x: 578, y: 258, width: 118, height: 28)
        content.addSubview(addButton)

        // 图库滚动区域
        let scroll = NSScrollView(frame: NSRect(x: 24, y: 60, width: 672, height: 192))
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
        emptyLabel.frame = NSRect(x: 60, y: 132, width: 600, height: 48)
        content.addSubview(emptyLabel)
        emptyLibraryLabel = emptyLabel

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
        let assignedItem: CustomPetImageLibraryItem? = assignments[activeMood].flatMap { id in
            libraryItems.first { $0.id == id }
        }
        currentPreview?.image = assignedItem?.image
        currentTitleLabel?.stringValue = strings.customImageEditorCurrentImageLabel(activeMood)
        clearCurrentButton?.isEnabled = assignedItem != nil
        libraryTitleLabel?.stringValue = strings.customImageEditorLibraryTitle(count: libraryItems.count)
        emptyLibraryLabel?.isHidden = !libraryItems.isEmpty

        let availableWidth = libraryScrollView?.contentSize.width ?? 0
        let gridWidth = availableWidth > 0 ? availableWidth : 632
        libraryGrid?.reload(items: libraryItems,
                            assignments: assignments,
                            activeMood: activeMood,
                            width: gridWidth) { [weak self] id in
            self?.makeContextMenu(for: id)
        }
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

    @objc private func tabChanged(_ sender: NSSegmentedControl) {
        let index = sender.selectedSegment
        guard index >= 0, index < orderedMoods.count else { return }
        activeMood = orderedMoods[index]
        updateActiveMoodUI()
        setStatus("", isError: false)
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
            var skipped = 0
            for url in panel.urls {
                guard let data = CustomPetImageStore.normalizedPNGData(from: url),
                      let image = NSImage(data: data) else {
                    skipped += 1
                    continue
                }
                if self.libraryItems.contains(where: { $0.data == data }) {
                    continue
                }
                let id = "img-\(UUID().uuidString.lowercased())"
                self.libraryItems.append(CustomPetImageLibraryItem(id: id, data: data, image: image))
            }
            if skipped > 0 {
                self.setStatus(self.strings.customImageEditorImportSkipped(count: skipped), isError: true)
            } else {
                self.setStatus("", isError: false)
            }
            self.updateActiveMoodUI()
        }
    }

    @objc private func assignFromMenu(_ sender: NSMenuItem) {
        guard let itemID = sender.representedObject as? String,
              libraryItems.contains(where: { $0.id == itemID }),
              let mood = Mood(rawValue: sender.tag) else { return }
        assignments[mood] = itemID
        activeMood = mood
        if let index = orderedMoods.firstIndex(of: mood) {
            tabControl.selectedSegment = index
        }
        updateActiveMoodUI()
        setStatus("", isError: false)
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
