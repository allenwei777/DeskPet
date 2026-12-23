import AppKit
import UniformTypeIdentifiers

/// 单个情绪槽位的图片预览：有图时等比绘制，无图时显示内置猫咪占位
final class CustomPetPreviewView: NSView {
    var image: NSImage? {
        didSet { needsDisplay = true }
    }
    var placeholder = "" {
        didSet { needsDisplay = true }
    }

    override func draw(_ dirtyRect: NSRect) {
        let rect = bounds.insetBy(dx: 0.5, dy: 0.5)
        let path = NSBezierPath(roundedRect: rect, xRadius: 10, yRadius: 10)
        NSColor.controlBackgroundColor.setFill()
        path.fill()
        NSColor.separatorColor.setStroke()
        path.lineWidth = 1
        path.stroke()

        if let image = image, image.size.width > 0, image.size.height > 0 {
            let fitRect = CustomPetImageFit.rect(sourceSize: image.size, in: bounds.insetBy(dx: 5, dy: 5))
            let hints: [NSImageRep.HintKey: Any] = [.interpolation: NSImageInterpolation.high.rawValue]
            image.draw(in: fitRect, from: .zero, operation: .sourceOver, fraction: 1.0,
                       respectFlipped: false, hints: hints)
        } else {
            let style = NSMutableParagraphStyle()
            style.alignment = .center
            style.lineBreakMode = .byWordWrapping
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 10.5, weight: .medium),
                .foregroundColor: NSColor.secondaryLabelColor,
                .paragraphStyle: style,
            ]
            let text = NSAttributedString(string: placeholder, attributes: attrs)
            let height = text.size().height
            text.draw(in: NSRect(x: bounds.minX + 4, y: bounds.midY - height / 2,
                                 width: bounds.width - 8, height: height))
        }
    }
}

/// 「外观 → 自定义图片…」弹窗：为五种情绪分别选择 / 清除图片，保存后作用于对应情绪
final class CustomPetImageEditorController: NSObject, NSWindowDelegate {
    private let window: NSWindow
    private var slotData: [Mood: Data]
    private let onSave: ([Mood: Data]) -> Bool
    private let strings: Strings
    private var previewViews: [Mood: CustomPetPreviewView] = [:]
    private var clearButtons: [Mood: NSButton] = [:]
    private var statusLabel: NSTextField?

    init(initialData: [Mood: Data], onSave: @escaping ([Mood: Data]) -> Bool) {
        self.slotData = initialData
        self.onSave = onSave
        self.strings = Strings.current
        self.window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 560, height: 500),
                               styleMask: [.titled, .closable],
                               backing: .buffered,
                               defer: false)
        super.init()
        window.title = strings.customImageEditorTitle
        window.isReleasedWhenClosed = false
        window.level = .floating
        window.delegate = self
        buildContent()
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
        let content = NSView(frame: NSRect(x: 0, y: 0, width: 560, height: 500))
        content.autoresizingMask = [.width, .height]
        window.contentView = content

        content.addSubview(label(strings.customImageEditorTitle,
                                 font: .systemFont(ofSize: 17, weight: .bold),
                                 color: .labelColor,
                                 frame: NSRect(x: 24, y: 456, width: 512, height: 24)))
        content.addSubview(label(strings.customImageEditorSubtitle,
                                 font: .systemFont(ofSize: 12, weight: .regular),
                                 color: .secondaryLabelColor,
                                 frame: NSRect(x: 24, y: 432, width: 512, height: 18)))

        for (index, mood) in Mood.allCases.reversed().enumerated() {
            let rowY = 340 - CGFloat(index) * 70
            let row = NSRect(x: 24, y: rowY, width: 512, height: 64)

            let moodLabel = label(strings.moodTitle(mood),
                                  font: .systemFont(ofSize: 13.5, weight: .semibold),
                                  color: .labelColor,
                                  frame: NSRect(x: row.minX, y: rowY + 22, width: 112, height: 20))
            content.addSubview(moodLabel)

            let preview = CustomPetPreviewView(frame: NSRect(x: row.minX + 120, y: rowY, width: 64, height: 64))
            preview.placeholder = strings.customImageEditorBuiltInPlaceholder
            if let data = slotData[mood], let image = NSImage(data: data) {
                preview.image = image
            }
            content.addSubview(preview)
            previewViews[mood] = preview

            let chooseButton = NSButton(title: strings.customImageEditorChooseButton,
                                        target: self,
                                        action: #selector(chooseImage(_:)))
            chooseButton.bezelStyle = .rounded
            chooseButton.font = .systemFont(ofSize: 13)
            chooseButton.frame = NSRect(x: row.minX + 198, y: rowY + 18, width: 110, height: 28)
            chooseButton.tag = mood.rawValue
            chooseButton.setAccessibilityLabel("\(strings.moodTitle(mood)) \(strings.customImageEditorChooseButton)")
            content.addSubview(chooseButton)

            let clearButton = NSButton(title: strings.customImageEditorClearButton,
                                       target: self,
                                       action: #selector(clearImage(_:)))
            clearButton.bezelStyle = .rounded
            clearButton.font = .systemFont(ofSize: 13)
            clearButton.frame = NSRect(x: row.minX + 316, y: rowY + 18, width: 72, height: 28)
            clearButton.tag = mood.rawValue
            clearButton.isEnabled = slotData[mood] != nil
            clearButton.setAccessibilityLabel("\(strings.moodTitle(mood)) \(strings.customImageEditorClearButton)")
            content.addSubview(clearButton)
            clearButtons[mood] = clearButton
        }

        let status = label("",
                           font: .systemFont(ofSize: 11.5, weight: .regular),
                           color: .secondaryLabelColor,
                           frame: NSRect(x: 24, y: 20, width: 320, height: 16))
        content.addSubview(status)
        statusLabel = status

        let cancelButton = NSButton(title: strings.customImageEditorCancelButton,
                                    target: self,
                                    action: #selector(cancelPressed))
        cancelButton.bezelStyle = .rounded
        cancelButton.font = .systemFont(ofSize: 13)
        cancelButton.frame = NSRect(x: 360, y: 16, width: 84, height: 30)
        cancelButton.keyEquivalent = "\u{1b}"
        content.addSubview(cancelButton)

        let saveButton = NSButton(title: strings.customImageEditorSaveButton,
                                  target: self,
                                  action: #selector(savePressed))
        saveButton.bezelStyle = .rounded
        saveButton.font = .systemFont(ofSize: 13)
        saveButton.frame = NSRect(x: 452, y: 16, width: 84, height: 30)
        saveButton.keyEquivalent = "\r"
        content.addSubview(saveButton)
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

    @objc private func chooseImage(_ sender: NSButton) {
        guard let mood = Mood(rawValue: sender.tag) else { return }
        let panel = NSOpenPanel()
        panel.title = strings.customImagePanelTitle
        panel.message = strings.customImagePanelMessage
        panel.prompt = strings.customImagePanelPrompt
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.canCreateDirectories = false
        panel.beginSheetModal(for: window) { [weak self] response in
            guard let self, response == .OK, let url = panel.url else { return }
            guard let data = CustomPetImageStore.normalizedPNGData(from: url),
                  let image = NSImage(data: data) else {
                self.setStatus(self.strings.customImageFailedBubble, isError: true)
                return
            }
            self.slotData[mood] = data
            self.previewViews[mood]?.image = image
            self.clearButtons[mood]?.isEnabled = true
            self.setStatus("", isError: false)
        }
    }

    @objc private func clearImage(_ sender: NSButton) {
        guard let mood = Mood(rawValue: sender.tag) else { return }
        slotData[mood] = nil
        previewViews[mood]?.image = nil
        sender.isEnabled = false
        setStatus("", isError: false)
    }

    @objc private func cancelPressed() {
        NSApp.stopModal(withCode: .cancel)
        window.orderOut(nil)
    }

    @objc private func savePressed() {
        if onSave(slotData) {
            NSApp.stopModal(withCode: .OK)
            window.orderOut(nil)
        } else {
            setStatus(strings.customImageSaveFailedBubble, isError: true)
        }
    }
}
