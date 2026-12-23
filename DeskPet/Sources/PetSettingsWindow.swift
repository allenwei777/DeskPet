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
}

/// 设置窗口向 PetView 读写状态与执行操作；菜单和设置窗口共用同一套 PetView 逻辑
protocol PetSettingsDelegate: AnyObject {
    func settingsSnapshot() -> PetSettingsSnapshot
    func settingsSetWeeklySchedule(_ enabled: Bool)
    func settingsSetMood(_ mood: Mood)
    func settingsSetCoat(_ coat: CoatTheme)
    func settingsOpenCustomImages()
    func settingsUseBuiltInCat()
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
}

/// 顶部为原点的设置页容器
final class PetSettingsPageView: NSView {
    override var isFlipped: Bool { true }
}

/// 原生 AppKit 设置窗口：顶部四个 Tab，统一管理所有低频设置与工具
final class PetSettingsWindowController: NSObject, NSWindowDelegate {
    private weak var delegate: PetSettingsDelegate?
    private let window: NSWindow
    private var tabControl: NSSegmentedControl!
    private let pageContainer = PetSettingsPageView(frame: NSRect(x: 0, y: 0, width: 640, height: 464))
    private var pages: [NSView] = []
    private var selectedIndex = 0
    private var refreshTimer: Timer?
    private var didPositionWindow = false

    private var moodValueLabel: NSTextField?
    private var weeklyCheckbox: NSButton?
    private var moodSegmented: NSSegmentedControl?
    private var coatPopUp: NSPopUpButton?
    private var customImagesButton: NSButton?
    private var builtInCatButton: NSButton?
    private var scalePopUp: NSPopUpButton?
    private var edgeSittingCheckbox: NSButton?
    private var edgeClimbingCheckbox: NSButton?
    private var crawlSpeedPopUp: NSPopUpButton?
    private var napEnabledCheckbox: NSButton?
    private var napDelayPopUp: NSPopUpButton?
    private var pomodoroStatusLabel: NSTextField?
    private var pomodoroStartButton: NSButton?
    private var pomodoroPauseButton: NSButton?
    private var pomodoroSkipButton: NSButton?
    private var pomodoroRestartButton: NSButton?
    private var pomodoroStopButton: NSButton?
    private var sittingStatusLabel: NSTextField?
    private var sittingEnabledCheckbox: NSButton?
    private var sittingIntervalPopUp: NSPopUpButton?
    private var sittingSnoozeButton: NSButton?
    private var sittingResetButton: NSButton?
    private var sittingTestButton: NSButton?
    private var languagePopUp: NSPopUpButton?
    private var versionLabel: NSTextField?

    private let orderedMoods: [Mood] = Array(Mood.allCases.reversed())

    init(delegate: PetSettingsDelegate) {
        self.delegate = delegate
        self.window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 640, height: 520),
                               styleMask: [.titled, .closable, .miniaturizable],
                               backing: .buffered,
                               defer: false)
        super.init()
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.tabbingMode = .disallowed
        buildShell()
        rebuildPages()
    }

    deinit {
        refreshTimer?.invalidate()
    }

    private func buildShell() {
        let content = NSView(frame: NSRect(x: 0, y: 0, width: 640, height: 520))
        content.autoresizingMask = [.width, .height]
        window.contentView = content

        let tab = NSSegmentedControl(labels: tabTitles(Strings.current),
                                     trackingMode: .selectOne,
                                     target: self,
                                     action: #selector(tabChanged(_:)))
        tab.frame = NSRect(x: 20, y: 478, width: 600, height: 30)
        tab.selectedSegment = 0
        tab.segmentStyle = .automatic
        tab.font = .systemFont(ofSize: 13, weight: .medium)
        content.addSubview(tab)
        tabControl = tab

        pageContainer.frame = NSRect(x: 0, y: 0, width: 640, height: 464)
        pageContainer.autoresizingMask = [.width, .height]
        content.addSubview(pageContainer)
    }

    private func tabTitles(_ t: Strings) -> [String] {
        [t.settingsTabMoodAppearance, t.settingsTabDesktop, t.settingsTabFocus, t.settingsTabGeneral]
    }

    // MARK: - 窗口显示与刷新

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
    }

    func refresh() {
        guard let snapshot = delegate?.settingsSnapshot() else { return }
        let t = Strings.current

        moodValueLabel?.stringValue = t.settingsMoodValue(snapshot.mood,
                                                          value: snapshot.moodValue,
                                                          auto: snapshot.weeklyAutoEnabled)
        weeklyCheckbox?.state = snapshot.weeklyAutoEnabled ? .on : .off
        moodSegmented?.isEnabled = !snapshot.weeklyAutoEnabled
        if let index = orderedMoods.firstIndex(of: snapshot.mood) {
            moodSegmented?.selectedSegment = index
        }
        if let index = CoatTheme.allCases.firstIndex(of: snapshot.coat) {
            coatPopUp?.selectItem(at: index)
        }
        builtInCatButton?.isEnabled = snapshot.hasCustomImages

        let scales = WindowPrefs.scalePresets
        scalePopUp?.selectItem(at: closestIndex(to: snapshot.scale, in: scales))

        edgeSittingCheckbox?.state = snapshot.edgeSittingEnabled ? .on : .off
        edgeClimbingCheckbox?.state = snapshot.edgeClimbingEnabled ? .on : .off
        let speeds = WindowPrefs.crawlSpeedPresets.map { $0.multiplier }
        crawlSpeedPopUp?.selectItem(at: closestIndex(to: snapshot.crawlSpeedMultiplier, in: speeds))

        napEnabledCheckbox?.state = snapshot.napEnabled ? .on : .off
        let napPresets = NapState.thresholdPresets
        napDelayPopUp?.selectItem(at: closestIndex(to: snapshot.napThreshold, in: napPresets))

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
        sittingEnabledCheckbox?.state = snapshot.sittingEnabled ? .on : .off
        let sittingPresets = SittingReminderState.intervalPresets
        sittingIntervalPopUp?.selectItem(at: closestIndex(to: snapshot.sittingInterval, in: sittingPresets))
        sittingSnoozeButton?.isEnabled = snapshot.sittingEnabled
        sittingResetButton?.isEnabled = snapshot.sittingEnabled
        sittingTestButton?.isEnabled = snapshot.sittingEnabled

        if let index = AppLanguage.allCases.firstIndex(of: snapshot.languageSetting) {
            languagePopUp?.selectItem(at: index)
        }
        versionLabel?.stringValue = snapshot.appVersion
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

    private func rebuildPages() {
        pageContainer.subviews.forEach { $0.removeFromSuperview() }
        pages.removeAll()
        moodValueLabel = nil
        weeklyCheckbox = nil
        moodSegmented = nil
        coatPopUp = nil
        customImagesButton = nil
        builtInCatButton = nil
        scalePopUp = nil
        edgeSittingCheckbox = nil
        edgeClimbingCheckbox = nil
        crawlSpeedPopUp = nil
        napEnabledCheckbox = nil
        napDelayPopUp = nil
        pomodoroStatusLabel = nil
        pomodoroStartButton = nil
        pomodoroPauseButton = nil
        pomodoroSkipButton = nil
        pomodoroRestartButton = nil
        pomodoroStopButton = nil
        sittingStatusLabel = nil
        sittingEnabledCheckbox = nil
        sittingIntervalPopUp = nil
        sittingSnoozeButton = nil
        sittingResetButton = nil
        sittingTestButton = nil
        languagePopUp = nil
        versionLabel = nil

        let t = Strings.current
        window.title = t.settingsWindowTitle
        let titles = tabTitles(t)
        for (index, title) in titles.enumerated() where index < tabControl.segmentCount {
            tabControl.setLabel(title, forSegment: index)
        }
        tabControl.selectedSegment = selectedIndex

        let builders: [() -> NSView] = [
            { self.buildMoodAppearancePage(t) },
            { self.buildDesktopPage(t) },
            { self.buildFocusPage(t) },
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
        refresh()
    }

    private func showPage(_ index: Int) {
        guard index >= 0, index < pages.count else { return }
        selectedIndex = index
        for (i, page) in pages.enumerated() {
            page.isHidden = i != index
        }
    }

    @objc private func tabChanged(_ sender: NSSegmentedControl) {
        showPage(sender.selectedSegment)
        refresh()
    }

    // MARK: - 控件工厂

    private func makeLabel(_ text: String, font: NSFont, color: NSColor,
                           frame: NSRect) -> NSTextField {
        let field = NSTextField(labelWithString: text)
        field.font = font
        field.textColor = color
        field.lineBreakMode = .byTruncatingTail
        field.frame = frame
        return field
    }

    private func addSection(_ text: String, y: CGFloat, to page: NSView) {
        let field = makeLabel(text, font: .systemFont(ofSize: 14, weight: .semibold),
                              color: .labelColor, frame: NSRect(x: 28, y: y, width: 584, height: 20))
        field.setAccessibilityRole(.staticText)
        page.addSubview(field)
    }

    private func addRowLabel(_ text: String, y: CGFloat, to page: NSView) {
        page.addSubview(makeLabel(text, font: .systemFont(ofSize: 13, weight: .regular),
                                  color: .labelColor, frame: NSRect(x: 28, y: y, width: 180, height: 20)))
    }

    private func addHint(_ text: String, x: CGFloat = 28, y: CGFloat, width: CGFloat = 584,
                         height: CGFloat = 34, to page: NSView) {
        let field = NSTextField(wrappingLabelWithString: text)
        field.font = .systemFont(ofSize: 11.5, weight: .regular)
        field.textColor = .secondaryLabelColor
        field.frame = NSRect(x: x, y: y, width: width, height: height)
        page.addSubview(field)
    }

    private func addDivider(y: CGFloat, to page: NSView) {
        let box = NSBox(frame: NSRect(x: 28, y: y, width: 584, height: 1))
        box.boxType = .separator
        page.addSubview(box)
    }

    private func makeCheckbox(_ title: String, y: CGFloat, action: Selector) -> NSButton {
        let button = NSButton(checkboxWithTitle: title, target: self, action: action)
        button.font = .systemFont(ofSize: 13, weight: .regular)
        button.frame = NSRect(x: 24, y: y, width: 584, height: 24)
        return button
    }

    private func makeButton(_ title: String, x: CGFloat, y: CGFloat, width: CGFloat,
                            action: Selector) -> NSButton {
        let button = NSButton(title: title, target: self, action: action)
        button.bezelStyle = .rounded
        button.font = .systemFont(ofSize: 13)
        button.frame = NSRect(x: x, y: y, width: width, height: 30)
        return button
    }

    private func makePopUp(x: CGFloat, y: CGFloat, width: CGFloat, titles: [String],
                           accessibilityLabel: String, action: Selector) -> NSPopUpButton {
        let pop = NSPopUpButton(frame: NSRect(x: x, y: y, width: width, height: 28), pullsDown: false)
        pop.font = .systemFont(ofSize: 13)
        pop.addItems(withTitles: titles)
        pop.target = self
        pop.action = action
        pop.setAccessibilityLabel(accessibilityLabel)
        return pop
    }

    // MARK: - Page 0：心情与外观

    private func buildMoodAppearancePage(_ t: Strings) -> NSView {
        let page = PetSettingsPageView(frame: pageContainer.bounds)
        addSection(t.settingsSectionMood, y: 20, to: page)

        addRowLabel(t.settingsCurrentMood, y: 52, to: page)
        let moodValue = makeLabel("", font: .systemFont(ofSize: 13, weight: .medium),
                                  color: .labelColor, frame: NSRect(x: 220, y: 51, width: 390, height: 20))
        page.addSubview(moodValue)
        moodValueLabel = moodValue

        let weekly = makeCheckbox(t.weeklySchedule, y: 84, action: #selector(weeklyToggled(_:)))
        page.addSubview(weekly)
        weeklyCheckbox = weekly

        addRowLabel(t.settingsManualMood, y: 122, to: page)
        let moodSeg = NSSegmentedControl(labels: orderedMoods.map { t.moodTitle($0) },
                                         trackingMode: .selectOne,
                                         target: self,
                                         action: #selector(moodChanged(_:)))
        moodSeg.frame = NSRect(x: 220, y: 116, width: 390, height: 28)
        moodSeg.segmentStyle = .automatic
        moodSeg.font = .systemFont(ofSize: 12, weight: .regular)
        moodSeg.setAccessibilityLabel(t.settingsManualMood)
        page.addSubview(moodSeg)
        moodSegmented = moodSeg
        addHint(t.settingsManualMoodHint, x: 220, y: 148, width: 390, height: 18, to: page)

        addDivider(y: 180, to: page)
        addSection(t.settingsSectionAppearance, y: 196, to: page)

        addRowLabel(t.settingsCoat, y: 228, to: page)
        let coatPop = makePopUp(x: 220, y: 222, width: 220,
                                titles: CoatTheme.allCases.map { t.coatName($0) },
                                accessibilityLabel: t.settingsCoat,
                                action: #selector(coatChanged(_:)))
        page.addSubview(coatPop)
        coatPopUp = coatPop

        addRowLabel(t.settingsCustomImages, y: 266, to: page)
        let choose = makeButton(t.chooseCustomImage, x: 220, y: 260, width: 130,
                                action: #selector(customImagesTapped))
        page.addSubview(choose)
        customImagesButton = choose
        let builtIn = makeButton(t.useBuiltInCat, x: 360, y: 260, width: 180,
                                 action: #selector(useBuiltInCatTapped))
        page.addSubview(builtIn)
        builtInCatButton = builtIn
        addHint(t.settingsCustomImagesNote, x: 220, y: 294, width: 390, height: 18, to: page)

        addRowLabel(t.settingsScale, y: 330, to: page)
        let scalePop = makePopUp(x: 220, y: 322, width: 220,
                                 titles: WindowPrefs.scalePresets.map { t.scaleTitle($0) },
                                 accessibilityLabel: t.settingsScale,
                                 action: #selector(scaleChanged(_:)))
        page.addSubview(scalePop)
        scalePopUp = scalePop
        return page
    }

    // MARK: - Page 1：桌面行为

    private func buildDesktopPage(_ t: Strings) -> NSView {
        let page = PetSettingsPageView(frame: pageContainer.bounds)
        addSection(t.settingsSectionEdge, y: 20, to: page)

        let edge = makeCheckbox(t.edgeSitting, y: 54, action: #selector(edgeSittingToggled(_:)))
        page.addSubview(edge)
        edgeSittingCheckbox = edge

        let climb = makeCheckbox(t.edgeClimbing, y: 88, action: #selector(edgeClimbingToggled(_:)))
        page.addSubview(climb)
        edgeClimbingCheckbox = climb

        addRowLabel(t.crawlSpeed, y: 128, to: page)
        let speedPop = makePopUp(x: 220, y: 122, width: 220,
                                 titles: WindowPrefs.crawlSpeedPresets.map { t.crawlSpeedPresetTitle($0.multiplier) },
                                 accessibilityLabel: t.crawlSpeed,
                                 action: #selector(crawlSpeedChanged(_:)))
        page.addSubview(speedPop)
        crawlSpeedPopUp = speedPop
        addHint(t.settingsEdgeNote, y: 162, width: 584, height: 34, to: page)

        addDivider(y: 208, to: page)
        addSection(t.settingsSectionNap, y: 224, to: page)

        let napToggle = makeCheckbox(t.napEnable, y: 256, action: #selector(napToggled(_:)))
        page.addSubview(napToggle)
        napEnabledCheckbox = napToggle

        addRowLabel(t.napDelay, y: 296, to: page)
        let napPop = makePopUp(x: 220, y: 290, width: 220,
                               titles: NapState.thresholdPresets.map {
                                   t.napDelayPresetTitle(seconds: $0, isDefault: abs($0 - NapState.defaultThreshold) < 0.001)
                               },
                               accessibilityLabel: t.napDelay,
                               action: #selector(napDelayChanged(_:)))
        page.addSubview(napPop)
        napDelayPopUp = napPop
        addHint(t.settingsNapNote, y: 330, width: 584, height: 34, to: page)
        return page
    }

    // MARK: - Page 2：专注与提醒

    private func buildFocusPage(_ t: Strings) -> NSView {
        let page = PetSettingsPageView(frame: pageContainer.bounds)
        addSection(t.settingsSectionPomodoro, y: 20, to: page)

        addRowLabel(t.settingsStatus, y: 52, to: page)
        let status = makeLabel("", font: .systemFont(ofSize: 13, weight: .medium),
                               color: .labelColor, frame: NSRect(x: 220, y: 51, width: 390, height: 20))
        page.addSubview(status)
        pomodoroStatusLabel = status

        let start = makeButton(t.pomodoroStartTitle(focusMinutes: Int(PomodoroState.focusDuration / 60)),
                               x: 220, y: 88, width: 190, action: #selector(pomodoroStartTapped))
        page.addSubview(start)
        pomodoroStartButton = start
        let pause = makeButton(t.pomodoroToggleTitle(isPaused: false, remaining: "25:00"),
                               x: 220, y: 88, width: 190, action: #selector(pomodoroPauseTapped))
        page.addSubview(pause)
        pomodoroPauseButton = pause
        let skip = makeButton(t.pomodoroSkipTitle(phase: .focus),
                              x: 418, y: 88, width: 180, action: #selector(pomodoroSkipTapped))
        page.addSubview(skip)
        pomodoroSkipButton = skip
        let restart = makeButton(t.pomodoroRestartTitle(focusMinutes: Int(PomodoroState.focusDuration / 60)),
                                 x: 220, y: 128, width: 190, action: #selector(pomodoroRestartTapped))
        page.addSubview(restart)
        pomodoroRestartButton = restart
        let stop = makeButton(t.pomodoroStop, x: 418, y: 128, width: 180,
                              action: #selector(pomodoroStopTapped))
        page.addSubview(stop)
        pomodoroStopButton = stop
        addHint(t.settingsPomodoroNote, y: 174, width: 584, height: 34, to: page)

        addDivider(y: 216, to: page)
        addSection(t.settingsSectionSitting, y: 232, to: page)

        addRowLabel(t.settingsStatus, y: 264, to: page)
        let sittingStatus = makeLabel("", font: .systemFont(ofSize: 13, weight: .medium),
                                      color: .labelColor, frame: NSRect(x: 220, y: 263, width: 390, height: 20))
        page.addSubview(sittingStatus)
        sittingStatusLabel = sittingStatus

        let sittingToggle = makeCheckbox(t.sittingReminderEnable, y: 296, action: #selector(sittingEnabledToggled(_:)))
        page.addSubview(sittingToggle)
        sittingEnabledCheckbox = sittingToggle

        addRowLabel(t.sittingReminderInterval, y: 336, to: page)
        let intervalPop = makePopUp(x: 220, y: 330, width: 220,
                                    titles: SittingReminderState.intervalPresets.map {
                                        t.sittingReminderPresetTitle(seconds: $0,
                                            isDefault: abs($0 - SittingReminderState.defaultInterval) < 0.001)
                                    },
                                    accessibilityLabel: t.sittingReminderInterval,
                                    action: #selector(sittingIntervalChanged(_:)))
        page.addSubview(intervalPop)
        sittingIntervalPopUp = intervalPop

        let snooze = makeButton(t.sittingReminderSnoozeTitle(minutes: Int(SittingReminderState.snoozeDuration / 60)),
                                x: 220, y: 374, width: 112, action: #selector(sittingSnoozeTapped))
        page.addSubview(snooze)
        sittingSnoozeButton = snooze
        let reset = makeButton(t.sittingReminderReset, x: 340, y: 374, width: 100,
                               action: #selector(sittingResetTapped))
        page.addSubview(reset)
        sittingResetButton = reset
        let test = makeButton(t.sittingReminderTest, x: 448, y: 374, width: 160,
                              action: #selector(sittingTestTapped))
        page.addSubview(test)
        sittingTestButton = test
        addHint(t.settingsSittingNote, y: 416, width: 584, height: 34, to: page)
        return page
    }

    // MARK: - Page 3：通用

    private func buildGeneralPage(_ t: Strings) -> NSView {
        let page = PetSettingsPageView(frame: pageContainer.bounds)
        addSection(t.settingsSectionLanguage, y: 20, to: page)

        addRowLabel(t.settingsLanguageLabel, y: 52, to: page)
        let languagePop = makePopUp(x: 220, y: 46, width: 240,
                                    titles: AppLanguage.allCases.map { t.languageOptionTitle($0) },
                                    accessibilityLabel: t.settingsLanguageLabel,
                                    action: #selector(languageChanged(_:)))
        page.addSubview(languagePop)
        languagePopUp = languagePop

        addDivider(y: 96, to: page)
        addSection(t.settingsSectionPosition, y: 112, to: page)
        addRowLabel(t.settingsResetPositionLabel, y: 146, to: page)
        let resetButton = makeButton(t.resetPosition, x: 220, y: 140, width: 190,
                                     action: #selector(resetPositionTapped))
        page.addSubview(resetButton)
        addHint(t.settingsResetPositionNote, y: 180, width: 584, height: 18, to: page)

        addDivider(y: 218, to: page)
        addSection(t.settingsSectionAbout, y: 234, to: page)
        addRowLabel(t.settingsVersion, y: 266, to: page)
        let version = makeLabel("", font: .systemFont(ofSize: 13, weight: .regular),
                                color: .labelColor, frame: NSRect(x: 220, y: 265, width: 390, height: 20))
        page.addSubview(version)
        versionLabel = version
        addHint(t.settingsPrivacyNote, y: 306, width: 584, height: 64, to: page)
        return page
    }

    // MARK: - 控件动作

    @objc private func weeklyToggled(_ sender: NSButton) {
        delegate?.settingsSetWeeklySchedule(sender.state == .on)
        refresh()
    }

    @objc private func moodChanged(_ sender: NSSegmentedControl) {
        let index = sender.selectedSegment
        guard index >= 0, index < orderedMoods.count else { return }
        delegate?.settingsSetMood(orderedMoods[index])
        refresh()
    }

    @objc private func coatChanged(_ sender: NSPopUpButton) {
        let index = sender.indexOfSelectedItem
        guard index >= 0, index < CoatTheme.allCases.count else { return }
        delegate?.settingsSetCoat(CoatTheme.allCases[index])
        refresh()
    }

    @objc private func customImagesTapped() {
        delegate?.settingsOpenCustomImages()
        refresh()
    }

    @objc private func useBuiltInCatTapped() {
        delegate?.settingsUseBuiltInCat()
        refresh()
    }

    @objc private func scaleChanged(_ sender: NSPopUpButton) {
        let index = sender.indexOfSelectedItem
        guard index >= 0, index < WindowPrefs.scalePresets.count else { return }
        delegate?.settingsSetScale(WindowPrefs.scalePresets[index])
        refresh()
    }

    @objc private func edgeSittingToggled(_ sender: NSButton) {
        delegate?.settingsSetEdgeSitting(sender.state == .on)
        refresh()
    }

    @objc private func edgeClimbingToggled(_ sender: NSButton) {
        delegate?.settingsSetEdgeClimbing(sender.state == .on)
        refresh()
    }

    @objc private func crawlSpeedChanged(_ sender: NSPopUpButton) {
        let index = sender.indexOfSelectedItem
        guard index >= 0, index < WindowPrefs.crawlSpeedPresets.count else { return }
        delegate?.settingsSetCrawlSpeed(WindowPrefs.crawlSpeedPresets[index].multiplier)
        refresh()
    }

    @objc private func napToggled(_ sender: NSButton) {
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

    @objc private func sittingEnabledToggled(_ sender: NSButton) {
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

    @objc private func languageChanged(_ sender: NSPopUpButton) {
        let index = sender.indexOfSelectedItem
        guard index >= 0, index < AppLanguage.allCases.count else { return }
        delegate?.settingsSetLanguage(AppLanguage.allCases[index])
        rebuildPages()
    }

    @objc private func resetPositionTapped() {
        delegate?.settingsResetPosition()
        refresh()
    }
}
