import AppKit

final class PetView: NSView {
    // MARK: - 动画状态
    private var timer: Timer?
    private var frameInterval: TimeInterval = AnimationCadence.activeInterval
    private var moodTickAccumulator: CGFloat = 0
    private var crawlSaveAccumulator: CGFloat = 0
    private var time: CGFloat = 0
    private var blink: CGFloat = 0            // 0 = 睁眼，1 = 闭眼
    private var blinking = false
    private var blinkTimer: Timer?
    private var jumpY: CGFloat = 0
    private var jumpVel: CGFloat = 0
    private var jumping = false
    private var settleRemaining: CGFloat = 0
    private var bubbleText = ""
    private var reduceMotionObserver: NSObjectProtocol?
    /// 系统「减弱动态效果」开启时，保留位移/气泡/贴边蠕动，关闭跳跃、呼吸、伸缩形变、转角补间与装饰浮动
    private(set) var reduceMotionEnabled = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    private var bubbleAlpha: CGFloat = 0

    // MARK: - 低权限生命感反馈（眼神跟随 / 摸摸头 / 拖动 / 番茄钟蓄力）
    private var gaze = GazeDirection.zero
    private var gazeTarget = GazeDirection.zero
    private var gazePollAccumulator: CGFloat = 0
    private var patWiggleRemaining: CGFloat = 0
    private var focusAnticipationRemaining: CGFloat = 0
    private var dragLift: CGFloat = 0

    // MARK: - 情绪
    private let moodStore = MoodStore.shared

    /// 当前界面语言对应的全部文案
    private var text: Strings { Strings.current }

    // MARK: - 番茄钟
    private var pomodoro = PomodoroState()
    private var lastPomodoroDate = Date()
    /// 阶段完成时的短暂快乐表情，不修改 MoodStore 的情绪值，也不影响每日自动情绪
    private var celebrationRemaining: CGFloat = 0
    private var celebrationMood: Mood?

    private var displayedMood: Mood {
        celebrationRemaining > 0 ? (celebrationMood ?? moodStore.mood) : moodStore.mood
    }

    // MARK: - 久坐提醒
    private var sittingReminder = SittingReminderState(
        isEnabled: WindowPrefs.loadSittingReminderEnabled(),
        interval: WindowPrefs.loadSittingReminderInterval()
    )
    private var lastSittingReminderDate = Date()

    // MARK: - 空闲打盹（默认关闭，右键菜单主动开启）
    private var nap = NapState(isEnabled: NapPrefs.loadEnabled(), threshold: NapPrefs.loadThreshold())
    private var lastNapDate = Date()

    // MARK: - 大小（1.0 = 标准 200×200 设计尺寸）
    var scale: CGFloat = 1.0

    // MARK: - 毛色主题（默认奶油；右键「外观 → 毛色」切换）
    var coatTheme: CoatTheme = AppearancePrefs.loadCoat() {
        didSet { needsDisplay = true }
    }

    // MARK: - 自定义宠物图片（可选；按情绪分别保存；仅读取用户主动选择的本地图片）
    var customPetImages: [Mood: NSImage] = [:] {
        didSet { needsDisplay = true }
    }
    /// 各情绪当前分配的 GIF/APNG 动图（静态图不在其中）
    var customPetAnimations: [Mood: CustomPetAnimation] = [:] {
        didSet { needsDisplay = true }
    }

    /// 当前停靠的屏幕边缘；nil 表示自由悬浮
    var seatEdge: SeatEdge? {
        didSet { needsDisplay = true }
    }

    // MARK: - 沿边缘蠕动（攀爬）
    /// 是否正在沿边缘蠕动攀爬
    private var crawling = false
    /// 蠕动相位（弧度），驱动伸缩变形和前进速度
    var crawlPhase: CGFloat = 0
    /// 连续蠕动坐标：NSWindow 会把 frame 原点取整，单独维护小数累计避免每帧“原地踏步”
    private var crawlOrigin: NSPoint = .zero
    /// 当前绘制角度（弧度），绕屏顺时针时在每个角平滑转 90°
    private var crawlAngle: CGFloat = 0
    private var crawlTurnFromAngle: CGFloat = 0
    private var crawlTurnProgress: CGFloat = 1
    private let crawlTurnDuration: CGFloat = 0.24
    /// 蠕动速度倍率（默认 1×），可在右键「蠕动速度」子菜单调整
    private var crawlSpeedMultiplier: CGFloat = WindowPrefs.loadCrawlSpeedMultiplier()


    // MARK: - 拖拽状态
    private var dragStartMouse = NSPoint.zero
    private var dragStartOrigin = NSPoint.zero
    private var dragging = false
    private var mouseIsDown = false
    /// 右键菜单展开期间临时暂停蠕动，菜单关闭后恢复原来的蠕动状态
    private var contextMenuOpen = false
    /// 统一管理低频设置的窗口（按需创建、可重复打开）
    private var settingsController: PetSettingsWindowController?
    /// 系统通知授权状态（仅在用户主动开启时请求）
    private var notificationRequestPending = false
    private var notificationDenied = false
    private var notificationRequestID = UUID()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        let savedAssets = CustomPetImageStore.loadSavedAssets()
        customPetImages = savedAssets.images
        customPetAnimations = savedAssets.animations
        moodStore.onMoodChange = { [weak self] _, newMood in
            guard let self else { return }
            let strings = Strings.current
            self.showBubble(strings.moodBubbles(newMood).randomElement() ?? strings.meow)
            self.notifyAccessibilityStateChanged()
        }
        reduceMotionObserver = NotificationCenter.default.addObserver(
            forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.refreshReduceMotion()
        }
        startAnimation()
        scheduleBlink()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        if let observer = reduceMotionObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    /// 系统 Reduce Motion 变化时立即收尾装饰动画；关闭时恢复自然动画
    private func refreshReduceMotion() {
        let newValue = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        guard newValue != reduceMotionEnabled else { return }
        reduceMotionEnabled = newValue
        if reduceMotionEnabled {
            jumping = false
            jumpY = 0
            jumpVel = 0
            settleRemaining = 0
            if crawling, let edge = seatEdge {
                crawlAngle = baseCrawlAngle(for: edge)
                crawlTurnProgress = 1
            }
        }
        needsDisplay = true
        updateAnimationCadence()
    }

    /// 启动一次装饰性跳跃；Reduce Motion 开启时不启动
    private func startDecorativeJump(velocity: CGFloat) {
        guard !jumping,
              let velocity = MotionPolicy.hopVelocity(reduceMotion: reduceMotionEnabled, base: velocity) else {
            return
        }
        jumping = true
        jumpVel = velocity
    }

    // MARK: - VoiceOver 辅助功能

    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { .button }
    override func accessibilityLabel() -> String? { text.petAccessibilityLabel }
    override func accessibilityRoleDescription() -> String? { text.petAccessibilityRoleDescription }
    override func accessibilityHelp() -> String? { text.petAccessibilityHelp }

    override func accessibilityValue() -> Any? {
        text.petAccessibilityValue(mood: displayedMood,
                                   coat: coatTheme,
                                   isResting: nap.isResting,
                                   hasCustomImage: customPetImages[displayedMood] != nil)
    }

    override func accessibilityPerformPress() -> Bool {
        react()
        return true
    }

    /// 毛色、打盹或心情变化时通知 VoiceOver 重新朗读状态值
    private func notifyAccessibilityStateChanged() {
        NSAccessibility.post(element: self, notification: .valueChanged)
    }

    // MARK: - 动画循环

    private func startAnimation() {
        frameInterval = AnimationCadence.activeInterval
        scheduleTimer(interval: frameInterval)
    }

    private func scheduleTimer(interval: TimeInterval) {
        let t = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private var needsSmoothAnimation: Bool {
        if jumping || blinking || abs(blink - (blinking ? 1 : 0)) > 0.01
            || settleRemaining > 0 || bubbleAlpha > 0 || celebrationRemaining > 0 {
            return true
        }
        if crawling && !mouseIsDown && !contextMenuOpen && !nap.isResting {
            return true
        }
        if gaze.isActive || gazeTarget.isActive || patWiggleRemaining > 0
            || focusAnticipationRemaining > 0 || dragLift > 0.01 || dragging {
            return true
        }
        if customPetAnimations[displayedMood] != nil && !reduceMotionEnabled {
            return true
        }
        return false
    }

    private func updateAnimationCadence() {
        guard timer != nil else { return }
        let desired = AnimationCadence.interval(needsSmoothAnimation: needsSmoothAnimation)
        guard abs(desired - frameInterval) > 0.0001 else { return }
        frameInterval = desired
        timer?.invalidate()
        scheduleTimer(interval: desired)
    }

    private func scheduleBlink() {
        let t = Timer(timeInterval: Double.random(in: 2.0...5.5), repeats: false) { [weak self] _ in
            self?.doBlink()
        }
        RunLoop.main.add(t, forMode: .common)
        blinkTimer = t
    }

    private func doBlink() {
        blinking = true
        let t = Timer(timeInterval: 0.14, repeats: false) { [weak self] _ in
            self?.blinking = false
            self?.scheduleBlink()
        }
        RunLoop.main.add(t, forMode: .common)
    }

    private func tick() {
        let dt = CGFloat(frameInterval)
        time += dt
        moodTickAccumulator += dt
        if moodTickAccumulator >= 1 {
            moodTickAccumulator -= 1
            moodStore.tickDecay()
        }
        advanceNap()
        advancePomodoro()
        advanceSittingReminder()
        if celebrationRemaining > 0 {
            celebrationRemaining = max(0, celebrationRemaining - dt)
            if celebrationRemaining == 0 {
                celebrationMood = nil
            }
        }
        if crawling && !mouseIsDown && !contextMenuOpen && !nap.isResting {
            if crawlTurnProgress < 1 {
                // 到达角落后原地停顿转向：顺时针再转 90°（角度 -= π/2）；Reduce Motion 时立即完成
                let elapsed = crawlTurnProgress * crawlTurnDuration + dt
                crawlTurnProgress = MotionPolicy.cornerTurnProgress(
                    reduceMotion: reduceMotionEnabled,
                    elapsed: elapsed,
                    duration: crawlTurnDuration
                )
                let eased = MotionPolicy.easedProgress(crawlTurnProgress)
                crawlAngle = crawlTurnFromAngle - (.pi / 2) * eased
                if crawlTurnProgress >= 1, let edge = seatEdge {
                    crawlAngle = baseCrawlAngle(for: edge)
                }
            } else {
                // 蠕动节奏约 1.8 次/秒：伸展时前进快，收缩时前进慢；按住鼠标时暂停
                crawlPhase += dt * 2 * .pi * 1.8
                advanceCrawl(dt: dt)
            }
        }

        let blinkTarget: CGFloat = blinking ? 1 : 0
        blink += (blinkTarget - blink) * 0.55

        gazePollAccumulator += dt
        if gazePollAccumulator >= 0.08 {
            gazePollAccumulator = 0
            updateGazeTarget()
        }
        gaze = PetPresence.smoothGaze(current: gaze, target: gazeTarget, dt: dt)
        dragLift = PetPresence.smoothValue(current: dragLift, target: dragging ? 1 : 0,
                                           dt: dt, rate: PetPresence.dragLiftRate)
        if patWiggleRemaining > 0 { patWiggleRemaining = max(0, patWiggleRemaining - dt) }
        if focusAnticipationRemaining > 0 { focusAnticipationRemaining = max(0, focusAnticipationRemaining - dt) }

        if jumping {
            jumpY += jumpVel
            jumpVel -= 1.05
            if jumpY <= 0 {
                jumpY = 0
                jumpVel = 0
                jumping = false
            }
        }

        if settleRemaining > 0 {
            settleRemaining = max(0, settleRemaining - dt)
        }

        if bubbleAlpha > 0 {
            bubbleAlpha -= dt * 0.48
            if bubbleAlpha < 0 { bubbleAlpha = 0 }
        }

        needsDisplay = true
        updateAnimationCadence()
    }

    /// 只在本机读取当前指针位置并转换为宠物本地视线方向；不注册全局事件监听，不需要辅助功能/输入监控权限。
    private func updateGazeTarget() {
        guard WindowPrefs.loadGazeFollow(), !nap.isResting,
              let window = window, window.isVisible else {
            gazeTarget = .zero
            return
        }
        let rotation: CGFloat
        if crawling {
            rotation = crawlAngle
        } else if let edge = seatEdge {
            switch edge {
            case .bottom: rotation = 0
            case .top: rotation = .pi
            case .left: rotation = -.pi / 2
            case .right: rotation = .pi / 2
            }
        } else {
            rotation = 0
        }
        let frame = window.frame
        gazeTarget = PetPresence.gazeTarget(mouse: NSEvent.mouseLocation,
                                           petCenter: NSPoint(x: frame.midX, y: frame.midY),
                                           scale: scale,
                                           rotation: rotation)
    }

    // MARK: - 鼠标事件

    override func mouseDown(with event: NSEvent) {
        mouseIsDown = true
        dragStartMouse = NSEvent.mouseLocation
        dragStartOrigin = window?.frame.origin ?? .zero
        dragging = false
    }

    override func mouseDragged(with event: NSEvent) {
        let now = NSEvent.mouseLocation
        if !dragging {
            let dx = now.x - dragStartMouse.x
            let dy = now.y - dragStartMouse.y
            guard abs(dx) > 1 || abs(dy) > 1 else { return }
            dragging = true
            recordInteraction(showWakeBubble: true)
            // 以当前实际位置为拖动起点，避免按住期间蠕动带来的跳变
            dragStartMouse = now
            dragStartOrigin = window?.frame.origin ?? dragStartOrigin
            // 拖离边缘：立刻停止蠕动并恢复自由悬浮姿态
            if seatEdge != nil || crawling {
                stopCrawling()
                seatEdge = nil
                WindowPrefs.saveSeatEdge(nil)
            }
        }
        let dx = now.x - dragStartMouse.x
        let dy = now.y - dragStartMouse.y
        window?.setFrameOrigin(NSPoint(x: dragStartOrigin.x + dx, y: dragStartOrigin.y + dy))
    }

    override func mouseUp(with event: NSEvent) {
        mouseIsDown = false
        if dragging {
            // 松手后：开启了坐边缘就尝试吸附，否则记住当前位置，下次启动回到这里
            if !snapToEdgeIfNeeded() {
                if let origin = window?.frame.origin {
                    WindowPrefs.saveOrigin(origin)
                }
                startSettleBounce()
            }
            noteSittingReminderInteraction()
        } else {
            react()
        }
    }

    /// 贴近边缘时吸附并切换坐姿；forceNearest 时无视 36pt 阈值，直接贴到当前屏幕最近边缘（菜单开启蠕动）
    @discardableResult
    private func snapToEdgeIfNeeded(forceNearest: Bool = false) -> Bool {
        guard forceNearest || WindowPrefs.loadEdgeSitting() || WindowPrefs.loadEdgeClimbing(),
              let window = window else { return false }
        let frame = window.frame
        guard let screen = screenContaining(frame) else { return false }
        let snap: (origin: NSPoint, edge: SeatEdge)?
        if forceNearest {
            snap = WindowPrefs.nearestEdgePosition(frame: frame, visibleFrame: screen.visibleFrame)
        } else {
            snap = WindowPrefs.snapPosition(frame: frame, visibleFrame: screen.visibleFrame)
        }
        guard let snap = snap else {
            if seatEdge != nil || crawling {
                stopCrawling()
                seatEdge = nil
                WindowPrefs.saveSeatEdge(nil)
            }
            return false
        }
        seatEdge = snap.edge
        crawlOrigin = snap.origin
        crawlAngle = baseCrawlAngle(for: snap.edge)
        crawlTurnProgress = 1
        window.setFrameOrigin(snap.origin)
        WindowPrefs.saveOrigin(snap.origin)
        WindowPrefs.saveSeatEdge(snap.edge)
        if WindowPrefs.loadEdgeClimbing() {
            beginCrawlingIfNeeded()
        } else {
            crawling = false
        }
        return true
    }

    // MARK: - 蠕动攀爬控制

    /// 启动/恢复后调用：如果已经在边缘且开启了蠕动，就继续爬行
    func resumeEdgeMotionIfEnabled() {
        beginCrawlingIfNeeded()
    }

    private func beginCrawlingIfNeeded() {
        guard WindowPrefs.loadEdgeClimbing(), let edge = seatEdge, let window = window else {
            crawling = false
            return
        }
        if !crawling {
            crawlPhase = 0
            crawlOrigin = window.frame.origin
            crawlAngle = baseCrawlAngle(for: edge)
            crawlTurnProgress = 1
            crawling = true
        }
        needsDisplay = true
    }

    private func stopCrawling() {
        if crawling, let origin = window?.frame.origin {
            WindowPrefs.saveOrigin(origin)
        }
        crawling = false
        needsDisplay = true
    }

    /// 四边基准角度：底 0°、右 90°、顶 180°、左 270°；顺时针蠕动时每个角继续 -90°（归一化到同朝向）
    private func baseCrawlAngle(for edge: SeatEdge) -> CGFloat {
        switch edge {
        case .bottom: return 0
        case .right: return .pi / 2
        case .top: return .pi
        case .left: return 3 * .pi / 2
        }
    }

    private func advanceCrawl(dt: CGFloat) {
        guard crawling, let edge = seatEdge, let window = window,
              let screen = screenContaining(window.frame) else { return }
        let pulse = 0.5 + 0.5 * sin(crawlPhase)   // 0 ~ 1：伸展阶段走得快，收缩阶段走得慢
        let step = WindowPrefs.crawlBaseSpeed * crawlSpeedMultiplier * dt * (0.4 + 0.6 * pulse)
        let next = WindowPrefs.advanceAroundPerimeter(origin: crawlOrigin, edge: edge,
                                                      distance: step,
                                                      size: window.frame.size,
                                                      visibleFrame: screen.visibleFrame)
        crawlOrigin = next.origin
        window.setFrameOrigin(next.origin)
        if next.edge != edge {
            // 到达角落：切换边缘，下一帧开始原地转 90°
            seatEdge = next.edge
            WindowPrefs.saveSeatEdge(next.edge)
            if MotionPolicy.shouldAnimateCornerTurn(reduceMotion: reduceMotionEnabled) {
                crawlTurnFromAngle = crawlAngle
                crawlTurnProgress = 0
            } else {
                crawlAngle = baseCrawlAngle(for: next.edge)
                crawlTurnProgress = 1
            }
        }
        // 每秒落盘一次位置，避免频繁写偏好（与帧率无关）
        crawlSaveAccumulator += dt
        if crawlSaveAccumulator >= 1 {
            crawlSaveAccumulator -= 1
            WindowPrefs.saveOrigin(next.origin)
            WindowPrefs.saveSeatEdge(seatEdge ?? edge)
        }
    }

    /// 找到窗口当前所在（重叠面积最大）的屏幕；完全不在任何屏幕内时取最近的一块
    private func screenContaining(_ rect: NSRect) -> NSScreen? {
        var best: NSScreen?
        var bestArea: CGFloat = 0
        for screen in NSScreen.screens {
            let inter = screen.visibleFrame.intersection(rect)
            let area = inter.isNull ? 0 : inter.width * inter.height
            if area > bestArea {
                bestArea = area
                best = screen
            }
        }
        if let best = best { return best }
        return NSScreen.screens.min { a, b in
            distance(from: rect, to: a.visibleFrame) < distance(from: rect, to: b.visibleFrame)
        } ?? NSScreen.main
    }

    private func distance(from rect: NSRect, to other: NSRect) -> CGFloat {
        let dx = max(other.minX - rect.maxX, rect.minX - other.maxX, 0)
        let dy = max(other.minY - rect.maxY, rect.minY - other.maxY, 0)
        return dx + dy
    }

    /// 屏幕参数变化（分辨率、插拔显示器、菜单栏/Dock 高度变化）后重新归位：
    /// 贴边状态保持同一条边重新贴紧；自由悬浮状态夹回当前可见区域，避免宠物“丢失”到屏幕外
    func handleScreenParametersChanged() {
        guard let window = window, let screen = screenContaining(window.frame) else { return }
        if let edge = seatEdge {
            let origin = WindowPrefs.originFor(edge: edge, frame: window.frame, visibleFrame: screen.visibleFrame)
            window.setFrameOrigin(origin)
            if crawling {
                crawlOrigin = window.frame.origin
                crawlAngle = baseCrawlAngle(for: edge)
                crawlTurnProgress = 1
            }
            WindowPrefs.saveOrigin(origin)
            WindowPrefs.saveSeatEdge(edge)
        } else {
            let origin = WindowPrefs.clampedOrigin(origin: window.frame.origin,
                                                   size: window.frame.size,
                                                   visibleFrame: screen.visibleFrame)
            guard origin != window.frame.origin else { return }
            window.setFrameOrigin(origin)
            WindowPrefs.saveOrigin(origin)
        }
        needsDisplay = true
    }

    /// 大小变化后，如果正在坐边缘，就重新贴紧同一条边缘
    private func anchorToSeatEdgeIfNeeded() {
        guard let edge = seatEdge, let window = window, let screen = screenContaining(window.frame) else { return }
        let origin = WindowPrefs.originFor(edge: edge, frame: window.frame, visibleFrame: screen.visibleFrame)
        window.setFrameOrigin(origin)
        if crawling {
            crawlOrigin = window.frame.origin
            crawlAngle = baseCrawlAngle(for: edge)
            crawlTurnProgress = 1
        }
        WindowPrefs.saveOrigin(origin)
        WindowPrefs.saveSeatEdge(edge)
    }

    override func rightMouseDown(with event: NSEvent) {
        // 右键菜单视为一次互动：如果正在打盹先唤醒并重新计时
        recordInteraction(showWakeBubble: true)
        // 右键菜单期间暂停蠕动，菜单关闭后自动恢复原来的蠕动状态（不改开关偏好）
        pauseCrawlingForContextMenu()
        defer { resumeCrawlingAfterContextMenu() }
        NSMenu.popUpContextMenu(makeContextMenu(), with: event, for: self)
    }

    /// 进入右键菜单暂停状态：冻结蠕动相位、位置与转向进度
    func pauseCrawlingForContextMenu() {
        contextMenuOpen = true
    }

    /// 退出右键菜单暂停状态：若蠕动仍开启且未被菜单操作停止，则从原位置/相位继续蠕动
    func resumeCrawlingAfterContextMenu() {
        contextMenuOpen = false
    }

    /// 构建精简后的右键菜单：只保留高频直接操作；低频设置统一放到设置窗口
    func makeContextMenu() -> NSMenu {
        let menu = NSMenu()
        let t = text

        // 状态展示（不可点击）：当前心情、正在进行的番茄钟、已开启的久坐提醒
        let moodItem = NSMenuItem(title: t.moodMenuTitle(mood: moodStore.mood,
                                                         value: Int(moodStore.value.rounded()),
                                                         auto: moodStore.weeklyScheduleEnabled),
                                  action: nil, keyEquivalent: "")
        moodItem.isEnabled = false
        menu.addItem(moodItem)
        if pomodoro.isActive {
            let status = NSMenuItem(title: t.pomodoroMenuTitle(phase: pomodoro.phase,
                                                               isPaused: pomodoro.isPaused,
                                                               remaining: pomodoro.formattedRemaining),
                                    action: nil, keyEquivalent: "")
            status.isEnabled = false
            menu.addItem(status)
        }
        if sittingReminder.isEnabled {
            let status = NSMenuItem(title: t.sittingReminderMenuTitle(isEnabled: true,
                                                                      remaining: sittingReminder.formattedRemaining),
                                    action: nil, keyEquivalent: "")
            status.isEnabled = false
            menu.addItem(status)
        }
        menu.addItem(.separator())

        // 摸摸头
        let petItem = NSMenuItem(title: t.patHead, action: #selector(react), keyEquivalent: "")
        petItem.target = self
        menu.addItem(petItem)

        // 番茄钟子菜单：空闲时开始专注，进行中可暂停/继续、跳过、重开、停止
        let pomodoroItem = NSMenuItem(title: t.pomodoroMenuLabel, action: nil, keyEquivalent: "")
        let pomodoroMenu = NSMenu()
        let focusMinutes = Int(PomodoroState.focusDuration / 60)
        if pomodoro.isActive {
            let toggleTitle = t.pomodoroToggleTitle(isPaused: pomodoro.isPaused,
                                                    remaining: pomodoro.formattedRemaining)
            let pauseItem = NSMenuItem(title: toggleTitle, action: #selector(togglePomodoroPause(_:)), keyEquivalent: "")
            pauseItem.target = self
            pomodoroMenu.addItem(pauseItem)
            let skipItem = NSMenuItem(title: t.pomodoroSkipTitle(phase: pomodoro.phase),
                                      action: #selector(skipPomodoro(_:)), keyEquivalent: "")
            skipItem.target = self
            pomodoroMenu.addItem(skipItem)
            let restartItem = NSMenuItem(title: t.pomodoroRestartTitle(focusMinutes: focusMinutes),
                                         action: #selector(restartPomodoro(_:)), keyEquivalent: "")
            restartItem.target = self
            pomodoroMenu.addItem(restartItem)
            let stopItem = NSMenuItem(title: t.pomodoroStop, action: #selector(stopPomodoro(_:)), keyEquivalent: "")
            stopItem.target = self
            pomodoroMenu.addItem(stopItem)
        } else {
            let startItem = NSMenuItem(title: t.pomodoroStartTitle(focusMinutes: focusMinutes),
                                       action: #selector(startPomodoro(_:)), keyEquivalent: "")
            startItem.target = self
            pomodoroMenu.addItem(startItem)
        }
        pomodoroItem.submenu = pomodoroMenu
        menu.addItem(pomodoroItem)

        // 贴靠屏幕边缘：默认关闭，主动开启后松手靠近屏幕上/下/左/右边缘才会吸附
        let edgeItem = NSMenuItem(title: t.edgeSitting,
                                  action: #selector(toggleEdgeSitting(_:)), keyEquivalent: "")
        edgeItem.target = self
        edgeItem.state = WindowPrefs.loadEdgeSitting() ? .on : .off
        menu.addItem(edgeItem)

        // 去散步：未散步时显示「去散步」，正在蠕动时显示「歇会」；每次右键时按当前状态生成文案
        let climbItem = NSMenuItem(title: crawling ? t.edgeClimbingStop : t.edgeClimbing,
                                   action: #selector(toggleEdgeClimbing(_:)), keyEquivalent: "")
        climbItem.target = self
        climbItem.state = crawling ? .on : .off
        menu.addItem(climbItem)

        menu.addItem(.separator())

        // 低频设置统一放在设置窗口
        let settingsItem = NSMenuItem(title: t.settingsTitle,
                                      action: #selector(openSettings(_:)), keyEquivalent: ",")
        settingsItem.keyEquivalentModifierMask = [.command]
        settingsItem.target = self
        menu.addItem(settingsItem)

        let resetItem = NSMenuItem(title: t.resetPosition, action: #selector(resetPosition), keyEquivalent: "")
        resetItem.target = self
        menu.addItem(resetItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: t.quit, action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        return menu
    }

    @objc private func openSettings(_ sender: NSMenuItem) {
        showSettingsWindow()
    }

    /// 打开（或前置）设置窗口
    func showSettingsWindow() {
        if settingsController == nil {
            settingsController = PetSettingsWindowController(delegate: self)
        }
        settingsController?.show()
    }

    @objc private func react() {
        // 用户点击 / 摸摸头都视为互动，唤醒打盹并重置久坐计时
        let woke = recordInteraction(showWakeBubble: false)
        noteSittingReminderInteraction()
        // 0.35s 冷却由 MoodStore 统一管理；自动模式下仍会返回 true 以保持跳跃/气泡反馈
        if !reduceMotionEnabled {
            patWiggleRemaining = PetPresence.patDuration
            updateAnimationCadence()
        }
        let before = moodStore.mood
        guard moodStore.interact() else {
            if woke { showBubble(text.napWakeBubble) }
            return
        }
        let after = moodStore.mood

        let jumpBase: CGFloat
        switch after {
        case .superHappy: jumpBase = 5.6
        case .happy: jumpBase = 4.6
        case .calm: jumpBase = 4.2
        case .sad: jumpBase = 2.6
        case .verySad: jumpBase = 1.6
        }
        startDecorativeJump(velocity: jumpBase)
        if woke {
            // 从打盹中被点醒：显示醒来气泡，平滑过渡回当前情绪
            showBubble(text.napWakeBubble)
        } else if after == before {
            // 档位刚变化时，onMoodChange 已经冒过气泡，不再覆盖
            showBubble(text.moodBubbles(after).randomElement() ?? text.meow)
        }
    }

    @objc private func toggleEdgeSitting(_ sender: NSMenuItem) {
        setEdgeSitting(!WindowPrefs.loadEdgeSitting())
    }

    private func setEdgeSitting(_ enabled: Bool) {
        WindowPrefs.saveEdgeSitting(enabled)
        if enabled {
            // 开启时如果正好就在边缘附近，立即吸附给用户反馈
            snapToEdgeIfNeeded()
        } else if seatEdge != nil && !WindowPrefs.loadEdgeClimbing() {
            // 关闭且没有开启蠕动时从边缘释放，保持当前位置不变
            stopCrawling()
            seatEdge = nil
            WindowPrefs.saveSeatEdge(nil)
            if let origin = window?.frame.origin {
                WindowPrefs.saveOrigin(origin)
            }
        }
    }

    @objc private func toggleEdgeClimbing(_ sender: NSMenuItem) {
        setEdgeClimbing(!crawling)
    }

    private func setEdgeClimbing(_ enabled: Bool) {
        WindowPrefs.saveEdgeClimbing(enabled)
        if enabled {
            if seatEdge != nil {
                beginCrawlingIfNeeded()
            } else {
                // 不在边缘时直接贴到当前屏幕最近边缘，避免勾选后毫无反应
                snapToEdgeIfNeeded(forceNearest: true)
            }
            if seatEdge != nil {
                showBubble(text.edgeClimbStartedBubble)
            }
        } else {
            let wasCrawling = crawling
            stopCrawling()
            if seatEdge != nil && !WindowPrefs.loadEdgeSitting() {
                // 只开了去散步、没开贴靠：停下后恢复自由悬浮
                seatEdge = nil
                WindowPrefs.saveSeatEdge(nil)
                if let origin = window?.frame.origin {
                    WindowPrefs.saveOrigin(origin)
                }
            }
            if wasCrawling { showBubble(text.edgeClimbStoppedBubble) }
        }
    }

    // MARK: - 番茄钟控制

    private func pomodoroMenuTitle() -> String {
        text.pomodoroMenuTitle(phase: pomodoro.phase,
                               isPaused: pomodoro.isPaused,
                               remaining: pomodoro.formattedRemaining)
    }

    private func advancePomodoro() {
        let now = Date()
        let elapsed = now.timeIntervalSince(lastPomodoroDate)
        lastPomodoroDate = now
        guard elapsed > 0 else { return }
        for event in pomodoro.advance(by: elapsed) {
            handlePomodoroEvent(event)
        }
    }

    private func handlePomodoroEvent(_ event: PomodoroEvent) {
        // 阶段切换事件唤醒打盹，随后由阶段气泡覆盖提示
        recordInteraction(showWakeBubble: false)
        switch event {
        case .focusFinished:
            let bubble = text.focusFinishedBubble
            celebratePomodoro(mood: .superHappy, bubble: bubble)
            postSystemNotification(body: bubble)
        case .restFinished:
            let bubble = text.restFinishedBubble
            celebratePomodoro(mood: .happy, bubble: bubble)
            postSystemNotification(body: bubble)
        }
    }

    /// 短暂展示快乐表情 + 跳跃 + 气泡；不改 MoodStore 的数值
    private func celebratePomodoro(mood: Mood, bubble: String) {
        celebrationMood = mood
        celebrationRemaining = 5.0
        showBubble(bubble)
        startDecorativeJump(velocity: 4.6)
    }

    @objc private func startPomodoro(_ sender: NSMenuItem) {
        beginPomodoro()
    }

    private func beginPomodoro() {
        pomodoro.start()
        lastPomodoroDate = Date()
        celebrationRemaining = 0
        celebrationMood = nil
        let minutes = Int(PomodoroState.focusDuration / 60)
        showBubble(text.pomodoroStartedBubble(minutes: minutes))
        startFocusAnticipation()
    }

    @objc private func togglePomodoroPause(_ sender: NSMenuItem) {
        togglePomodoroPauseState()
    }

    private func togglePomodoroPauseState() {
        guard pomodoro.isActive else { return }
        if pomodoro.isPaused {
            pomodoro.resume()
            lastPomodoroDate = Date()
            showBubble(text.pomodoroResumedBubble(phase: pomodoro.phase))
        } else {
            pomodoro.pause()
            showBubble(text.pomodoroPausedBubble)
        }
    }

    @objc private func skipPomodoro(_ sender: NSMenuItem) {
        skipPomodoroPhase()
    }

    private func skipPomodoroPhase() {
        guard let event = pomodoro.skip() else { return }
        lastPomodoroDate = Date()
        handlePomodoroEvent(event)
    }

    @objc private func restartPomodoro(_ sender: NSMenuItem) {
        restartPomodoroFocus()
    }

    private func restartPomodoroFocus() {
        pomodoro.restartFocus()
        lastPomodoroDate = Date()
        celebrationRemaining = 0
        celebrationMood = nil
        let minutes = Int(PomodoroState.focusDuration / 60)
        showBubble(text.pomodoroRestartedBubble(minutes: minutes))
        startFocusAnticipation()
    }

    /// 开始专注时小幅蓄力两下 + 轻跳，表达「开工啦」；Reduce Motion 下跳过装饰动作
    private func startFocusAnticipation() {
        guard !reduceMotionEnabled else { return }
        focusAnticipationRemaining = PetPresence.focusAnticipationDuration
        startDecorativeJump(velocity: 2.8)
        updateAnimationCadence()
    }

    @objc private func stopPomodoro(_ sender: NSMenuItem) {
        stopPomodoroTimer()
    }

    private func stopPomodoroTimer() {
        pomodoro.stop()
        celebrationRemaining = 0
        celebrationMood = nil
        showBubble(text.pomodoroStoppedBubble)
    }

    // MARK: - 久坐提醒控制

    private func sittingReminderMenuTitle() -> String {
        text.sittingReminderMenuTitle(isEnabled: sittingReminder.isEnabled,
                                      remaining: sittingReminder.formattedRemaining)
    }

    private func advanceSittingReminder() {
        let now = Date()
        let elapsed = now.timeIntervalSince(lastSittingReminderDate)
        lastSittingReminderDate = now
        guard elapsed > 0 else { return }
        if sittingReminder.advance(by: elapsed) {
            notifySittingReminder()
        }
    }

    private func notifySittingReminder() {
        recordInteraction(showWakeBubble: false)
        let bubble = text.sittingReminderDueBubble
        showBubble(bubble)
        startDecorativeJump(velocity: 4.6)
        postSystemNotification(body: bubble)
    }

    /// 仅当用户在设置中开启系统通知且授权成功时发送本地通知
    private func postSystemNotification(body: String) {
        guard SystemNotificationPrefs.loadEnabled(), !notificationDenied else { return }
        SystemNotificationManager.shared.send(body: body)
    }

    /// 点击 / 摸摸头 / 拖动宠物后重置久坐计时（关闭状态下无操作）
    private func noteSittingReminderInteraction() {
        guard sittingReminder.isEnabled else { return }
        sittingReminder.reset()
        lastSittingReminderDate = Date()
    }

    @objc private func toggleSittingReminder(_ sender: NSMenuItem) {
        setSittingReminderEnabled(!sittingReminder.isEnabled)
    }

    private func setSittingReminderEnabled(_ enabled: Bool) {
        sittingReminder.setEnabled(enabled)
        WindowPrefs.saveSittingReminderEnabled(enabled)
        lastSittingReminderDate = Date()
        if enabled {
            let minutes = Int(sittingReminder.interval / 60)
            showBubble(text.sittingReminderEnabledBubble(minutes: minutes))
        } else {
            showBubble(text.sittingReminderDisabledBubble)
        }
    }

    @objc private func changeSittingReminderInterval(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? Double else { return }
        setSittingReminderInterval(TimeInterval(raw))
    }

    private func setSittingReminderInterval(_ interval: TimeInterval) {
        sittingReminder.setInterval(interval)
        WindowPrefs.saveSittingReminderInterval(sittingReminder.interval)
        lastSittingReminderDate = Date()
        let minutes = Int(sittingReminder.interval / 60)
        showBubble(text.sittingReminderIntervalBubble(minutes: minutes))
    }

    @objc private func snoozeSittingReminder(_ sender: NSMenuItem) {
        snoozeSittingReminderNow()
    }

    private func snoozeSittingReminderNow() {
        guard sittingReminder.isEnabled else { return }
        sittingReminder.snooze()
        lastSittingReminderDate = Date()
        let minutes = Int(SittingReminderState.snoozeDuration / 60)
        showBubble(text.sittingReminderSnoozeBubble(minutes: minutes))
    }

    @objc private func resetSittingReminder(_ sender: NSMenuItem) {
        resetSittingReminderTimer()
    }

    private func resetSittingReminderTimer() {
        guard sittingReminder.isEnabled else { return }
        sittingReminder.reset()
        lastSittingReminderDate = Date()
        let minutes = Int(sittingReminder.interval / 60)
        showBubble(text.sittingReminderResetBubble(minutes: minutes))
    }

    @objc private func testSittingReminder(_ sender: NSMenuItem) {
        testSittingReminderNow()
    }

    private func testSittingReminderNow() {
        guard sittingReminder.isEnabled else { return }
        sittingReminder.reset()
        lastSittingReminderDate = Date()
        notifySittingReminder()
    }

    // MARK: - 空闲打盹控制

    private func advanceNap() {
        let now = Date()
        let elapsed = now.timeIntervalSince(lastNapDate)
        lastNapDate = now
        guard elapsed > 0 else { return }
        if nap.advance(by: elapsed) {
            enterNap()
        }
    }

    private func enterNap() {
        jumping = false
        jumpY = 0
        jumpVel = 0
        showBubble(text.napStartBubble)
        notifyAccessibilityStateChanged()
    }

    /// 记录一次互动：重置打盹空闲计时并唤醒；返回是否从打盹中醒来
    @discardableResult
    private func recordInteraction(showWakeBubble: Bool) -> Bool {
        lastNapDate = Date()
        let woke = nap.noteInteraction()
        if woke && showWakeBubble {
            showBubble(text.napWakeBubble)
        }
        if woke {
            notifyAccessibilityStateChanged()
        }
        return woke
    }

    @objc private func toggleNap(_ sender: NSMenuItem) {
        setNapEnabled(!nap.isEnabled)
    }

    private func setNapEnabled(_ enabled: Bool) {
        nap.setEnabled(enabled)
        NapPrefs.saveEnabled(enabled)
        lastNapDate = Date()
        if enabled {
            showBubble(text.napEnabledBubble(minutes: Int(nap.threshold / 60)))
        } else {
            showBubble(text.napDisabledBubble)
        }
    }

    @objc private func changeNapThreshold(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? Double else { return }
        setNapThreshold(TimeInterval(raw))
    }

    private func setNapThreshold(_ interval: TimeInterval) {
        nap.setThreshold(interval)
        NapPrefs.saveThreshold(nap.threshold)
        lastNapDate = Date()
        showBubble(text.napDelayBubble(minutes: Int(nap.threshold / 60)))
    }

    private func startSettleBounce() {
        guard MotionPolicy.shouldPlaySettleBounce(reduceMotion: reduceMotionEnabled) else { return }
        settleRemaining = SettleBounce.duration
        updateAnimationCadence()
    }

    @objc private func changeCrawlSpeed(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? Double else { return }
        setCrawlSpeed(CGFloat(raw))
    }

    private func setCrawlSpeed(_ multiplier: CGFloat) {
        crawlSpeedMultiplier = multiplier
        WindowPrefs.saveCrawlSpeedMultiplier(crawlSpeedMultiplier)
        showBubble(text.speedBubble(crawlSpeedMultiplier))
    }

    @objc private func changeScale(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? Double else { return }
        setScale(CGFloat(raw))
    }

    @objc private func changeCoat(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let coat = CoatTheme(rawValue: raw) else { return }
        setCoat(coat)
    }

    private func setCoat(_ coat: CoatTheme) {
        if !customPetImages.isEmpty || !customPetAnimations.isEmpty {
            CustomPetImageStore.removeAllSavedImages()
            customPetImages = [:]
            customPetAnimations = [:]
        }
        coatTheme = coat
        AppearancePrefs.saveCoat(coat)
        showBubble(text.coatChangedBubble(coat))
        notifyAccessibilityStateChanged()
    }

    // MARK: - 自定义宠物图片控制

    /// 恢复内置猫咪：清空整个自定义图库（设置窗口的「恢复默认猫咪」入口）
    private func restoreBuiltInCat() {
        CustomPetImageStore.removeAllSavedImages()
        customPetImages = [:]
        customPetAnimations = [:]
        showBubble(text.builtInCatRestoredBubble)
        notifyAccessibilityStateChanged()
    }

    @objc private func changeLanguage(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let language = AppLanguage(rawValue: raw) else { return }
        setLanguage(language)
    }

    private func setLanguage(_ language: AppLanguage) {
        LanguageStore.shared.set(language)
        showBubble(text.languageChangedBubble(language))
        notifyAccessibilityStateChanged()
    }

    /// 切换大小：保持底部中心不动，整体缩放窗口
    private func setScale(_ newScale: CGFloat) {
        guard let window = window else { return }
        let old = window.frame
        let size = NSSize(width: WindowPrefs.designSize.width * newScale,
                          height: WindowPrefs.designSize.height * newScale)
        var origin = NSPoint(x: old.midX - size.width / 2, y: old.minY)
        // 放大后不要跑出主屏
        if let vf = NSScreen.main?.visibleFrame {
            origin.x = min(max(origin.x, vf.minX), max(vf.minX, vf.maxX - size.width))
            origin.y = min(max(origin.y, vf.minY), max(vf.minY, vf.maxY - size.height))
        }
        window.setFrame(NSRect(origin: origin, size: size), display: true)
        setFrameSize(size)

        scale = newScale
        WindowPrefs.saveScale(newScale)
        anchorToSeatEdgeIfNeeded()
        if seatEdge == nil {
            WindowPrefs.saveOrigin(origin)
        }
        needsDisplay = true
    }

    @objc private func resetPosition() {
        guard let window = window else { return }
        stopCrawling()
        seatEdge = nil
        WindowPrefs.saveSeatEdge(nil)
        let origin = WindowPrefs.defaultOrigin(for: window.frame.size)
        window.setFrameOrigin(origin)
        WindowPrefs.saveOrigin(origin)
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    private func showBubble(_ text: String) {
        bubbleText = text
        bubbleAlpha = 1
        updateAnimationCadence()
    }

    // MARK: - 绘制

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current else { return }
        ctx.cgContext.clear(bounds)
        // 绘制全部按 200×200 设计坐标，整体按 scale 缩放
        ctx.cgContext.scaleBy(x: scale, y: scale)

        let cx = WindowPrefs.designSize.width / 2
        let centerY = WindowPrefs.designSize.height / 2
        let seated = seatEdge != nil
        let baseY: CGFloat = (seated ? 10 : 22) + jumpY
        let palette = coatTheme.palette

        // 情绪影响呼吸节奏：开心时快些，难过时慢些；番茄钟完成时用短暂庆祝表情覆盖显示
        let currentMood = displayedMood
        let breatheSpeed: CGFloat
        switch currentMood {
        case .superHappy: breatheSpeed = 2.2
        case .happy: breatheSpeed = 1.7
        case .calm: breatheSpeed = 1.5
        case .sad: breatheSpeed = 1.1
        case .verySad: breatheSpeed = 0.8
        }
        let effectiveBreatheSpeed: CGFloat = nap.isResting ? 0.5 : breatheSpeed
        let breatheAmplitude: CGFloat = nap.isResting ? 0.009 : 0.013
        let breathe = MotionPolicy.breathingScale(
            reduceMotion: reduceMotionEnabled,
            time: time,
            speed: effectiveBreatheSpeed,
            amplitude: breatheAmplitude
        )

        ctx.saveGraphicsState()
        if let edge = seatEdge {
            // 四边停靠都用同一套底部坐姿，以窗口中心为轴按吸附方向旋转：
            // 底边 0°，顶边 180°，左边 -90°（270°），右边 +90°；蠕动时用连续角度在角点平滑转向
            ctx.cgContext.translateBy(x: cx, y: centerY)
            if crawling {
                ctx.cgContext.rotate(by: crawlAngle)
            } else {
                switch edge {
                case .bottom: break
                case .top: ctx.cgContext.rotate(by: .pi)
                case .left: ctx.cgContext.rotate(by: -.pi / 2)
                case .right: ctx.cgContext.rotate(by: .pi / 2)
                }
            }
            ctx.cgContext.translateBy(x: -cx, y: -centerY)
        }
        if crawling && !nap.isResting {
            // 蠕动：沿边缘方向（局部 X 轴）拉长变窄 / 收缩变宽，形成一伸一缩的蠕动波
            let creep = MotionPolicy.crawlCreep(reduceMotion: reduceMotionEnabled, phase: crawlPhase)
            ctx.cgContext.translateBy(x: cx, y: baseY)
            ctx.cgContext.scaleBy(x: creep.x, y: creep.y)
            ctx.cgContext.translateBy(x: -cx, y: -baseY)
        }
        // 松手回弹：以底部中心为锚点短暂压缩再恢复，不影响坐标
        if settleRemaining > 0 {
            let progress = 1 - settleRemaining / SettleBounce.duration
            let bounce = SettleBounce.scales(progress: progress)
            ctx.cgContext.translateBy(x: cx, y: baseY)
            ctx.cgContext.scaleBy(x: bounce.x, y: bounce.y)
            ctx.cgContext.translateBy(x: -cx, y: -baseY)
        }
        // 以底部中心为锚点做呼吸缩放
        ctx.cgContext.translateBy(x: cx, y: baseY)
        ctx.cgContext.scaleBy(x: 1, y: breathe)
        ctx.cgContext.translateBy(x: -cx, y: -baseY)
        if !reduceMotionEnabled {
            // 互动反馈：摸摸头轻晃、拖动时轻轻提气、番茄钟开始前蓄力、鼠标靠近时微微探身
            if patWiggleRemaining > 0 {
                let progress = 1 - patWiggleRemaining / PetPresence.patDuration
                let w = PetPresence.patWiggle(progress: progress)
                ctx.cgContext.translateBy(x: cx, y: baseY)
                ctx.cgContext.rotate(by: w.rotation)
                ctx.cgContext.scaleBy(x: w.scaleX, y: w.scaleY)
                ctx.cgContext.translateBy(x: -cx, y: -baseY)
            }
            if focusAnticipationRemaining > 0 {
                let progress = 1 - focusAnticipationRemaining / PetPresence.focusAnticipationDuration
                let a = PetPresence.focusAnticipation(progress: progress)
                ctx.cgContext.translateBy(x: cx, y: baseY)
                ctx.cgContext.scaleBy(x: a.scaleX, y: a.scaleY)
                ctx.cgContext.translateBy(x: -cx, y: -baseY)
            }
            if dragLift > 0.01 {
                ctx.cgContext.translateBy(x: cx, y: baseY)
                ctx.cgContext.scaleBy(x: 1 - 0.025 * dragLift, y: 1 + 0.04 * dragLift)
                ctx.cgContext.translateBy(x: -cx, y: -baseY)
            }
            if seatEdge == nil && !crawling && gaze.isActive {
                ctx.cgContext.translateBy(x: cx, y: baseY)
                ctx.cgContext.rotate(by: -gaze.x * 0.045)
                ctx.cgContext.translateBy(x: -cx, y: -baseY)
            }
        }
        let effectiveGaze: GazeDirection = (nap.isResting || reduceMotionEnabled) ? .zero : gaze
        if let animation = customPetAnimations[currentMood] {
            drawCustomPetAnimation(animation, centerX: cx, baseY: baseY, seated: seated, dozing: nap.isResting)
        } else if let custom = customPetImages[currentMood] {
            drawCustomPet(custom, centerX: cx, baseY: baseY, seated: seated, dozing: nap.isResting)
        } else {
            drawCat(centerX: cx, baseY: baseY, seated: seated, mood: currentMood, palette: palette, dozing: nap.isResting, gaze: effectiveGaze)
            if currentMood == .superHappy && !nap.isResting {
                // 超级快乐：头两侧飘小爱心（随坐姿一起旋转）
                let floatLeft = MotionPolicy.floatOffset(reduceMotion: reduceMotionEnabled, time: time, speed: 3, amplitude: 5)
                let floatRight = MotionPolicy.floatOffset(reduceMotion: reduceMotionEnabled, time: time, speed: 2.6, amplitude: 5, phase: .pi / 2)
                drawHeart(at: NSPoint(x: cx - 86, y: baseY + 112 + floatLeft), size: 14, color: palette.heart)
                drawHeart(at: NSPoint(x: cx + 80, y: baseY + 98 + floatRight), size: 11, color: palette.heart)
            }
        }
        ctx.restoreGraphicsState()

        if bubbleAlpha > 0 {
            // 气泡保持正向可读：底边在上方，顶边在下方，左边放上方，右边放下方，尽量不挡住猫
            switch seatEdge {
            case .none, .bottom:
                drawBubble(text: bubbleText, alpha: bubbleAlpha, centerX: cx, bottomY: baseY + 146)
            case .top, .right:
                drawBubble(text: bubbleText, alpha: bubbleAlpha, centerX: cx, bottomY: 2, tailUp: true)
            case .left:
                drawBubble(text: bubbleText, alpha: bubbleAlpha, centerX: cx, bottomY: 158)
            }
        }
    }

    private func drawHeart(at point: NSPoint, size: CGFloat, color: NSColor) {
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: size),
            .foregroundColor: color
        ]
        NSAttributedString(string: "♥", attributes: attrs).draw(at: point)
    }

    private func drawTear(center: NSPoint, size: CGFloat, color: NSColor) {
        let r = size
        let p = NSBezierPath()
        p.move(to: NSPoint(x: center.x, y: center.y + r))
        p.curve(to: NSPoint(x: center.x - r * 0.62, y: center.y - r * 0.25),
                controlPoint1: NSPoint(x: center.x - r * 0.35, y: center.y + r * 0.35),
                controlPoint2: NSPoint(x: center.x - r * 0.62, y: center.y + r * 0.05))
        p.curve(to: NSPoint(x: center.x + r * 0.62, y: center.y - r * 0.25),
                controlPoint1: NSPoint(x: center.x - r * 0.62, y: center.y - r * 0.7),
                controlPoint2: NSPoint(x: center.x + r * 0.62, y: center.y - r * 0.7))
        p.curve(to: NSPoint(x: center.x, y: center.y + r),
                controlPoint1: NSPoint(x: center.x + r * 0.62, y: center.y + r * 0.05),
                controlPoint2: NSPoint(x: center.x + r * 0.35, y: center.y + r * 0.35))
        p.close()
        color.setFill()
        p.fill()
    }

    private func drawCustomPet(_ image: NSImage, centerX cx: CGFloat, baseY: CGFloat, seated: Bool, dozing: Bool) {
        // 贴边时主体底部直接对齐窗口边缘（四边旋转后即贴住屏幕边缘）；
        // 自由悬浮时保留少量底部留白，避免位置看起来突然上移
        let bottomY: CGFloat = seated ? 0 : baseY + 4
        let bounds = NSRect(x: cx - 68, y: bottomY, width: 136, height: 136)
        let rect = CustomPetImageFit.rect(sourceSize: image.size, in: bounds)
        if rect.width > 0, rect.height > 0 {
            let hints: [NSImageRep.HintKey: Any] = [.interpolation: NSImageInterpolation.high.rawValue]
            image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1.0, respectFlipped: false, hints: hints)
        }
        if dozing {
            drawSleepZ(centerX: cx, baseY: baseY, ink: coatTheme.palette.ink)
        }
    }

    private func drawCustomPetAnimation(_ animation: CustomPetAnimation, centerX cx: CGFloat, baseY: CGFloat,
                                        seated: Bool, dozing: Bool) {
        let bottomY: CGFloat = seated ? 0 : baseY + 4
        let bounds = NSRect(x: cx - 68, y: bottomY, width: 136, height: 136)
        let rect = CustomPetImageFit.rect(sourceSize: animation.trimmedSize, in: bounds)
        if rect.width > 0, rect.height > 0 {
            // Reduce Motion 开启时冻结在第一帧，避免自定义动图造成持续闪烁/运动
            let elapsed = reduceMotionEnabled ? 0 : time
            let frame = animation.frame(at: elapsed)
            let hints: [NSImageRep.HintKey: Any] = [.interpolation: NSImageInterpolation.high.rawValue]
            frame.image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1.0,
                             respectFlipped: false, hints: hints)
        }
        if dozing {
            drawSleepZ(centerX: cx, baseY: baseY, ink: coatTheme.palette.ink)
        }
    }

    private func drawCat(centerX cx: CGFloat, baseY: CGFloat, seated: Bool = false,
                         mood: Mood, palette: CatPalette, dozing: Bool = false,
                         gaze: GazeDirection = .zero) {
        let outline = palette.outline
        let fur = palette.fur
        let earInner = palette.earInner
        let ink = palette.ink

        // 尾巴（先画，压在身体后面）；坐姿时收拢在身体右下角
        let tail = NSBezierPath()
        tail.move(to: NSPoint(x: cx + 46, y: baseY + 26))
        if seated {
            tail.curve(to: NSPoint(x: cx + 70, y: baseY + 4),
                       controlPoint1: NSPoint(x: cx + 76, y: baseY + 22),
                       controlPoint2: NSPoint(x: cx + 84, y: baseY + 6))
        } else {
            tail.curve(to: NSPoint(x: cx + 90, y: baseY + 72),
                       controlPoint1: NSPoint(x: cx + 78, y: baseY + 14),
                       controlPoint2: NSPoint(x: cx + 94, y: baseY + 40))
        }
        tail.lineWidth = 17
        tail.lineCapStyle = .round
        outline.setStroke()
        tail.stroke()
        tail.lineWidth = 12
        palette.tail.setStroke()
        tail.stroke()

        // 耳朵（先画，再被身体压住底部）
        func ear(tipX: CGFloat, outerX: CGFloat, innerX: CGFloat) -> NSBezierPath {
            let p = NSBezierPath()
            p.move(to: NSPoint(x: outerX, y: baseY + 78))
            p.line(to: NSPoint(x: tipX, y: baseY + 128))
            p.line(to: NSPoint(x: innerX, y: baseY + 98))
            p.close()
            p.lineJoinStyle = .round
            return p
        }
        let leftEar = ear(tipX: cx - 44, outerX: cx - 56, innerX: cx - 18)
        let rightEar = ear(tipX: cx + 44, outerX: cx + 56, innerX: cx + 18)
        let earFill = palette.patch ?? fur
        for e in [leftEar, rightEar] {
            earFill.setFill()
            e.fill()
            outline.setStroke()
            e.lineWidth = 3
            e.stroke()
        }

        // 内耳
        let innerEarL = NSBezierPath()
        innerEarL.move(to: NSPoint(x: cx - 46, y: baseY + 90))
        innerEarL.line(to: NSPoint(x: cx - 43, y: baseY + 114))
        innerEarL.line(to: NSPoint(x: cx - 30, y: baseY + 100))
        innerEarL.close()
        innerEarL.lineJoinStyle = .round
        let innerEarR = NSBezierPath()
        innerEarR.move(to: NSPoint(x: cx + 46, y: baseY + 90))
        innerEarR.line(to: NSPoint(x: cx + 43, y: baseY + 114))
        innerEarR.line(to: NSPoint(x: cx + 30, y: baseY + 100))
        innerEarR.close()
        innerEarR.lineJoinStyle = .round
        earInner.setFill()
        innerEarL.fill()
        innerEarR.fill()

        // 身体：圆滚滚的椭圆
        let bodyRect = NSRect(x: cx - 60, y: baseY, width: 120, height: 104)
        let body = NSBezierPath(ovalIn: bodyRect)
        fur.setFill()
        body.fill()
        // 可选斑纹（奶牛猫）：在身体轮廓内叠加两块深色斑块
        if let patch = palette.patch {
            NSGraphicsContext.saveGraphicsState()
            body.addClip()
            patch.setFill()
            NSBezierPath(ovalIn: NSRect(x: cx - 62, y: baseY + 66, width: 54, height: 52)).fill()
            NSBezierPath(ovalIn: NSRect(x: cx + 34, y: baseY + 20, width: 34, height: 26)).fill()
            NSGraphicsContext.restoreGraphicsState()
        }
        outline.setStroke()
        body.lineWidth = 3
        body.stroke()

        // 肚皮浅色块
        let belly = NSBezierPath(ovalIn: NSRect(x: cx - 30, y: baseY + 6, width: 60, height: 46))
        palette.belly.setFill()
        belly.fill()

        // 坐姿的前爪：两只并拢搭在身体前下方（倒挂时变成抓住顶部边缘的爪子）
        if seated {
            for pawX in [cx - 34, cx + 10] {
                let pawRect = NSRect(x: pawX, y: baseY + 1, width: 24, height: 14)
                let paw = NSBezierPath(roundedRect: pawRect, xRadius: 7, yRadius: 7)
                fur.setFill()
                paw.fill()
                outline.setStroke()
                paw.lineWidth = 2.5
                paw.stroke()
                // 脚趾分隔线
                let toe = NSBezierPath()
                toe.move(to: NSPoint(x: pawX + 8, y: baseY + 3))
                toe.line(to: NSPoint(x: pawX + 8, y: baseY + 8))
                toe.move(to: NSPoint(x: pawX + 16, y: baseY + 3))
                toe.line(to: NSPoint(x: pawX + 16, y: baseY + 8))
                toe.lineWidth = 2
                toe.lineCapStyle = .round
                outline.setStroke()
                toe.stroke()
            }
        }

        // 脸部整体随视线做 1–2pt 的轻微偏转，让「眼神跟随」看起来像转头而不只是眼珠动
        let faceGazeActive = !dozing && gaze.isActive
        NSGraphicsContext.saveGraphicsState()
        if faceGazeActive, let cg = NSGraphicsContext.current?.cgContext {
            cg.translateBy(x: gaze.x * 1.6, y: gaze.y * 1.1)
        }

        // 腮红：随情绪变淡；打盹时保持柔和的淡腮红
        let blushAlpha: CGFloat
        if dozing {
            blushAlpha = 0.35
        } else {
            switch mood {
            case .superHappy: blushAlpha = 0.85
            case .happy: blushAlpha = 0.60
            case .calm: blushAlpha = 0.45
            case .sad: blushAlpha = 0.15
            case .verySad: blushAlpha = 0
            }
        }
        if blushAlpha > 0 {
            palette.blush.withAlphaComponent(blushAlpha).setFill()
            NSBezierPath(ovalIn: NSRect(x: cx - 44, y: baseY + 44, width: 17, height: 10)).fill()
            NSBezierPath(ovalIn: NSRect(x: cx + 27, y: baseY + 44, width: 17, height: 10)).fill()
        }

        // 眼睛：打盹时是放松的闭眼弧线；否则随情绪换表情
        if dozing {
            for sx: CGFloat in [-24, 24] {
                let arc = NSBezierPath()
                arc.move(to: NSPoint(x: cx + sx - 8, y: baseY + 62))
                arc.curve(to: NSPoint(x: cx + sx + 8, y: baseY + 62),
                          controlPoint1: NSPoint(x: cx + sx - 4, y: baseY + 56),
                          controlPoint2: NSPoint(x: cx + sx + 4, y: baseY + 56))
                arc.lineWidth = 2.6
                arc.lineCapStyle = .round
                ink.setStroke()
                arc.stroke()
            }
        } else {
        switch mood {
        case .superHappy:
            // 笑成 ^ ^ 的月牙眼
            for sx: CGFloat in [-24, 24] {
                let arc = NSBezierPath()
                arc.move(to: NSPoint(x: cx + sx - 8, y: baseY + 60))
                arc.curve(to: NSPoint(x: cx + sx + 8, y: baseY + 60),
                          controlPoint1: NSPoint(x: cx + sx - 4, y: baseY + 71),
                          controlPoint2: NSPoint(x: cx + sx + 4, y: baseY + 71))
                arc.lineWidth = 2.8
                arc.lineCapStyle = .round
                ink.setStroke()
                arc.stroke()
            }
        case .verySad:
            // 闭眼向下弯 + 两滴泪
            for sx: CGFloat in [-24, 24] {
                let arc = NSBezierPath()
                arc.move(to: NSPoint(x: cx + sx - 8, y: baseY + 67))
                arc.curve(to: NSPoint(x: cx + sx + 8, y: baseY + 67),
                          controlPoint1: NSPoint(x: cx + sx - 4, y: baseY + 57),
                          controlPoint2: NSPoint(x: cx + sx + 4, y: baseY + 57))
                arc.lineWidth = 2.6
                arc.lineCapStyle = .round
                ink.setStroke()
                arc.stroke()
                drawTear(center: NSPoint(x: cx + sx - 1, y: baseY + 46), size: 7, color: palette.tear)
            }
        default:
            // 普通椭圆眼（会眨）；悲伤时眼神黯淡、眼睑略低
            let baseEyeHeight: CGFloat = (mood == .sad) ? 8.6 : 11.0
            let eyeHeight = max(1.6, baseEyeHeight * (1.0 - blink))
            for sx: CGFloat in [-24, 24] {
                let eyeRect = NSRect(x: cx + sx - 5.5,
                                     y: baseY + 62 - eyeHeight / 2 - (mood == .sad ? 1.5 : 0),
                                     width: 11, height: eyeHeight)
                ink.setFill()
                NSBezierPath(ovalIn: eyeRect).fill()
                if blink < 0.35 && mood != .sad {
                    // 眼睛高光：在眼白内再随视线偏移一点，增强「在看鼠标」的感觉
                    NSColor.white.setFill()
                    NSBezierPath(ovalIn: NSRect(x: cx + sx - 3.2 + gaze.x * 1.2,
                                                y: baseY + 65.2 + gaze.y * 0.9,
                                                width: 3.2, height: 3.2)).fill()
                }
            }
            if mood == .sad {
                drawTear(center: NSPoint(x: cx - 31, y: baseY + 47), size: 6, color: palette.tear)
            }
        }
        }

        // 鼻子
        let nose = NSBezierPath()
        nose.move(to: NSPoint(x: cx - 4, y: baseY + 55))
        nose.line(to: NSPoint(x: cx + 4, y: baseY + 55))
        nose.line(to: NSPoint(x: cx, y: baseY + 50))
        nose.close()
        nose.lineJoinStyle = .round
        palette.nose.setFill()
        nose.fill()

        // 嘴巴：打盹时是小而平缓的放松嘴型；否则随情绪变弧度
        let mouth = NSBezierPath()
        if dozing {
            mouth.move(to: NSPoint(x: cx - 5, y: baseY + 45))
            mouth.curve(to: NSPoint(x: cx + 5, y: baseY + 45),
                        controlPoint1: NSPoint(x: cx - 2, y: baseY + 42),
                        controlPoint2: NSPoint(x: cx + 2, y: baseY + 42))
            mouth.lineWidth = 2
        } else {
        switch mood {
        case .superHappy:
            // 大大的 U 形笑
            mouth.move(to: NSPoint(x: cx - 13, y: baseY + 47))
            mouth.curve(to: NSPoint(x: cx + 13, y: baseY + 47),
                        controlPoint1: NSPoint(x: cx - 7, y: baseY + 31),
                        controlPoint2: NSPoint(x: cx + 7, y: baseY + 31))
            mouth.lineWidth = 2.4
        case .happy:
            // 两段小弧的微笑（ω 形）
            mouth.move(to: NSPoint(x: cx - 9, y: baseY + 46))
            mouth.curve(to: NSPoint(x: cx, y: baseY + 42),
                        controlPoint1: NSPoint(x: cx - 4, y: baseY + 40),
                        controlPoint2: NSPoint(x: cx - 1, y: baseY + 40))
            mouth.curve(to: NSPoint(x: cx + 9, y: baseY + 46),
                        controlPoint1: NSPoint(x: cx + 1, y: baseY + 40),
                        controlPoint2: NSPoint(x: cx + 4, y: baseY + 40))
            mouth.lineWidth = 2.2
        case .calm:
            // 平缓的小弧
            mouth.move(to: NSPoint(x: cx - 7, y: baseY + 44))
            mouth.curve(to: NSPoint(x: cx + 7, y: baseY + 44),
                        controlPoint1: NSPoint(x: cx - 3, y: baseY + 40),
                        controlPoint2: NSPoint(x: cx + 3, y: baseY + 40))
            mouth.lineWidth = 2.2
        case .sad:
            // 向下弯的嘴角
            mouth.move(to: NSPoint(x: cx - 8, y: baseY + 42))
            mouth.curve(to: NSPoint(x: cx + 8, y: baseY + 42),
                        controlPoint1: NSPoint(x: cx - 4, y: baseY + 50),
                        controlPoint2: NSPoint(x: cx + 4, y: baseY + 50))
            mouth.lineWidth = 2.2
        case .verySad:
            // 更明显的哭丧嘴
            mouth.move(to: NSPoint(x: cx - 10, y: baseY + 40))
            mouth.curve(to: NSPoint(x: cx + 10, y: baseY + 40),
                        controlPoint1: NSPoint(x: cx - 5, y: baseY + 52),
                        controlPoint2: NSPoint(x: cx + 5, y: baseY + 52))
            mouth.lineWidth = 2.4
        }
        }
        mouth.lineCapStyle = .round
        ink.setStroke()
        mouth.stroke()
        NSGraphicsContext.restoreGraphicsState()

        if dozing {
            drawSleepZ(centerX: cx, baseY: baseY, ink: ink)
        }
    }

    /// 打盹时在头侧画两颗缓慢上下浮动的 z，随猫的绘制坐标系一起旋转
    private func drawSleepZ(centerX cx: CGFloat, baseY: CGFloat, ink: NSColor) {
        let float1 = MotionPolicy.floatOffset(reduceMotion: reduceMotionEnabled, time: time, speed: 2.2, amplitude: 2.5)
        let float2 = MotionPolicy.floatOffset(reduceMotion: reduceMotionEnabled, time: time, speed: 1.8, amplitude: 2.0, phase: .pi / 2)
        let attrs1: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 10, weight: .bold),
            .foregroundColor: ink.withAlphaComponent(0.70),
        ]
        NSAttributedString(string: "z", attributes: attrs1)
            .draw(at: NSPoint(x: cx + 54, y: baseY + 118 + float1))
        let attrs2: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 13, weight: .bold),
            .foregroundColor: ink.withAlphaComponent(0.85),
        ]
        NSAttributedString(string: "z", attributes: attrs2)
            .draw(at: NSPoint(x: cx + 67, y: baseY + 131 + float2))
    }

    private func drawBubble(text: String, alpha: CGFloat, centerX cx: CGFloat, bottomY: CGFloat, tailUp: Bool = false) {
        let baseFontSize: CGFloat = 15
        let maxTextWidth: CGFloat = 170
        let textColor = NSColor(calibratedRed: 0.29, green: 0.22, blue: 0.20, alpha: alpha)

        // 英文或较长提示自动缩小字号，保证气泡不超出 200×200 设计画布
        func measuredWidth(at size: CGFloat) -> CGFloat {
            let font = NSFont.systemFont(ofSize: size, weight: .semibold)
            return NSAttributedString(string: text, attributes: [.font: font]).size().width
        }
        var fontSize = baseFontSize
        let widthAtBase = measuredWidth(at: fontSize)
        if widthAtBase > maxTextWidth {
            fontSize = max(8, baseFontSize * maxTextWidth / widthAtBase)
        }

        let font = NSFont.systemFont(ofSize: fontSize, weight: .semibold)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: textColor
        ]
        let str = NSAttributedString(string: text, attributes: attrs)
        let textSize = str.size()
        let padX: CGFloat = 13
        let padY: CGFloat = 6
        let bw = textSize.width + padX * 2
        let bh = textSize.height + padY * 2
        let rect = NSRect(x: cx - bw / 2, y: bottomY, width: bw, height: bh)

        let bubble = NSBezierPath(roundedRect: rect, xRadius: bh / 2, yRadius: bh / 2)
        NSColor(calibratedWhite: 1.0, alpha: 0.95 * alpha).setFill()
        bubble.fill()

        // 小尖角：普通姿态朝下，顶部停靠时朝上指向猫
        let tip = NSBezierPath()
        if tailUp {
            tip.move(to: NSPoint(x: cx - 5, y: rect.maxY - 1))
            tip.line(to: NSPoint(x: cx, y: rect.maxY + 7))
            tip.line(to: NSPoint(x: cx + 5, y: rect.maxY - 1))
        } else {
            tip.move(to: NSPoint(x: cx - 5, y: rect.minY + 1))
            tip.line(to: NSPoint(x: cx, y: rect.minY - 7))
            tip.line(to: NSPoint(x: cx + 5, y: rect.minY + 1))
        }
        tip.close()
        tip.fill()

        str.draw(at: NSPoint(x: rect.minX + padX, y: rect.minY + padY))
    }
}


// MARK: - 设置窗口数据与动作桥接
extension PetView: PetSettingsDelegate {
    func settingsSnapshot() -> PetSettingsSnapshot {
        let shortVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.8.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
        let version = build.map { "\(shortVersion) (\($0))" } ?? shortVersion
        return PetSettingsSnapshot(
            mood: moodStore.mood,
            moodValue: Int(moodStore.value.rounded()),
            weeklyAutoEnabled: moodStore.weeklyScheduleEnabled,
            coat: coatTheme,
            hasCustomImages: !customPetImages.isEmpty,
            scale: scale,
            edgeSittingEnabled: WindowPrefs.loadEdgeSitting(),
            edgeClimbingEnabled: WindowPrefs.loadEdgeClimbing(),
            crawlSpeedMultiplier: crawlSpeedMultiplier,
            napEnabled: nap.isEnabled,
            napThreshold: nap.threshold,
            pomodoroPhase: pomodoro.phase,
            pomodoroIsPaused: pomodoro.isPaused,
            pomodoroRemaining: pomodoro.formattedRemaining,
            sittingEnabled: sittingReminder.isEnabled,
            sittingRemaining: sittingReminder.formattedRemaining,
            sittingInterval: sittingReminder.interval,
            languageSetting: LanguageStore.shared.setting,
            appVersion: version,
            systemNotificationsEnabled: SystemNotificationPrefs.loadEnabled() && !notificationDenied,
            systemNotificationsPending: notificationRequestPending,
            systemNotificationsDenied: notificationDenied
        )
    }

    func settingsSetWeeklySchedule(_ enabled: Bool) {
        moodStore.setWeeklyScheduleEnabled(enabled)
    }

    func settingsSetMood(_ mood: Mood) {
        moodStore.set(mood.midValue)
    }

    func settingsSetCoat(_ coat: CoatTheme) {
        setCoat(coat)
    }

    func settingsUseBuiltInCat() {
        restoreBuiltInCat()
    }

    func settingsLoadCustomImageLibrary() -> CustomPetImageLibrary {
        CustomPetImageStore.loadLibrary()
    }

    func settingsPersistCustomImageItems(_ items: [CustomPetImageLibraryItem]) -> Bool {
        CustomPetImageStore.addItems(items)
    }

    func settingsSaveCustomImageLibrary(_ library: CustomPetImageLibrary) -> Bool {
        guard CustomPetImageStore.saveLibrary(library) else { return false }
        let assets = CustomPetImageStore.loadSavedAssets()
        customPetImages = assets.images
        customPetAnimations = assets.animations
        showBubble(Strings.current.customImageAppliedBubble)
        notifyAccessibilityStateChanged()
        return true
    }

    func settingsSetSystemNotificationsEnabled(_ enabled: Bool) {
        guard enabled else {
            notificationRequestID = UUID()
            notificationRequestPending = false
            notificationDenied = false
            SystemNotificationPrefs.saveEnabled(false)
            settingsController?.refresh()
            return
        }
        guard !SystemNotificationPrefs.loadEnabled() else { return }
        let token = UUID()
        notificationRequestID = token
        notificationRequestPending = true
        notificationDenied = false
        SystemNotificationManager.shared.requestAuthorization { [weak self] granted in
            guard let self, self.notificationRequestID == token else { return }
            self.notificationRequestPending = false
            self.notificationDenied = !granted
            SystemNotificationPrefs.saveEnabled(granted)
            self.settingsController?.refresh()
        }
    }

    func settingsSetScale(_ scale: CGFloat) {
        setScale(scale)
    }

    func settingsSetEdgeSitting(_ enabled: Bool) {
        setEdgeSitting(enabled)
    }

    func settingsSetEdgeClimbing(_ enabled: Bool) {
        setEdgeClimbing(enabled)
    }

    func settingsSetCrawlSpeed(_ multiplier: CGFloat) {
        setCrawlSpeed(multiplier)
    }

    func settingsSetNapEnabled(_ enabled: Bool) {
        setNapEnabled(enabled)
    }

    func settingsSetNapThreshold(_ seconds: TimeInterval) {
        setNapThreshold(seconds)
    }

    func settingsPomodoroStart() {
        beginPomodoro()
    }

    func settingsPomodoroTogglePause() {
        togglePomodoroPauseState()
    }

    func settingsPomodoroSkip() {
        skipPomodoroPhase()
    }

    func settingsPomodoroRestart() {
        restartPomodoroFocus()
    }

    func settingsPomodoroStop() {
        stopPomodoroTimer()
    }

    func settingsSetSittingEnabled(_ enabled: Bool) {
        setSittingReminderEnabled(enabled)
    }

    func settingsSetSittingInterval(_ seconds: TimeInterval) {
        setSittingReminderInterval(seconds)
    }

    func settingsSittingSnooze() {
        snoozeSittingReminderNow()
    }

    func settingsSittingReset() {
        resetSittingReminderTimer()
    }

    func settingsSittingTest() {
        testSittingReminderNow()
    }

    func settingsSetLanguage(_ language: AppLanguage) {
        setLanguage(language)
    }

    func settingsResetPosition() {
        resetPosition()
    }
}
