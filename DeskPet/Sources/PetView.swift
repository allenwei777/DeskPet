import AppKit

final class PetView: NSView {
    // MARK: - 动画状态
    private var timer: Timer?
    private var tickCount = 0
    private var time: CGFloat = 0
    private var blink: CGFloat = 0            // 0 = 睁眼，1 = 闭眼
    private var blinking = false
    private var blinkTimer: Timer?
    private var jumpY: CGFloat = 0
    private var jumpVel: CGFloat = 0
    private var jumping = false
    private var bubbleText = ""
    private var bubbleAlpha: CGFloat = 0
    private var lastReactAt: TimeInterval = 0

    // MARK: - 情绪
    private let moodStore = MoodStore.shared

    // MARK: - 大小（1.0 = 标准 200×200 设计尺寸）
    var scale: CGFloat = 1.0

    /// 当前停靠的屏幕边缘；nil 表示自由悬浮
    var seatEdge: SeatEdge? {
        didSet { needsDisplay = true }
    }

    private let scalePresets: [(title: String, scale: CGFloat)] = [
        ("超小 50%", 0.5),
        ("小 70%", 0.7),
        ("标准 100%", 1.0),
        ("大 140%", 1.4),
        ("超大 180%", 1.8),
    ]

    // MARK: - 拖拽状态
    private var dragStartMouse = NSPoint.zero
    private var dragStartOrigin = NSPoint.zero
    private var dragging = false

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        moodStore.onMoodChange = { [weak self] _, newMood in
            self?.showBubble(newMood.bubbles.randomElement() ?? newMood.title)
        }
        startAnimation()
        scheduleBlink()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - 动画循环

    private func startAnimation() {
        let t = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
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
        time += 1.0 / 30.0
        tickCount += 1
        if tickCount % 30 == 0 {
            moodStore.tickDecay()
        }

        let blinkTarget: CGFloat = blinking ? 1 : 0
        blink += (blinkTarget - blink) * 0.55

        if jumping {
            jumpY += jumpVel
            jumpVel -= 1.05
            if jumpY <= 0 {
                jumpY = 0
                jumpVel = 0
                jumping = false
            }
        }

        if bubbleAlpha > 0 {
            bubbleAlpha -= 0.016
            if bubbleAlpha < 0 { bubbleAlpha = 0 }
        }

        needsDisplay = true
    }

    // MARK: - 鼠标事件

    override func mouseDown(with event: NSEvent) {
        dragStartMouse = NSEvent.mouseLocation
        dragStartOrigin = window?.frame.origin ?? .zero
        dragging = false
    }

    override func mouseDragged(with event: NSEvent) {
        let now = NSEvent.mouseLocation
        let dx = now.x - dragStartMouse.x
        let dy = now.y - dragStartMouse.y
        if abs(dx) > 1 || abs(dy) > 1 {
            dragging = true
            // 拖离边缘：立刻恢复自由悬浮姿态
            if seatEdge != nil {
                seatEdge = nil
                WindowPrefs.saveSeatEdge(nil)
            }
        }
        window?.setFrameOrigin(NSPoint(x: dragStartOrigin.x + dx, y: dragStartOrigin.y + dy))
    }

    override func mouseUp(with event: NSEvent) {
        if dragging {
            // 松手后：开启了坐边缘就尝试吸附，否则记住当前位置，下次启动回到这里
            if !snapToEdgeIfNeeded() {
                if let origin = window?.frame.origin {
                    WindowPrefs.saveOrigin(origin)
                }
            }
        } else {
            react()
        }
    }

    /// 靠近当前屏幕可见区域的底部或顶部边缘时吸附并切换坐姿
    @discardableResult
    private func snapToEdgeIfNeeded() -> Bool {
        guard WindowPrefs.loadEdgeSitting(), let window = window else { return false }
        let frame = window.frame
        guard let screen = screenContaining(frame),
              let snap = WindowPrefs.snapPosition(frame: frame, visibleFrame: screen.visibleFrame) else {
            if seatEdge != nil {
                seatEdge = nil
                WindowPrefs.saveSeatEdge(nil)
            }
            return false
        }
        seatEdge = snap.edge
        window.setFrameOrigin(snap.origin)
        WindowPrefs.saveOrigin(snap.origin)
        WindowPrefs.saveSeatEdge(snap.edge)
        return true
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

    /// 大小变化后，如果正在坐边缘，就重新贴紧同一条边缘
    private func anchorToSeatEdgeIfNeeded() {
        guard let edge = seatEdge, let window = window, let screen = screenContaining(window.frame) else { return }
        let origin = WindowPrefs.originFor(edge: edge, frame: window.frame, visibleFrame: screen.visibleFrame)
        window.setFrameOrigin(origin)
        WindowPrefs.saveOrigin(origin)
        WindowPrefs.saveSeatEdge(edge)
    }

    override func rightMouseDown(with event: NSEvent) {
        let menu = NSMenu()

        // 当前情绪展示（不可点击）
        let autoTag = moodStore.weeklyScheduleEnabled ? "（每日自动）" : ""
        let moodItem = NSMenuItem(title: "心情：\(moodStore.mood.title) · \(Int(moodStore.value.rounded()))/100\(autoTag)",
                                  action: nil, keyEquivalent: "")
        moodItem.isEnabled = false
        menu.addItem(moodItem)

        // 每日自动情绪开关：按星期决定当天档位
        let weeklyItem = NSMenuItem(title: "每日自动情绪（按星期）",
                                    action: #selector(toggleWeeklySchedule(_:)), keyEquivalent: "")
        weeklyItem.target = self
        weeklyItem.state = moodStore.weeklyScheduleEnabled ? .on : .off
        menu.addItem(weeklyItem)

        // 坐屏幕边缘：默认关闭，主动开启后松手靠近屏幕底/顶部才会吸附
        let edgeItem = NSMenuItem(title: "坐屏幕边缘（底部 / 顶部）",
                                  action: #selector(toggleEdgeSitting(_:)), keyEquivalent: "")
        edgeItem.target = self
        edgeItem.state = WindowPrefs.loadEdgeSitting() ? .on : .off
        menu.addItem(edgeItem)
        menu.addItem(.separator())

        let petItem = NSMenuItem(title: "摸摸头", action: #selector(react), keyEquivalent: "")
        petItem.target = self
        menu.addItem(petItem)

        // 调试：直接切五档，方便验收各档表情
        let debugItem = NSMenuItem(title: "切换情绪（测试）", action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        for m in Mood.allCases.reversed() {   // 从超级快乐到非常悲伤
            let item = NSMenuItem(title: m.title, action: #selector(debugSetMood(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = m.rawValue
            item.state = (m == moodStore.mood) ? .on : .off
            submenu.addItem(item)
        }
        debugItem.submenu = submenu
        menu.addItem(debugItem)

        // 大小子菜单
        let sizeItem = NSMenuItem(title: "大小", action: nil, keyEquivalent: "")
        let sizeMenu = NSMenu()
        for preset in scalePresets {
            let item = NSMenuItem(title: preset.title, action: #selector(changeScale(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = Double(preset.scale)
            item.state = abs(preset.scale - scale) < 0.001 ? .on : .off
            sizeMenu.addItem(item)
        }
        sizeItem.submenu = sizeMenu
        menu.addItem(sizeItem)

        let resetItem = NSMenuItem(title: "重置位置（右下角）", action: #selector(resetPosition), keyEquivalent: "")
        resetItem.target = self
        menu.addItem(resetItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "退出", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        NSMenu.popUpContextMenu(menu, with: event, for: self)
    }

    @objc private func react() {
        // 0.35s 冷却，防连点刷情绪
        let now = Date().timeIntervalSinceReferenceDate
        guard now - lastReactAt >= 0.35 else { return }
        lastReactAt = now

        let before = moodStore.mood
        moodStore.add(6)
        let after = moodStore.mood

        if !jumping {
            jumping = true
            switch after {
            case .superHappy: jumpVel = 5.6
            case .happy: jumpVel = 4.6
            case .calm: jumpVel = 4.2
            case .sad: jumpVel = 2.6
            case .verySad: jumpVel = 1.6
            }
        }
        // 档位刚变化时，onMoodChange 已经冒过气泡，不再覆盖
        if after == before {
            showBubble(after.bubbles.randomElement() ?? "喵~")
        }
    }

    @objc private func debugSetMood(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? Int, let m = Mood(rawValue: raw) else { return }
        moodStore.set(m.midValue)
    }

    @objc private func toggleWeeklySchedule(_ sender: NSMenuItem) {
        moodStore.setWeeklyScheduleEnabled(!moodStore.weeklyScheduleEnabled)
    }

    @objc private func toggleEdgeSitting(_ sender: NSMenuItem) {
        let enabled = !WindowPrefs.loadEdgeSitting()
        WindowPrefs.saveEdgeSitting(enabled)
        if enabled {
            // 开启时如果正好就在边缘附近，立即吸附给用户反馈
            snapToEdgeIfNeeded()
        } else if seatEdge != nil {
            // 关闭时从边缘释放，保持当前位置不变
            seatEdge = nil
            WindowPrefs.saveSeatEdge(nil)
            if let origin = window?.frame.origin {
                WindowPrefs.saveOrigin(origin)
            }
        }
    }

    @objc private func changeScale(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? Double else { return }
        setScale(CGFloat(raw))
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
    }

    // MARK: - 绘制

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current else { return }
        ctx.cgContext.clear(bounds)
        // 绘制全部按 200×200 设计坐标，整体按 scale 缩放
        ctx.cgContext.scaleBy(x: scale, y: scale)

        let cx = WindowPrefs.designSize.width / 2
        let hangingTop = seatEdge == .top
        let seatedBottom = seatEdge == .bottom
        let baseY: CGFloat = (seatedBottom ? 10 : 22) + jumpY

        // 情绪影响呼吸节奏：开心时快些，难过时慢些
        let breatheSpeed: CGFloat
        switch moodStore.mood {
        case .superHappy: breatheSpeed = 2.2
        case .happy: breatheSpeed = 1.7
        case .calm: breatheSpeed = 1.5
        case .sad: breatheSpeed = 1.1
        case .verySad: breatheSpeed = 0.8
        }
        let breathe = 1.0 + sin(time * breatheSpeed) * 0.013

        if hangingTop {
            // 顶部边缘：猫用两只前爪扒住屏幕顶部边缘，身体自然垂在下方，表情保持正向可读
            let hangBaseY: CGFloat = 36
            ctx.saveGraphicsState()
            ctx.cgContext.translateBy(x: cx, y: hangBaseY)
            ctx.cgContext.scaleBy(x: 1, y: breathe)
            ctx.cgContext.translateBy(x: -cx, y: -hangBaseY)
            drawCat(centerX: cx, baseY: hangBaseY, seated: false, hanging: true)
            ctx.restoreGraphicsState()
        } else {
            ctx.saveGraphicsState()
            // 以底部中心为锚点做呼吸缩放
            ctx.cgContext.translateBy(x: cx, y: baseY)
            ctx.cgContext.scaleBy(x: 1, y: breathe)
            ctx.cgContext.translateBy(x: -cx, y: -baseY)
            drawCat(centerX: cx, baseY: baseY, seated: seatedBottom)
            if moodStore.mood == .superHappy {
                // 超级快乐：头两侧飘小爱心
                drawHeart(at: NSPoint(x: cx - 86, y: baseY + 112 + sin(time * 3) * 5), size: 14)
                drawHeart(at: NSPoint(x: cx + 80, y: baseY + 98 + cos(time * 2.6) * 5), size: 11)
            }
            ctx.restoreGraphicsState()
        }

        if bubbleAlpha > 0 {
            if hangingTop {
                // 扒在顶部时气泡放在猫下方，尖角朝上
                drawBubble(text: bubbleText, alpha: bubbleAlpha, centerX: cx, bottomY: 2, tailUp: true)
            } else {
                drawBubble(text: bubbleText, alpha: bubbleAlpha, centerX: cx, bottomY: baseY + 146)
            }
        }
    }

    private func drawHeart(at point: NSPoint, size: CGFloat) {
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: size),
            .foregroundColor: NSColor(calibratedRed: 1.0, green: 0.45, blue: 0.55, alpha: 0.9)
        ]
        NSAttributedString(string: "♥", attributes: attrs).draw(at: point)
    }

    private func drawTear(center: NSPoint, size: CGFloat) {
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
        NSColor(calibratedRed: 0.45, green: 0.72, blue: 1.0, alpha: 0.92).setFill()
        p.fill()
    }

    private func drawCat(centerX cx: CGFloat, baseY: CGFloat, seated: Bool = false, hanging: Bool = false) {
        let mood = moodStore.mood
        let outline = NSColor(calibratedRed: 0.29, green: 0.22, blue: 0.20, alpha: 1)
        let fur = NSColor(calibratedRed: 1.0, green: 0.97, blue: 0.93, alpha: 1)
        let earInner = NSColor(calibratedRed: 1.0, green: 0.78, blue: 0.82, alpha: 1)
        let ink = NSColor(calibratedRed: 0.16, green: 0.13, blue: 0.12, alpha: 1)

        // 顶部停靠：两只小爪子扒在窗口顶部（屏幕边缘），短手臂藏在耳朵后面
        if hanging {
            for side: CGFloat in [-1, 1] {
                // 短手臂：从肩膀向上伸到顶部，尽量藏在耳朵和身体后面
                let arm = NSBezierPath()
                arm.move(to: NSPoint(x: cx + side * 44, y: baseY + 96))
                arm.curve(to: NSPoint(x: cx + side * 42, y: 182),
                          controlPoint1: NSPoint(x: cx + side * 62, y: baseY + 126),
                          controlPoint2: NSPoint(x: cx + side * 56, y: 166))
                arm.lineWidth = 16
                arm.lineCapStyle = .round
                outline.setStroke()
                arm.stroke()
                arm.lineWidth = 11
                fur.setStroke()
                arm.stroke()

                // 搭在顶部边缘的爪子：位置在耳朵外侧上方，圆润一点
                let pawW: CGFloat = 30
                let pawH: CGFloat = 16
                let pawX: CGFloat = side < 0 ? cx - 60 : cx + 30
                let pawRect = NSRect(x: pawX, y: 180, width: pawW, height: pawH)
                let paw = NSBezierPath(roundedRect: pawRect, xRadius: 8, yRadius: 8)
                fur.setFill()
                paw.fill()
                outline.setStroke()
                paw.lineWidth = 2.6
                paw.stroke()
                let toe = NSBezierPath()
                toe.move(to: NSPoint(x: pawX + 10, y: 183))
                toe.line(to: NSPoint(x: pawX + 10, y: 189))
                toe.move(to: NSPoint(x: pawX + 20, y: 183))
                toe.line(to: NSPoint(x: pawX + 20, y: 189))
                toe.lineWidth = 2
                toe.lineCapStyle = .round
                outline.setStroke()
                toe.stroke()
            }
        }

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
        fur.setStroke()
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
        for e in [leftEar, rightEar] {
            fur.setFill()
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
        outline.setStroke()
        body.lineWidth = 3
        body.stroke()

        // 肚皮浅色块
        let belly = NSBezierPath(ovalIn: NSRect(x: cx - 30, y: baseY + 6, width: 60, height: 46))
        NSColor(calibratedWhite: 1.0, alpha: 0.75).setFill()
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

        // 腮红：随情绪变淡
        let blushAlpha: CGFloat
        switch mood {
        case .superHappy: blushAlpha = 0.85
        case .happy: blushAlpha = 0.60
        case .calm: blushAlpha = 0.45
        case .sad: blushAlpha = 0.15
        case .verySad: blushAlpha = 0
        }
        if blushAlpha > 0 {
            NSColor(calibratedRed: 1.0, green: 0.58, blue: 0.64, alpha: blushAlpha).setFill()
            NSBezierPath(ovalIn: NSRect(x: cx - 44, y: baseY + 44, width: 17, height: 10)).fill()
            NSBezierPath(ovalIn: NSRect(x: cx + 27, y: baseY + 44, width: 17, height: 10)).fill()
        }

        // 眼睛：随情绪换表情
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
                drawTear(center: NSPoint(x: cx + sx - 1, y: baseY + 46), size: 7)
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
                    // 眼睛高光
                    NSColor.white.setFill()
                    NSBezierPath(ovalIn: NSRect(x: cx + sx - 3.2, y: baseY + 65.2,
                                                width: 3.2, height: 3.2)).fill()
                }
            }
            if mood == .sad {
                drawTear(center: NSPoint(x: cx - 31, y: baseY + 47), size: 6)
            }
        }

        // 鼻子
        let nose = NSBezierPath()
        nose.move(to: NSPoint(x: cx - 4, y: baseY + 55))
        nose.line(to: NSPoint(x: cx + 4, y: baseY + 55))
        nose.line(to: NSPoint(x: cx, y: baseY + 50))
        nose.close()
        nose.lineJoinStyle = .round
        NSColor(calibratedRed: 0.95, green: 0.55, blue: 0.60, alpha: 1).setFill()
        nose.fill()

        // 嘴巴：随情绪变弧度
        let mouth = NSBezierPath()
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
        mouth.lineCapStyle = .round
        outline.setStroke()
        mouth.stroke()
    }

    private func drawBubble(text: String, alpha: CGFloat, centerX cx: CGFloat, bottomY: CGFloat, tailUp: Bool = false) {
        let font = NSFont.systemFont(ofSize: 15, weight: .semibold)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor(calibratedRed: 0.29, green: 0.22, blue: 0.20, alpha: alpha)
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
