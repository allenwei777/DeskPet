import AppKit

final class PetWindow: NSWindow {
    // 无边框窗口默认不接受点击，重写后鼠标事件才能进来
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

/// 宠物停靠的屏幕边缘：底部坐下 / 顶部扒边
enum SeatEdge: String {
    case bottom
    case top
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
    private static let seatEdgeKey = "deskpet.window.seatEdge"

    /// 停靠边缘的吸附阈值（单位：屏幕点）
    static let snapThreshold: CGFloat = 36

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

    /// 让窗口贴到指定屏幕边缘（水平方向夹在可见区域内），返回吸附后的窗口坐标
    static func originFor(edge: SeatEdge, frame: NSRect, visibleFrame: NSRect) -> NSPoint {
        let maxX = max(visibleFrame.minX, visibleFrame.maxX - frame.width)
        let x = min(max(frame.minX, visibleFrame.minX), maxX)
        let y = (edge == .bottom) ? visibleFrame.minY : visibleFrame.maxY - frame.height
        return NSPoint(x: x, y: y)
    }

    /// 松手时检测窗口是否靠近某个屏幕的底部 / 顶部可用边缘；靠近则返回吸附位置与对应边缘
    /// 使用 visibleFrame（已避开菜单栏与 Dock），多个屏幕各自独立计算。
    /// 窗口拖到边缘外（例如越过 Dock 区或菜单栏区）仍视为已到达该边缘，距离记 0，
    /// 这样用户把猫拖到屏幕最底部/最顶部松手也能吸附，而不是要求精确停在可见区域边界上。
    static func snapPosition(frame: NSRect, visibleFrame: NSRect,
                             threshold: CGFloat = snapThreshold) -> (origin: NSPoint, edge: SeatEdge)? {
        let dBottom: CGFloat
        if frame.minY >= visibleFrame.minY {
            dBottom = frame.minY - visibleFrame.minY
        } else {
            // 窗口下沿已到达或越过可见底边：跨过底边时记 0；完全掉到下方时记到可见底边的距离
            dBottom = max(0, visibleFrame.minY - frame.maxY)
        }
        let dTop: CGFloat
        if frame.maxY <= visibleFrame.maxY {
            dTop = visibleFrame.maxY - frame.maxY
        } else {
            // 窗口上沿已到达或越过可见顶边：跨过顶边时记 0；完全跑到上方时记到可见顶边的距离
            dTop = max(0, frame.minY - visibleFrame.maxY)
        }
        let edge: SeatEdge
        if dBottom <= dTop {
            guard dBottom <= threshold else { return nil }
            edge = .bottom
        } else {
            guard dTop <= threshold else { return nil }
            edge = .top
        }
        return (originFor(edge: edge, frame: frame, visibleFrame: visibleFrame), edge)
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
        // 上次退出时如果是坐在边缘的状态，且功能仍开启、位置仍然有效，就恢复停靠姿态
        if loadedOrigin != nil, WindowPrefs.loadEdgeSitting() {
            petView.seatEdge = WindowPrefs.loadSeatEdge()
        }
        window.contentView = petView
        window.makeKeyAndOrderFront(nil)

        self.window = window
        self.petView = petView
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
