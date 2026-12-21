import AppKit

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

/// 窗口大小与位置的持久化
enum WindowPrefs {
    /// 绘制用的设计坐标系：所有绘制都基于 200×200，窗口大小 = 200 × scale
    static let designSize = NSSize(width: 200, height: 200)
    static let defaultScale: CGFloat = 1.0

    private static let scaleKey = "deskpet.window.scale"
    private static let originXKey = "deskpet.window.origin.x"
    private static let originYKey = "deskpet.window.origin.y"
    private static let edgeSittingKey = "deskpet.window.edgeSitting"
    private static let edgeClimbingKey = "deskpet.window.edgeClimbing"
    private static let seatEdgeKey = "deskpet.window.seatEdge"

    /// 停靠边缘的吸附阈值（单位：屏幕点）
    static let snapThreshold: CGFloat = 36
    /// 沿边缘蠕动攀爬的速度上限（单位：屏幕点/秒）
    static let crawlSpeed: CGFloat = 22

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

    /// 让窗口贴到指定屏幕边缘（另一个方向夹在可见区域内），返回吸附后的窗口坐标
    static func originFor(edge: SeatEdge, frame: NSRect, visibleFrame: NSRect) -> NSPoint {
        let maxX = max(visibleFrame.minX, visibleFrame.maxX - frame.width)
        let maxY = max(visibleFrame.minY, visibleFrame.maxY - frame.height)
        let clampedX = min(max(frame.minX, visibleFrame.minX), maxX)
        let clampedY = min(max(frame.minY, visibleFrame.minY), maxY)
        switch edge {
        case .bottom: return NSPoint(x: clampedX, y: visibleFrame.minY)
        case .top: return NSPoint(x: clampedX, y: visibleFrame.maxY - frame.height)
        case .left: return NSPoint(x: visibleFrame.minX, y: clampedY)
        case .right: return NSPoint(x: visibleFrame.maxX - frame.width, y: clampedY)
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

    /// 沿当前停靠边缘前进一小步（蠕动攀爬用）：保持在边缘上，碰到端点自动反向
    static func advanceAlongEdge(origin: NSPoint, edge: SeatEdge, distance: CGFloat,
                                 direction: Int, size: NSSize, visibleFrame: NSRect) -> (origin: NSPoint, direction: Int) {
        var dir = direction >= 0 ? 1 : -1
        var next = origin
        let frame = NSRect(origin: origin, size: size)
        switch edge {
        case .bottom, .top:
            let maxX = max(visibleFrame.minX, visibleFrame.maxX - size.width)
            var x = origin.x + distance * CGFloat(dir)
            if x <= visibleFrame.minX {
                x = visibleFrame.minX
                dir = 1
            } else if x >= maxX {
                x = maxX
                dir = -1
            }
            next = originFor(edge: edge, frame: NSRect(origin: NSPoint(x: x, y: frame.minY), size: size),
                             visibleFrame: visibleFrame)
        case .left, .right:
            let maxY = max(visibleFrame.minY, visibleFrame.maxY - size.height)
            var y = origin.y + distance * CGFloat(dir)
            if y <= visibleFrame.minY {
                y = visibleFrame.minY
                dir = 1
            } else if y >= maxY {
                y = maxY
                dir = -1
            }
            next = originFor(edge: edge, frame: NSRect(origin: NSPoint(x: frame.minX, y: y), size: size),
                             visibleFrame: visibleFrame)
        }
        return (next, dir)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var window: PetWindow?
    private var petView: PetView?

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
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
