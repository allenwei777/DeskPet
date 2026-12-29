import AppKit

/// 设置窗口读取的当前状态快照
struct PetSettingsSnapshot {
    let mood: Mood
    let moodValue: Int
    let weeklyAutoEnabled: Bool
    let coat: CoatTheme
    let hasCustomImages: Bool
    let scale: CGFloat
    let edgeSittingEnabled: Bool
    let edgeClimbingEnabled: Bool
    let crawlSpeedMultiplier: CGFloat
    let napEnabled: Bool
    let napThreshold: TimeInterval
    let pomodoroPhase: PomodoroPhase
    let pomodoroIsPaused: Bool
    let pomodoroRemaining: String
    let sittingEnabled: Bool
    let sittingRemaining: String
    let sittingInterval: TimeInterval
    let languageSetting: AppLanguage
    let appVersion: String
    let systemNotificationsEnabled: Bool
    let systemNotificationsPending: Bool
    let systemNotificationsDenied: Bool
}

/// 设置窗口向 PetView 读写状态与执行操作；菜单和设置窗口共用同一套 PetView 逻辑
protocol PetSettingsDelegate: AnyObject {
    func settingsSnapshot() -> PetSettingsSnapshot
    func settingsSetWeeklySchedule(_ enabled: Bool)
    func settingsSetMood(_ mood: Mood)
    func settingsSetCoat(_ coat: CoatTheme)
    func settingsSetScale(_ scale: CGFloat)
    func settingsSetEdgeSitting(_ enabled: Bool)
    func settingsSetEdgeClimbing(_ enabled: Bool)
    func settingsSetCrawlSpeed(_ multiplier: CGFloat)
    func settingsSetNapEnabled(_ enabled: Bool)
    func settingsSetNapThreshold(_ seconds: TimeInterval)
    func settingsPomodoroStart()
    func settingsPomodoroTogglePause()
    func settingsPomodoroSkip()
    func settingsPomodoroRestart()
    func settingsPomodoroStop()
    func settingsSetSittingEnabled(_ enabled: Bool)
    func settingsSetSittingInterval(_ seconds: TimeInterval)
    func settingsSittingSnooze()
    func settingsSittingReset()
    func settingsSittingTest()
    func settingsSetLanguage(_ language: AppLanguage)
    func settingsResetPosition()
    func settingsSetSystemNotificationsEnabled(_ enabled: Bool)
    func settingsLoadCustomImageLibrary() -> CustomPetImageLibrary
    func settingsPersistCustomImageItems(_ items: [CustomPetImageLibraryItem]) -> Bool
    func settingsSaveCustomImageLibrary(_ library: CustomPetImageLibrary) -> Bool
    func settingsUseBuiltInCat()
}

/// 顶部为原点的设置页容器
final class PetSettingsPageView: NSView {
    override var isFlipped: Bool { true }
}

/// 系统设置风格中使用的自适应浅灰/深灰分组底色与窗口底色
enum SettingsPalette {
    static let cardBackground = NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor(srgbRed: 0.172, green: 0.172, blue: 0.180, alpha: 1)
            : NSColor(srgbRed: 0.949, green: 0.949, blue: 0.957, alpha: 1)
    }
    static let windowBackground = NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor(srgbRed: 0.118, green: 0.118, blue: 0.125, alpha: 1)
            : .white
    }
    static let hairline = NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor.white.withAlphaComponent(0.12)
            : NSColor.black.withAlphaComponent(0.09)
    }
}

/// 圆角分组卡片（macOS 系统设置风格：浅灰填充、无描边、细内缩分隔线）
final class SettingsCardView: NSView {
    override var isFlipped: Bool { true }
    private let separatorYs: [CGFloat]
    private let cornerRadius: CGFloat

    init(frame: NSRect, separatorYs: [CGFloat], cornerRadius: CGFloat = 10) {
        self.separatorYs = separatorYs
        self.cornerRadius = cornerRadius
        super.init(frame: frame)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draw(_ dirtyRect: NSRect) {
        SettingsPalette.cardBackground.setFill()
        NSBezierPath(roundedRect: bounds, xRadius: cornerRadius, yRadius: cornerRadius).fill()
        SettingsPalette.hairline.setStroke()
        for y in separatorYs {
            let line = NSBezierPath()
            line.move(to: NSPoint(x: 16, y: y))
            line.line(to: NSPoint(x: bounds.width - 16, y: y))
            line.lineWidth = 1
            line.stroke()
        }
    }
}

/// macOS 风格的彩色图标瓦片（SF Symbols 白色图案）
final class SettingsIconView: NSView {
    var symbolName: String = "" { didSet { needsDisplay = true } }
    var tintColor: NSColor = .systemBlue { didSet { needsDisplay = true } }
    var symbolPointSize: CGFloat = 13 { didSet { needsDisplay = true } }

    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds, xRadius: bounds.width * 0.24, yRadius: bounds.height * 0.24)
        let top = tintColor.blended(withFraction: 0.16, of: .white) ?? tintColor
        let bottom = tintColor.blended(withFraction: 0.08, of: .black) ?? tintColor
        NSGradient(starting: top, ending: bottom)?.draw(in: path, angle: -90)
        NSColor.white.withAlphaComponent(0.18).setStroke()
        path.lineWidth = 0.6
        path.stroke()
        guard let base = NSImage(systemSymbolName: symbolName, accessibilityDescription: nil) else { return }
        let config = NSImage.SymbolConfiguration(pointSize: symbolPointSize, weight: .semibold)
            .applying(NSImage.SymbolConfiguration(paletteColors: [.white]))
        let image = base.withSymbolConfiguration(config) ?? base
        let side = min(bounds.width, bounds.height) * 0.56
        let rect = NSRect(x: bounds.midX - side / 2, y: bounds.midY - side / 2, width: side, height: side)
        image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1.0,
                   respectFlipped: false, hints: nil)
    }
}

/// 左侧边栏的一行：图标 + 标题；选中时蓝色圆角背景 + 白字
final class SettingsSidebarItemView: NSView {
    let title: String
    var isSelected = false {
        didSet { updateAppearance() }
    }
    var onClick: (() -> Void)?
    private let iconView: SettingsIconView
    private let titleLabel: NSTextField

    init(frame frameRect: NSRect, title: String, symbolName: String, tint: NSColor) {
        self.title = title
        let icon = SettingsIconView(frame: NSRect(x: 10, y: 4, width: 26, height: 26))
        icon.symbolName = symbolName
        icon.tintColor = tint
        icon.symbolPointSize = 13
        self.iconView = icon
        let label = NSTextField(labelWithString: title)
        label.font = .systemFont(ofSize: 13, weight: .regular)
        label.lineBreakMode = .byTruncatingTail
        label.frame = NSRect(x: 46, y: 6, width: frameRect.width - 54, height: 20)
        self.titleLabel = label
        super.init(frame: frameRect)
        addSubview(iconView)
        addSubview(titleLabel)
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        setAccessibilityLabel(title)
        updateAppearance()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func updateTitle(_ newTitle: String) {
        titleLabel.stringValue = newTitle
        setAccessibilityLabel(newTitle)
    }

    private func updateAppearance() {
        titleLabel.font = .systemFont(ofSize: 13, weight: isSelected ? .medium : .regular)
        titleLabel.textColor = isSelected ? .white : .labelColor
        setAccessibilityValue(isSelected ? "selected" : "not selected")
        needsDisplay = true
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        onClick?()
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .pointingHand)
    }

    override func accessibilityPerformPress() -> Bool {
        onClick?()
        return true
    }

    override func draw(_ dirtyRect: NSRect) {
        if isSelected {
            let path = NSBezierPath(roundedRect: bounds, xRadius: 8, yRadius: 8)
            NSColor.controlAccentColor.setFill()
            path.fill()
        }
    }
}

/// 原生 AppKit 设置窗口：macOS「系统设置」风格的左侧边栏 + 右侧圆角卡片内容
final class PetSettingsWindowController: NSObject, NSWindowDelegate {
    private struct PageInfo {
        let title: String
        let symbolName: String
        let tint: NSColor
    }

    private weak var delegate: PetSettingsDelegate?
    private let window: NSWindow
    private let sidebarEffect = NSVisualEffectView()
    private let sidebarList = PetSettingsPageView()
    private let pageContainer = PetSettingsPageView()
    private var sidebarItems: [SettingsSidebarItemView] = []
    private var pages: [NSView] = []
    private var selectedIndex = 0
    private var refreshTimer: Timer?
    private var menuTrackingDepth = 0
    private var menuTrackingObservers: [NSObjectProtocol] = []
    private var didPositionWindow = false
    private var currentCustomManager: CustomPetImageManagerView?

    // Page 0: 心情与外观
    private var moodValueLabel: NSTextField?
    private var weeklySwitch: NSSwitch?
    private var manualMoodPopUp: NSPopUpButton?
    private var coatPopUp: NSPopUpButton?
    private var scalePopUp: NSPopUpButton?

    // Page 2: 桌面行为
    private var edgeSittingSwitch: NSSwitch?
    private var edgeClimbingSwitch: NSSwitch?
    private var gazeFollowSwitch: NSSwitch?
    private var crawlSpeedPopUp: NSPopUpButton?
    private var napSwitch: NSSwitch?
    private var napDelayPopUp: NSPopUpButton?

    // Page 3: 专注与提醒
    private var pomodoroStatusLabel: NSTextField?
    private var pomodoroStartButton: NSButton?
    private var pomodoroPauseButton: NSButton?
    private var pomodoroSkipButton: NSButton?
    private var pomodoroRestartButton: NSButton?
    private var pomodoroStopButton: NSButton?
    private var sittingStatusLabel: NSTextField?
    private var sittingEnabledSwitch: NSSwitch?
    private var sittingIntervalPopUp: NSPopUpButton?
    private var sittingSnoozeButton: NSButton?
    private var sittingResetButton: NSButton?
    private var sittingTestButton: NSButton?

    // Page 4: 通知
    private var notificationsSwitch: NSSwitch?
    private var notificationsStatusLabel: NSTextField?

    // Page 5: 通用
    private var languagePopUp: NSPopUpButton?
    private var versionLabel: NSTextField?

    private let orderedMoods: [Mood] = Array(Mood.allCases.reversed())

    init(delegate: PetSettingsDelegate) {
        self.delegate = delegate
        self.window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 760, height: 520),
                               styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                               backing: .buffered,
                               defer: false)
        super.init()
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.tabbingMode = .disallowed
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.backgroundColor = SettingsPalette.windowBackground
        window.minSize = NSSize(width: 760, height: 500)
        installMenuTrackingObservers()
        buildShell()
        rebuildSidebarAndPages()
    }

    deinit {
        refreshTimer?.invalidate()
        for observer in menuTrackingObservers {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    /// 下拉菜单展开期间暂停 0.5 秒定时刷新，避免定时 selectItem 与菜单跟踪互相覆盖导致多个勾选。
    private func installMenuTrackingObservers() {
        let center = NotificationCenter.default
        menuTrackingObservers.append(center.addObserver(forName: NSMenu.didBeginTrackingNotification,
                                                        object: nil, queue: .main) { [weak self] _ in
            self?.menuTrackingDepth += 1
        })
        menuTrackingObservers.append(center.addObserver(forName: NSMenu.didEndTrackingNotification,
                                                        object: nil, queue: .main) { [weak self] _ in
            guard let self else { return }
            self.menuTrackingDepth = max(0, self.menuTrackingDepth - 1)
            if self.menuTrackingDepth == 0 { self.refresh() }
        })
    }

    // MARK: - 外壳

    private func buildShell() {
        let content = NSView(frame: NSRect(x: 0, y: 0, width: 760, height: 520))
        content.autoresizingMask = [.width, .height]
        window.contentView = content

        sidebarEffect.frame = NSRect(x: 0, y: 0, width: 220, height: 520)
        sidebarEffect.autoresizingMask = [.height]
        sidebarEffect.material = .sidebar
        sidebarEffect.blendingMode = .behindWindow
        sidebarEffect.state = .active
        content.addSubview(sidebarEffect)

        sidebarList.frame = NSRect(x: 0, y: 0, width: 220, height: 520)
        sidebarList.autoresizingMask = [.height]
        sidebarEffect.addSubview(sidebarList)

        // Right content starts below the transparent titlebar; no redundant page header card.
        pageContainer.frame = NSRect(x: 220, y: 0, width: 540, height: 492)
        pageContainer.autoresizingMask = [.width, .height]
        content.addSubview(pageContainer)
    }

    private func pageInfos(_ t: Strings) -> [PageInfo] {
        [
            PageInfo(title: t.settingsTabMoodAppearance,
                     symbolName: "face.smiling", tint: .systemYellow),
            PageInfo(title: t.settingsTabCustomImages,
                     symbolName: "photo", tint: .systemPurple),
            PageInfo(title: t.settingsTabDesktop,
                     symbolName: "desktopcomputer", tint: .systemTeal),
            PageInfo(title: t.settingsTabFocus,
                     symbolName: "timer", tint: .systemOrange),
            PageInfo(title: t.settingsTabNotifications,
                     symbolName: "bell", tint: .systemRed),
            PageInfo(title: t.settingsTabGeneral,
                     symbolName: "gearshape", tint: .systemGray),
        ]
    }

    // MARK: - 窗口显示 / 定时刷新

    func show() {
        if !didPositionWindow {
            window.center()
            didPositionWindow = true
        }
        refresh()
        startRefreshTimer()
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    private func startRefreshTimer() {
        guard refreshTimer == nil else { return }
        let timer = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.refresh()
        }
        RunLoop.main.add(timer, forMode: .common)
        refreshTimer = timer
    }

    func windowWillClose(_ notification: Notification) {
        refreshTimer?.invalidate()
        refreshTimer = nil
        currentCustomManager?.discardPendingChanges()
    }

    /// 仅允许拖动调整窗口高度；宽度固定在 760pt，便于各设置页布局稳定。
    func windowWillResize(_ sender: NSWindow, to frameSize: NSSize) -> NSSize {
        NSSize(width: 760, height: max(500, frameSize.height))
    }

    func windowDidResize(_ notification: Notification) {
        window.contentView?.layoutSubtreeIfNeeded()
        layoutCustomManagerForCurrentHeight()
    }

    private func layoutCustomManagerForCurrentHeight() {
        guard let manager = currentCustomManager else { return }
        let height = max(436, pageContainer.bounds.height - 20)
        let frame = NSRect(x: 24, y: 8, width: 492, height: height)
        if manager.frame != frame { manager.frame = frame }
    }

    // MARK: - 重建侧栏与页面（首次与语言切换）

    private func clearPageReferences() {
        moodValueLabel = nil
        weeklySwitch = nil
        manualMoodPopUp = nil
        coatPopUp = nil
        scalePopUp = nil
        edgeSittingSwitch = nil
        edgeClimbingSwitch = nil
        crawlSpeedPopUp = nil
        napSwitch = nil
        napDelayPopUp = nil
        pomodoroStatusLabel = nil
        pomodoroStartButton = nil
        pomodoroPauseButton = nil
        pomodoroSkipButton = nil
        pomodoroRestartButton = nil
        pomodoroStopButton = nil
        sittingStatusLabel = nil
        sittingEnabledSwitch = nil
        sittingIntervalPopUp = nil
        sittingSnoozeButton = nil
        sittingResetButton = nil
        sittingTestButton = nil
        notificationsSwitch = nil
        notificationsStatusLabel = nil
        languagePopUp = nil
        versionLabel = nil
        currentCustomManager = nil
    }

    private func rebuildSidebarAndPages() {
        let preservedCustomState = currentCustomManager?.exportState()
        let previousIndex = selectedIndex
        let t = Strings.current

        sidebarList.subviews.forEach { $0.removeFromSuperview() }
        sidebarItems = []
        let infos = pageInfos(t)
        for (index, info) in infos.enumerated() {
            let item = SettingsSidebarItemView(frame: NSRect(x: 8, y: 56 + CGFloat(index) * 36, width: 204, height: 32),
                                               title: info.title,
                                               symbolName: info.symbolName,
                                               tint: info.tint)
            item.isSelected = index == selectedIndex
            item.onClick = { [weak self] in
                self?.selectPage(index)
            }
            sidebarList.addSubview(item)
            sidebarItems.append(item)
        }

        pageContainer.subviews.forEach { $0.removeFromSuperview() }
        pages.removeAll()
        clearPageReferences()

        let builders: [() -> NSView] = [
            { self.buildMoodAppearancePage(t) },
            { self.buildCustomImagesPage(infos[1], preservedState: preservedCustomState) },
            { self.buildDesktopPage(t) },
            { self.buildFocusPage(t) },
            { self.buildNotificationsPage(t) },
            { self.buildGeneralPage(t) },
        ]
        for (index, builder) in builders.enumerated() {
            let page = builder()
            page.frame = pageContainer.bounds
            page.autoresizingMask = [.width, .height]
            page.isHidden = index != selectedIndex
            pageContainer.addSubview(page)
            pages.append(page)
        }
        _ = previousIndex
        refresh()
    }

    private func selectPage(_ index: Int) {
        guard index >= 0, index < pages.count else { return }
        selectedIndex = index
        for (i, page) in pages.enumerated() {
            page.isHidden = i != index
        }
        for (i, item) in sidebarItems.enumerated() {
            item.isSelected = i == index
        }
        refresh()
    }

    // MARK: - 刷新动态状态

    func refresh() {
        guard menuTrackingDepth == 0 else { return }
        guard let snapshot = delegate?.settingsSnapshot() else { return }
        let t = Strings.current

        moodValueLabel?.stringValue = t.settingsMoodValue(snapshot.mood,
                                                          value: snapshot.moodValue,
                                                          auto: snapshot.weeklyAutoEnabled)
        weeklySwitch?.state = snapshot.weeklyAutoEnabled ? .on : .off
        manualMoodPopUp?.isEnabled = !snapshot.weeklyAutoEnabled
        if let index = orderedMoods.firstIndex(of: snapshot.mood) {
            setPopUpSelection(manualMoodPopUp, index: index)
        }
        if let index = CoatTheme.allCases.firstIndex(of: snapshot.coat) {
            setPopUpSelection(coatPopUp, index: index)
        }
        setPopUpSelection(scalePopUp, index: closestIndex(to: snapshot.scale, in: WindowPrefs.scalePresets))

        edgeSittingSwitch?.state = snapshot.edgeSittingEnabled ? .on : .off
        edgeClimbingSwitch?.state = snapshot.edgeClimbingEnabled ? .on : .off
        gazeFollowSwitch?.state = WindowPrefs.loadGazeFollow() ? .on : .off
        let speeds = WindowPrefs.crawlSpeedPresets.map { $0.multiplier }
        setPopUpSelection(crawlSpeedPopUp, index: closestIndex(to: snapshot.crawlSpeedMultiplier, in: speeds))
        napSwitch?.state = snapshot.napEnabled ? .on : .off
        setPopUpSelection(napDelayPopUp, index: closestIndex(to: snapshot.napThreshold, in: NapState.thresholdPresets))

        pomodoroStatusLabel?.stringValue = t.pomodoroMenuTitle(phase: snapshot.pomodoroPhase,
                                                               isPaused: snapshot.pomodoroIsPaused,
                                                               remaining: snapshot.pomodoroRemaining)
        let pomodoroActive = snapshot.pomodoroPhase != .idle
        pomodoroStartButton?.isHidden = pomodoroActive
        pomodoroPauseButton?.isHidden = !pomodoroActive
        pomodoroSkipButton?.isHidden = !pomodoroActive
        pomodoroRestartButton?.isHidden = !pomodoroActive
        pomodoroStopButton?.isHidden = !pomodoroActive
        let focusMinutes = Int(PomodoroState.focusDuration / 60)
        pomodoroStartButton?.title = t.pomodoroStartTitle(focusMinutes: focusMinutes)
        pomodoroPauseButton?.title = t.pomodoroToggleTitle(isPaused: snapshot.pomodoroIsPaused,
                                                           remaining: snapshot.pomodoroRemaining)
        pomodoroSkipButton?.title = t.pomodoroSkipTitle(phase: snapshot.pomodoroPhase)
        pomodoroRestartButton?.title = t.pomodoroRestartTitle(focusMinutes: focusMinutes)
        pomodoroStopButton?.title = t.pomodoroStop

        sittingStatusLabel?.stringValue = t.sittingReminderMenuTitle(isEnabled: snapshot.sittingEnabled,
                                                                     remaining: snapshot.sittingRemaining)
        sittingEnabledSwitch?.state = snapshot.sittingEnabled ? .on : .off
        setPopUpSelection(sittingIntervalPopUp, index: closestIndex(to: snapshot.sittingInterval,
                                                                    in: SittingReminderState.intervalPresets))
        sittingSnoozeButton?.isEnabled = snapshot.sittingEnabled
        sittingResetButton?.isEnabled = snapshot.sittingEnabled
        sittingTestButton?.isEnabled = snapshot.sittingEnabled

        let notificationsOn = snapshot.systemNotificationsEnabled || snapshot.systemNotificationsPending
        notificationsSwitch?.state = notificationsOn ? .on : .off
        if snapshot.systemNotificationsPending {
            notificationsStatusLabel?.stringValue = t.settingsNotificationsPending
        } else if snapshot.systemNotificationsDenied {
            notificationsStatusLabel?.stringValue = t.settingsNotificationsDenied
        } else if snapshot.systemNotificationsEnabled {
            notificationsStatusLabel?.stringValue = t.settingsNotificationsOn
        } else {
            notificationsStatusLabel?.stringValue = t.settingsNotificationsOff
        }

        if let index = AppLanguage.allCases.firstIndex(of: snapshot.languageSetting) {
            setPopUpSelection(languagePopUp, index: index)
        }
        versionLabel?.stringValue = snapshot.appVersion
    }

    /// 同步 NSPopUpButton 的选中项与每个菜单项的勾选状态，确保任意时刻只有一个勾选。
    private func setPopUpSelection(_ popUp: NSPopUpButton?, index: Int) {
        guard let popUp = popUp, index >= 0, index < popUp.numberOfItems else { return }
        if popUp.indexOfSelectedItem != index {
            popUp.selectItem(at: index)
        }
        if let items = popUp.menu?.items {
            for (itemIndex, item) in items.enumerated() {
                let desired: NSControl.StateValue = itemIndex == index ? .on : .off
                if item.state != desired {
                    item.state = desired
                }
            }
        }
    }

    private func closestIndex(to value: CGFloat, in candidates: [CGFloat]) -> Int {
        guard !candidates.isEmpty else { return 0 }
        var best = 0
        var bestDistance = CGFloat.greatestFiniteMagnitude
        for (index, candidate) in candidates.enumerated() {
            let distance = abs(candidate - value)
            if distance < bestDistance {
                bestDistance = distance
                best = index
            }
        }
        return best
    }

    private func closestIndex(to value: TimeInterval, in candidates: [TimeInterval]) -> Int {
        guard !candidates.isEmpty else { return 0 }
        var best = 0
        var bestDistance = Double.greatestFiniteMagnitude
        for (index, candidate) in candidates.enumerated() {
            let distance = abs(candidate - value)
            if distance < bestDistance {
                bestDistance = distance
                best = index
            }
        }
        return best
    }

    // MARK: - 卡片与控件工厂

    private func addSectionHeader(_ title: String, y: CGFloat, to page: NSView) {
        let field = NSTextField(labelWithString: title)
        field.font = .systemFont(ofSize: 12.5, weight: .semibold)
        field.textColor = .secondaryLabelColor
        field.frame = NSRect(x: 40, y: y, width: 460, height: 18)
        page.addSubview(field)
    }

    private func addCard(x: CGFloat = 24, y: CGFloat, width: CGFloat = 492, height: CGFloat,
                         separatorYs: [CGFloat], to page: NSView) -> SettingsCardView {
        let card = SettingsCardView(frame: NSRect(x: x, y: y, width: width, height: height), separatorYs: separatorYs)
        page.addSubview(card)
        return card
    }

    private func addRowLabel(_ text: String, y: CGFloat, width: CGFloat = 180, to card: NSView) {
        let field = NSTextField(labelWithString: text)
        field.font = .systemFont(ofSize: 13, weight: .regular)
        field.textColor = .labelColor
        field.lineBreakMode = .byTruncatingTail
        field.frame = NSRect(x: 16, y: y, width: width, height: 20)
        card.addSubview(field)
    }

    private func addRowSubLabel(_ text: String, y: CGFloat, to card: NSView) {
        let field = NSTextField(labelWithString: text)
        field.font = .systemFont(ofSize: 11, weight: .regular)
        field.textColor = .secondaryLabelColor
        field.lineBreakMode = .byTruncatingTail
        field.frame = NSRect(x: 16, y: y, width: 280, height: 16)
        card.addSubview(field)
    }

    private func addValueLabel(_ text: String = "", y: CGFloat, width: CGFloat = 296, to card: NSView) -> NSTextField {
        let field = NSTextField(labelWithString: text)
        field.font = .systemFont(ofSize: 13, weight: .regular)
        field.textColor = .labelColor
        field.alignment = .right
        field.lineBreakMode = .byTruncatingTail
        field.frame = NSRect(x: 176, y: y, width: width, height: 20)
        card.addSubview(field)
        return field
    }

    private func addWrappingCaption(_ text: String, y: CGFloat, height: CGFloat, to card: NSView) -> NSTextField {
        let field = NSTextField(wrappingLabelWithString: text)
        field.font = .systemFont(ofSize: 11.5, weight: .regular)
        field.textColor = .secondaryLabelColor
        field.frame = NSRect(x: 16, y: y, width: 460, height: height)
        card.addSubview(field)
        return field
    }

    private func makeSwitch(x: CGFloat, y: CGFloat, action: Selector) -> NSSwitch {
        let sw = NSSwitch(frame: NSRect(x: x, y: y, width: 42, height: 24))
        sw.target = self
        sw.action = action
        return sw
    }

    private func makePopUp(x: CGFloat, y: CGFloat, width: CGFloat, titles: [String],
                           accessibilityLabel: String, action: Selector) -> NSPopUpButton {
        let pop = NSPopUpButton(frame: NSRect(x: x, y: y, width: width, height: 28), pullsDown: false)
        pop.bezelStyle = .rounded
        pop.font = .systemFont(ofSize: 13)
        pop.addItems(withTitles: titles)
        pop.target = self
        pop.action = action
        pop.setAccessibilityLabel(accessibilityLabel)
        return pop
    }

    private func makeButton(_ title: String, x: CGFloat, y: CGFloat, width: CGFloat,
                            action: Selector) -> NSButton {
        let button = NSButton(title: title, target: self, action: action)
        button.bezelStyle = .rounded
        button.font = .systemFont(ofSize: 13)
        button.frame = NSRect(x: x, y: y, width: width, height: 30)
        return button
    }

    // MARK: - Page 0：心情与外观

    private func buildMoodAppearancePage(_ t: Strings) -> NSView {
        let page = PetSettingsPageView(frame: pageContainer.bounds)
        addSectionHeader(t.settingsSectionMood, y: 14, to: page)
        let moodCard = addCard(y: 36, height: 156, separatorYs: [44, 88], to: page)

        addRowLabel(t.settingsCurrentMood, y: 12, to: moodCard)
        moodValueLabel = addValueLabel(y: 12, to: moodCard)

        addRowLabel(t.weeklySchedule, y: 56, to: moodCard)
        weeklySwitch = makeSwitch(x: 434, y: 54, action: #selector(weeklySwitchChanged(_:)))
        moodCard.addSubview(weeklySwitch!)

        addRowLabel(t.settingsManualMood, y: 100, to: moodCard)
        addRowSubLabel(t.settingsManualMoodHint, y: 122, to: moodCard)
        let manualMood = makePopUp(x: 306, y: 96, width: 170,
                                   titles: orderedMoods.map { t.moodTitle($0) },
                                   accessibilityLabel: t.settingsManualMood,
                                   action: #selector(manualMoodChanged(_:)))
        moodCard.addSubview(manualMood)
        manualMoodPopUp = manualMood

        addSectionHeader(t.settingsSectionAppearance, y: 212, to: page)
        let appearanceCard = addCard(y: 234, height: 88, separatorYs: [44], to: page)

        addRowLabel(t.settingsCoat, y: 12, to: appearanceCard)
        let coat = makePopUp(x: 306, y: 8, width: 170,
                             titles: CoatTheme.allCases.map { t.coatName($0) },
                             accessibilityLabel: t.settingsCoat,
                             action: #selector(coatChanged(_:)))
        appearanceCard.addSubview(coat)
        coatPopUp = coat

        addRowLabel(t.settingsScale, y: 56, to: appearanceCard)
        let scale = makePopUp(x: 306, y: 52, width: 170,
                              titles: WindowPrefs.scalePresets.map { t.scaleTitle($0) },
                              accessibilityLabel: t.settingsScale,
                              action: #selector(scaleChanged(_:)))
        appearanceCard.addSubview(scale)
        scalePopUp = scale
        return page
    }

    // MARK: - Page 1：自定义图片（嵌入设置窗口）

    private func buildCustomImagesPage(_ info: PageInfo, preservedState: CustomPetImageLibraryState?) -> NSView {
        let page = PetSettingsPageView(frame: pageContainer.bounds)
        let state: CustomPetImageLibraryState
        if let preserved = preservedState {
            state = preserved
        } else {
            let library = delegate?.settingsLoadCustomImageLibrary()
                ?? CustomPetImageLibrary(items: [], assignments: [:])
            state = CustomPetImageLibraryState(library: library)
        }
        let manager = CustomPetImageManagerView(
            state: state,
            onSave: { [weak self] library in
                self?.delegate?.settingsSaveCustomImageLibrary(library) ?? false
            },
            onPersistItems: { [weak self] items in
                self?.delegate?.settingsPersistCustomImageItems(items) ?? false
            },
            onReloadLibrary: { [weak self] in
                self?.delegate?.settingsLoadCustomImageLibrary()
                    ?? CustomPetImageLibrary(items: [], assignments: [:])
            },
            onRestoreBuiltIn: { [weak self] in
                self?.delegate?.settingsUseBuiltInCat()
            },
            onStateChanged: { [weak self] in
                self?.refresh()
            }
        )
        manager.frame = NSRect(x: 24, y: 8, width: 492, height: max(436, pageContainer.bounds.height - 20))
        page.addSubview(manager)
        currentCustomManager = manager
        _ = info
        return page
    }

    // MARK: - Page 2：桌面行为

    private func buildDesktopPage(_ t: Strings) -> NSView {
        let page = PetSettingsPageView(frame: pageContainer.bounds)
        addSectionHeader(t.settingsSectionEdge, y: 14, to: page)
        let edgeCard = addCard(y: 36, height: 132, separatorYs: [44, 88], to: page)

        addRowLabel(t.edgeSitting, y: 12, width: 390, to: edgeCard)
        edgeSittingSwitch = makeSwitch(x: 434, y: 10, action: #selector(edgeSittingSwitchChanged(_:)))
        edgeCard.addSubview(edgeSittingSwitch!)

        addRowLabel(t.edgeClimbing, y: 56, width: 390, to: edgeCard)
        edgeClimbingSwitch = makeSwitch(x: 434, y: 54, action: #selector(edgeClimbingSwitchChanged(_:)))
        edgeCard.addSubview(edgeClimbingSwitch!)

        addRowLabel(t.crawlSpeed, y: 100, to: edgeCard)
        let speed = makePopUp(x: 306, y: 96, width: 170,
                              titles: WindowPrefs.crawlSpeedPresets.map { t.crawlSpeedPresetTitle($0.multiplier) },
                              accessibilityLabel: t.crawlSpeed,
                              action: #selector(crawlSpeedChanged(_:)))
        edgeCard.addSubview(speed)
        crawlSpeedPopUp = speed

        addSectionHeader(t.settingsSectionPresence, y: 188, to: page)
        let presenceCard = addCard(y: 210, height: 76, separatorYs: [], to: page)
        addRowLabel(t.settingsGazeFollow, y: 10, to: presenceCard)
        gazeFollowSwitch = makeSwitch(x: 434, y: 8, action: #selector(gazeFollowSwitchChanged(_:)))
        presenceCard.addSubview(gazeFollowSwitch!)
        _ = addWrappingCaption(t.settingsGazeNote, y: 36, height: 34, to: presenceCard)

        addSectionHeader(t.settingsSectionNap, y: 306, to: page)
        let napCard = addCard(y: 328, height: 88, separatorYs: [44], to: page)

        addRowLabel(t.napEnable, y: 12, to: napCard)
        napSwitch = makeSwitch(x: 434, y: 10, action: #selector(napSwitchChanged(_:)))
        napCard.addSubview(napSwitch!)

        addRowLabel(t.napDelay, y: 56, to: napCard)
        let napDelay = makePopUp(x: 306, y: 52, width: 170,
                                 titles: NapState.thresholdPresets.map {
                                     t.napDelayPresetTitle(seconds: $0, isDefault: abs($0 - NapState.defaultThreshold) < 0.001)
                                 },
                                 accessibilityLabel: t.napDelay,
                                 action: #selector(napDelayChanged(_:)))
        napCard.addSubview(napDelay)
        napDelayPopUp = napDelay
        return page
    }

    // MARK: - Page 3：专注与提醒

    private func buildFocusPage(_ t: Strings) -> NSView {
        let page = PetSettingsPageView(frame: pageContainer.bounds)
        addSectionHeader(t.settingsSectionPomodoro, y: 14, to: page)
        let pomoCard = addCard(y: 36, height: 124, separatorYs: [44], to: page)

        addRowLabel(t.settingsStatus, y: 12, to: pomoCard)
        pomodoroStatusLabel = addValueLabel(y: 12, to: pomoCard)

        let start = makeButton(t.pomodoroStartTitle(focusMinutes: Int(PomodoroState.focusDuration / 60)),
                               x: 16, y: 48, width: 222, action: #selector(pomodoroStartTapped))
        pomoCard.addSubview(start)
        pomodoroStartButton = start
        let pause = makeButton(t.pomodoroToggleTitle(isPaused: false, remaining: "25:00"),
                               x: 16, y: 48, width: 222, action: #selector(pomodoroPauseTapped))
        pomoCard.addSubview(pause)
        pomodoroPauseButton = pause
        let skip = makeButton(t.pomodoroSkipTitle(phase: .focus),
                              x: 246, y: 48, width: 222, action: #selector(pomodoroSkipTapped))
        pomoCard.addSubview(skip)
        pomodoroSkipButton = skip
        let restart = makeButton(t.pomodoroRestartTitle(focusMinutes: Int(PomodoroState.focusDuration / 60)),
                                 x: 16, y: 84, width: 222, action: #selector(pomodoroRestartTapped))
        pomoCard.addSubview(restart)
        pomodoroRestartButton = restart
        let stop = makeButton(t.pomodoroStop, x: 246, y: 84, width: 222,
                              action: #selector(pomodoroStopTapped))
        pomoCard.addSubview(stop)
        pomodoroStopButton = stop

        addSectionHeader(t.settingsSectionSitting, y: 180, to: page)
        let sittingCard = addCard(y: 202, height: 180, separatorYs: [44, 88, 132], to: page)

        addRowLabel(t.settingsStatus, y: 12, to: sittingCard)
        sittingStatusLabel = addValueLabel(y: 12, to: sittingCard)

        addRowLabel(t.sittingReminderEnable, y: 56, to: sittingCard)
        sittingEnabledSwitch = makeSwitch(x: 434, y: 54, action: #selector(sittingEnabledSwitchChanged(_:)))
        sittingCard.addSubview(sittingEnabledSwitch!)

        addRowLabel(t.sittingReminderInterval, y: 100, to: sittingCard)
        let interval = makePopUp(x: 306, y: 96, width: 170,
                                 titles: SittingReminderState.intervalPresets.map {
                                     t.sittingReminderPresetTitle(seconds: $0,
                                         isDefault: abs($0 - SittingReminderState.defaultInterval) < 0.001)
                                 },
                                 accessibilityLabel: t.sittingReminderInterval,
                                 action: #selector(sittingIntervalChanged(_:)))
        sittingCard.addSubview(interval)
        sittingIntervalPopUp = interval

        let snooze = makeButton(t.sittingReminderSnoozeTitle(minutes: Int(SittingReminderState.snoozeDuration / 60)),
                                x: 16, y: 141, width: 142, action: #selector(sittingSnoozeTapped))
        sittingCard.addSubview(snooze)
        sittingSnoozeButton = snooze
        let reset = makeButton(t.sittingReminderReset, x: 166, y: 141, width: 132,
                               action: #selector(sittingResetTapped))
        sittingCard.addSubview(reset)
        sittingResetButton = reset
        let test = makeButton(t.sittingReminderTest, x: 306, y: 141, width: 170,
                              action: #selector(sittingTestTapped))
        sittingCard.addSubview(test)
        sittingTestButton = test
        return page
    }

    // MARK: - Page 4：通知

    private func buildNotificationsPage(_ t: Strings) -> NSView {
        let page = PetSettingsPageView(frame: pageContainer.bounds)
        addSectionHeader(t.settingsSectionSystemNotifications, y: 14, to: page)
        let card = addCard(y: 36, height: 148, separatorYs: [44], to: page)

        addRowLabel(t.settingsSystemNotificationsSwitch, y: 12, width: 390, to: card)
        notificationsSwitch = makeSwitch(x: 434, y: 10, action: #selector(notificationsSwitchChanged(_:)))
        card.addSubview(notificationsSwitch!)

        notificationsStatusLabel = addWrappingCaption("", y: 54, height: 84, to: card)
        return page
    }

    // MARK: - Page 5：通用

    private func buildGeneralPage(_ t: Strings) -> NSView {
        let page = PetSettingsPageView(frame: pageContainer.bounds)
        addSectionHeader(t.settingsSectionLanguage, y: 14, to: page)
        let languageCard = addCard(y: 36, height: 44, separatorYs: [], to: page)

        addRowLabel(t.settingsLanguageLabel, y: 12, to: languageCard)
        let language = makePopUp(x: 306, y: 8, width: 170,
                                 titles: AppLanguage.allCases.map { t.languageOptionTitle($0) },
                                 accessibilityLabel: t.settingsLanguageLabel,
                                 action: #selector(languageChanged(_:)))
        languageCard.addSubview(language)
        languagePopUp = language

        addSectionHeader(t.settingsSectionPosition, y: 100, to: page)
        let positionCard = addCard(y: 122, height: 44, separatorYs: [], to: page)
        addRowLabel(t.settingsResetPositionLabel, y: 12, to: positionCard)
        let reset = makeButton(t.resetPosition, x: 306, y: 7, width: 170,
                               action: #selector(resetPositionTapped))
        positionCard.addSubview(reset)

        addSectionHeader(t.settingsSectionAbout, y: 186, to: page)
        let aboutCard = addCard(y: 208, height: 116, separatorYs: [44], to: page)
        addRowLabel(t.settingsVersion, y: 12, to: aboutCard)
        versionLabel = addValueLabel(y: 12, to: aboutCard)
        _ = addWrappingCaption(t.settingsPrivacyNote, y: 52, height: 60, to: aboutCard)
        return page
    }

    // MARK: - 控件动作

    @objc private func weeklySwitchChanged(_ sender: NSSwitch) {
        delegate?.settingsSetWeeklySchedule(sender.state == .on)
        refresh()
    }

    @objc private func manualMoodChanged(_ sender: NSPopUpButton) {
        let index = sender.indexOfSelectedItem
        guard index >= 0, index < orderedMoods.count else { return }
        delegate?.settingsSetMood(orderedMoods[index])
        refresh()
    }

    @objc private func coatChanged(_ sender: NSPopUpButton) {
        let index = sender.indexOfSelectedItem
        guard index >= 0, index < CoatTheme.allCases.count else { return }
        delegate?.settingsSetCoat(CoatTheme.allCases[index])
        // 切换毛色会清空自定义图库，让嵌入页同步磁盘状态
        currentCustomManager?.reloadFromDisk(clearStatus: true)
        refresh()
    }

    @objc private func scaleChanged(_ sender: NSPopUpButton) {
        let index = sender.indexOfSelectedItem
        guard index >= 0, index < WindowPrefs.scalePresets.count else { return }
        delegate?.settingsSetScale(WindowPrefs.scalePresets[index])
        refresh()
    }

    @objc private func edgeSittingSwitchChanged(_ sender: NSSwitch) {
        delegate?.settingsSetEdgeSitting(sender.state == .on)
        refresh()
    }

    @objc private func edgeClimbingSwitchChanged(_ sender: NSSwitch) {
        delegate?.settingsSetEdgeClimbing(sender.state == .on)
        refresh()
    }

    @objc private func gazeFollowSwitchChanged(_ sender: NSSwitch) {
        WindowPrefs.saveGazeFollow(sender.state == .on)
        refresh()
    }

    @objc private func crawlSpeedChanged(_ sender: NSPopUpButton) {
        let index = sender.indexOfSelectedItem
        guard index >= 0, index < WindowPrefs.crawlSpeedPresets.count else { return }
        delegate?.settingsSetCrawlSpeed(WindowPrefs.crawlSpeedPresets[index].multiplier)
        refresh()
    }

    @objc private func napSwitchChanged(_ sender: NSSwitch) {
        delegate?.settingsSetNapEnabled(sender.state == .on)
        refresh()
    }

    @objc private func napDelayChanged(_ sender: NSPopUpButton) {
        let index = sender.indexOfSelectedItem
        guard index >= 0, index < NapState.thresholdPresets.count else { return }
        delegate?.settingsSetNapThreshold(NapState.thresholdPresets[index])
        refresh()
    }

    @objc private func pomodoroStartTapped() {
        delegate?.settingsPomodoroStart()
        refresh()
    }

    @objc private func pomodoroPauseTapped() {
        delegate?.settingsPomodoroTogglePause()
        refresh()
    }

    @objc private func pomodoroSkipTapped() {
        delegate?.settingsPomodoroSkip()
        refresh()
    }

    @objc private func pomodoroRestartTapped() {
        delegate?.settingsPomodoroRestart()
        refresh()
    }

    @objc private func pomodoroStopTapped() {
        delegate?.settingsPomodoroStop()
        refresh()
    }

    @objc private func sittingEnabledSwitchChanged(_ sender: NSSwitch) {
        delegate?.settingsSetSittingEnabled(sender.state == .on)
        refresh()
    }

    @objc private func sittingIntervalChanged(_ sender: NSPopUpButton) {
        let index = sender.indexOfSelectedItem
        guard index >= 0, index < SittingReminderState.intervalPresets.count else { return }
        delegate?.settingsSetSittingInterval(SittingReminderState.intervalPresets[index])
        refresh()
    }

    @objc private func sittingSnoozeTapped() {
        delegate?.settingsSittingSnooze()
        refresh()
    }

    @objc private func sittingResetTapped() {
        delegate?.settingsSittingReset()
        refresh()
    }

    @objc private func sittingTestTapped() {
        delegate?.settingsSittingTest()
        refresh()
    }

    @objc private func notificationsSwitchChanged(_ sender: NSSwitch) {
        delegate?.settingsSetSystemNotificationsEnabled(sender.state == .on)
        refresh()
    }

    @objc private func languageChanged(_ sender: NSPopUpButton) {
        let index = sender.indexOfSelectedItem
        guard index >= 0, index < AppLanguage.allCases.count else { return }
        delegate?.settingsSetLanguage(AppLanguage.allCases[index])
        rebuildSidebarAndPages()
    }

    @objc private func resetPositionTapped() {
        delegate?.settingsResetPosition()
        refresh()
    }
}
