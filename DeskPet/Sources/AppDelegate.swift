import AppKit
import UserNotifications

final class PetWindow: NSWindow {
    // 无边框窗口默认不接受点击，重写后鼠标事件才能进来
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

/// 宠物停靠的屏幕边缘：上 / 下 / 左 / 右（四个方向都用同一套坐姿，按方向旋转）
enum SeatEdge: String {
    case bottom
    case top
    case left
    case right
}

/// 蠕动速度档位（显示文案由 Strings 按当前语言生成）
struct CrawlSpeedPreset {
    let multiplier: CGFloat
}

/// 窗口大小与位置的持久化
enum WindowPrefs {
    /// 绘制用的设计坐标系：所有绘制都基于 200×200，窗口大小 = 200 × scale
    static let designSize = NSSize(width: 200, height: 200)
    static let defaultScale: CGFloat = 1.0
    /// 大小菜单与设置窗口共用的档位
    static let scalePresets: [CGFloat] = [0.5, 0.7, 1.0, 1.4, 1.8]

    private static let scaleKey = "deskpet.window.scale"
    private static let originXKey = "deskpet.window.origin.x"
    private static let originYKey = "deskpet.window.origin.y"
    private static let edgeSittingKey = "deskpet.window.edgeSitting"
    private static let edgeClimbingKey = "deskpet.window.edgeClimbing"
    private static let gazeFollowKey = "deskpet.window.gazeFollow"
    private static let seatEdgeKey = "deskpet.window.seatEdge"
    private static let crawlSpeedMultiplierKey = "deskpet.window.crawlSpeedMultiplier"
    private static let sittingReminderEnabledKey = "deskpet.reminder.enabled"
    private static let sittingReminderIntervalKey = "deskpet.reminder.interval"

    /// 停靠边缘的吸附阈值（单位：屏幕点）
    static let snapThreshold: CGFloat = 36
    /// 沿边缘蠕动攀爬的标准基准速度上限（单位：屏幕点/秒），实际速度 = 基准 × 倍率
    static let crawlBaseSpeed: CGFloat = 22
    static let defaultCrawlSpeedMultiplier: CGFloat = 1.0
    static let minCrawlSpeedMultiplier: CGFloat = 0.3
    static let maxCrawlSpeedMultiplier: CGFloat = 3.0
    /// 右键菜单提供的速度档位
    static let crawlSpeedPresets: [CrawlSpeedPreset] = [
        CrawlSpeedPreset(multiplier: 0.6),
        CrawlSpeedPreset(multiplier: 1.0),
        CrawlSpeedPreset(multiplier: 1.5),
        CrawlSpeedPreset(multiplier: 2.0),
    ]

    static func loadScale() -> CGFloat {
        let d = UserDefaults.standard
        guard d.object(forKey: scaleKey) != nil else { return defaultScale }
        let s = CGFloat(d.double(forKey: scaleKey))
        return (s >= 0.5 && s <= 2.0) ? s : defaultScale
    }

    static func saveScale(_ s: CGFloat) {
        UserDefaults.standard.set(Double(s), forKey: scaleKey)
    }

    static func defaultOrigin(for size: NSSize) -> NSPoint {
        let visible = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        return NSPoint(x: visible.maxX - size.width - 40, y: visible.minY + 40)
    }

    /// 读取保存的位置；窗口至少有一部分落在某个屏幕可见区域内才算有效
    static func loadOrigin(for size: NSSize) -> NSPoint? {
        let d = UserDefaults.standard
        guard d.object(forKey: originXKey) != nil, d.object(forKey: originYKey) != nil else { return nil }
        let origin = NSPoint(x: d.double(forKey: originXKey), y: d.double(forKey: originYKey))
        let rect = NSRect(origin: origin, size: size)
        let onScreen = NSScreen.screens.contains { $0.visibleFrame.intersects(rect) }
        return onScreen ? origin : nil
    }

    static func saveOrigin(_ origin: NSPoint) {
        let d = UserDefaults.standard
        d.set(Double(origin.x), forKey: originXKey)
        d.set(Double(origin.y), forKey: originYKey)
    }

    /// 鼠标靠近时眼神跟随：默认开启；仅本机读取指针位置，不监听输入、不需要系统权限
    static func loadGazeFollow() -> Bool {
        let d = UserDefaults.standard
        guard d.object(forKey: gazeFollowKey) != nil else { return true }
        return d.bool(forKey: gazeFollowKey)
    }

    static func saveGazeFollow(_ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: gazeFollowKey)
    }

    /// 坐屏幕边缘：默认关闭，需用户在右键菜单主动开启
    static func loadEdgeSitting() -> Bool {
        UserDefaults.standard.bool(forKey: edgeSittingKey)
    }

    static func saveEdgeSitting(_ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: edgeSittingKey)
    }

    static func loadSeatEdge() -> SeatEdge? {
        guard let raw = UserDefaults.standard.string(forKey: seatEdgeKey) else { return nil }
        return SeatEdge(rawValue: raw)
    }

    static func saveSeatEdge(_ edge: SeatEdge?) {
        if let edge = edge {
            UserDefaults.standard.set(edge.rawValue, forKey: seatEdgeKey)
        } else {
            UserDefaults.standard.removeObject(forKey: seatEdgeKey)
        }
    }

    /// 沿屏幕边缘蠕动攀爬：默认关闭，需用户在右键菜单主动开启
    static func loadEdgeClimbing() -> Bool {
        UserDefaults.standard.bool(forKey: edgeClimbingKey)
    }

    static func saveEdgeClimbing(_ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: edgeClimbingKey)
    }

    /// 蠕动速度倍率：默认 1×，持久化并限制在 0.3×～3× 之间
    static func loadCrawlSpeedMultiplier() -> CGFloat {
        let d = UserDefaults.standard
        guard d.object(forKey: crawlSpeedMultiplierKey) != nil else { return defaultCrawlSpeedMultiplier }
        let m = CGFloat(d.double(forKey: crawlSpeedMultiplierKey))
        guard m >= minCrawlSpeedMultiplier && m <= maxCrawlSpeedMultiplier else { return defaultCrawlSpeedMultiplier }
        return m
    }

    static func saveCrawlSpeedMultiplier(_ multiplier: CGFloat) {
        let clamped = min(max(multiplier, minCrawlSpeedMultiplier), maxCrawlSpeedMultiplier)
        UserDefaults.standard.set(Double(clamped), forKey: crawlSpeedMultiplierKey)
    }

    /// 久坐提醒：默认关闭，需用户在右键菜单主动开启
    static func loadSittingReminderEnabled() -> Bool {
        UserDefaults.standard.bool(forKey: sittingReminderEnabledKey)
    }

    static func saveSittingReminderEnabled(_ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: sittingReminderEnabledKey)
    }

    /// 久坐提醒间隔（秒）：默认 60 分钟；越界值回退默认，保存时夹取到允许范围
    static func loadSittingReminderInterval() -> TimeInterval {
        let d = UserDefaults.standard
        guard d.object(forKey: sittingReminderIntervalKey) != nil else {
            return SittingReminderState.defaultInterval
        }
        let seconds = d.double(forKey: sittingReminderIntervalKey)
        guard seconds >= SittingReminderState.minInterval,
              seconds <= SittingReminderState.maxInterval else {
            return SittingReminderState.defaultInterval
        }
        return seconds
    }

    static func saveSittingReminderInterval(_ seconds: TimeInterval) {
        let clamped = SittingReminderState.clampInterval(seconds)
        UserDefaults.standard.set(Double(clamped), forKey: sittingReminderIntervalKey)
    }

    /// 把窗口原点夹在指定屏幕的可见区域内（分辨率变化、拔掉显示器后避免宠物留在屏幕外）
    static func clampedOrigin(origin: NSPoint, size: NSSize, visibleFrame: NSRect) -> NSPoint {
        let maxX = max(visibleFrame.minX, visibleFrame.maxX - size.width)
        let maxY = max(visibleFrame.minY, visibleFrame.maxY - size.height)
        return NSPoint(x: min(max(origin.x, visibleFrame.minX), maxX),
                       y: min(max(origin.y, visibleFrame.minY), maxY))
    }

    /// 让窗口贴到指定屏幕边缘（另一个方向夹在可见区域内），返回吸附后的窗口坐标
    static func originFor(edge: SeatEdge, frame: NSRect, visibleFrame: NSRect) -> NSPoint {
        let clamped = clampedOrigin(origin: frame.origin, size: frame.size, visibleFrame: visibleFrame)
        switch edge {
        case .bottom: return NSPoint(x: clamped.x, y: visibleFrame.minY)
        case .top: return NSPoint(x: clamped.x, y: visibleFrame.maxY - frame.height)
        case .left: return NSPoint(x: visibleFrame.minX, y: clamped.y)
        case .right: return NSPoint(x: visibleFrame.maxX - frame.width, y: clamped.y)
        }
    }

    /// 松手时检测窗口是否靠近某个屏幕的上 / 下 / 左 / 右可见边缘；靠近则返回吸附位置与对应边缘
    /// 使用 visibleFrame（已避开菜单栏与 Dock），多个屏幕各自独立计算。
    /// 窗口拖到边缘外（例如越过 Dock 区、菜单栏区或屏幕侧边）仍视为已到达该边缘，距离记 0，
    /// 这样用户把猫拖到屏幕最底部/最顶部/最左侧/最右侧松手都能吸附，而不是要求精确停在可见区域边界上。
    static func snapPosition(frame: NSRect, visibleFrame: NSRect,
                             threshold: CGFloat = snapThreshold) -> (origin: NSPoint, edge: SeatEdge)? {
        // 对每条边：在可见区域内时算到边的距离；已经跨过边时记 0；完全跑到外侧时算到最近边界的距离
        let dBottom = frame.minY >= visibleFrame.minY
            ? frame.minY - visibleFrame.minY
            : max(0, visibleFrame.minY - frame.maxY)
        let dTop = frame.maxY <= visibleFrame.maxY
            ? visibleFrame.maxY - frame.maxY
            : max(0, frame.minY - visibleFrame.maxY)
        let dLeft = frame.minX >= visibleFrame.minX
            ? frame.minX - visibleFrame.minX
            : max(0, visibleFrame.minX - frame.maxX)
        let dRight = frame.maxX <= visibleFrame.maxX
            ? visibleFrame.maxX - frame.maxX
            : max(0, frame.minX - visibleFrame.maxX)

        let candidates: [(edge: SeatEdge, distance: CGFloat)] = [
            (.bottom, dBottom), (.top, dTop), (.left, dLeft), (.right, dRight),
        ]
        guard let best = candidates.min(by: { $0.distance < $1.distance }),
              best.distance <= threshold else { return nil }
        return (originFor(edge: best.edge, frame: frame, visibleFrame: visibleFrame), best.edge)
    }

    /// 找到窗口最近的屏幕边缘并返回吸附后的位置（不设阈值，用于开启蠕动时立即给出反馈）
    static func nearestEdgePosition(frame: NSRect, visibleFrame: NSRect) -> (origin: NSPoint, edge: SeatEdge) {
        var bestEdge: SeatEdge = .bottom
        var bestOrigin = originFor(edge: .bottom, frame: frame, visibleFrame: visibleFrame)
        var bestDistance = CGFloat.greatestFiniteMagnitude
        for edge in [SeatEdge.bottom, .top, .left, .right] {
            let origin = originFor(edge: edge, frame: frame, visibleFrame: visibleFrame)
            let distance = hypot(origin.x - frame.minX, origin.y - frame.minY)
            if distance < bestDistance {
                bestDistance = distance
                bestEdge = edge
                bestOrigin = origin
            }
        }
        return (bestOrigin, bestEdge)
    }

    /// 顺时针绕屏幕可见区域边缘前进一小步（蠕动攀爬用）：到角落后切换到下一条边，不原路折返。
    /// 真正的视觉顺时针：底边向左 → 左边向上 → 顶边向右 → 右边向下 → 回到底边。
    static func advanceAroundPerimeter(origin: NSPoint, edge: SeatEdge, distance: CGFloat,
                                       size: NSSize, visibleFrame: NSRect) -> (origin: NSPoint, edge: SeatEdge) {
        let step = abs(distance)
        switch edge {
        case .bottom:
            let minX = visibleFrame.minX
            let x = origin.x - step
            if x <= minX {
                let corner = NSRect(origin: NSPoint(x: minX, y: origin.y), size: size)
                return (originFor(edge: .left, frame: corner, visibleFrame: visibleFrame), .left)
            }
            return (originFor(edge: .bottom, frame: NSRect(origin: NSPoint(x: x, y: origin.y), size: size),
                              visibleFrame: visibleFrame), .bottom)
        case .left:
            let maxY = max(visibleFrame.minY, visibleFrame.maxY - size.height)
            let y = origin.y + step
            if y >= maxY {
                let corner = NSRect(origin: NSPoint(x: origin.x, y: maxY), size: size)
                return (originFor(edge: .top, frame: corner, visibleFrame: visibleFrame), .top)
            }
            return (originFor(edge: .left, frame: NSRect(origin: NSPoint(x: origin.x, y: y), size: size),
                              visibleFrame: visibleFrame), .left)
        case .top:
            let maxX = max(visibleFrame.minX, visibleFrame.maxX - size.width)
            let x = origin.x + step
            if x >= maxX {
                let corner = NSRect(origin: NSPoint(x: maxX, y: origin.y), size: size)
                return (originFor(edge: .right, frame: corner, visibleFrame: visibleFrame), .right)
            }
            return (originFor(edge: .top, frame: NSRect(origin: NSPoint(x: x, y: origin.y), size: size),
                              visibleFrame: visibleFrame), .top)
        case .right:
            let minY = visibleFrame.minY
            let y = origin.y - step
            if y <= minY {
                let corner = NSRect(origin: NSPoint(x: origin.x, y: minY), size: size)
                return (originFor(edge: .bottom, frame: corner, visibleFrame: visibleFrame), .bottom)
            }
            return (originFor(edge: .right, frame: NSRect(origin: NSPoint(x: origin.x, y: y), size: size),
                              visibleFrame: visibleFrame), .right)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var window: PetWindow?
    private var petView: PetView?
    private var screenObserver: NSObjectProtocol?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let scale = WindowPrefs.loadScale()
        let size = NSSize(width: WindowPrefs.designSize.width * scale,
                          height: WindowPrefs.designSize.height * scale)
        let loadedOrigin = WindowPrefs.loadOrigin(for: size)
        let origin = loadedOrigin ?? WindowPrefs.defaultOrigin(for: size)

        let window = PetWindow(contentRect: NSRect(origin: origin, size: size),
                               styleMask: [.borderless],
                               backing: .buffered,
                               defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        window.isReleasedWhenClosed = false

        let petView = PetView(frame: NSRect(origin: .zero, size: size))
        petView.scale = scale
        // 上次退出时如果是贴靠边缘的状态，且贴靠/蠕动功能仍开启、位置仍然有效，就恢复停靠姿态
        if loadedOrigin != nil, WindowPrefs.loadEdgeSitting() || WindowPrefs.loadEdgeClimbing() {
            petView.seatEdge = WindowPrefs.loadSeatEdge()
        }
        window.contentView = petView
        window.makeKeyAndOrderFront(nil)
        petView.resumeEdgeMotionIfEnabled()

        self.window = window
        self.petView = petView
        // 允许应用在前台时也显示系统通知横幅（仅用户开启系统通知后才会发送）
        UNUserNotificationCenter.current().delegate = self
        // 切换分辨率、插拔显示器或菜单栏/Dock 变化后，把宠物重新归位到可见屏幕
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.petView?.handleScreenParametersChanged()
        }
    }

    deinit {
        if let observer = screenObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}


extension AppDelegate: UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}
