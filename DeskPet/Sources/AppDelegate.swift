import AppKit

final class PetWindow: NSWindow {
    // 无边框窗口默认不接受点击，重写后鼠标事件才能进来
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

/// 窗口大小与位置的持久化
enum WindowPrefs {
    /// 绘制用的设计坐标系：所有绘制都基于 200×200，窗口大小 = 200 × scale
    static let designSize = NSSize(width: 200, height: 200)
    static let defaultScale: CGFloat = 1.0

    private static let scaleKey = "deskpet.window.scale"
    private static let originXKey = "deskpet.window.origin.x"
    private static let originYKey = "deskpet.window.origin.y"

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
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var window: PetWindow?
    private var petView: PetView?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let scale = WindowPrefs.loadScale()
        let size = NSSize(width: WindowPrefs.designSize.width * scale,
                          height: WindowPrefs.designSize.height * scale)
        let origin = WindowPrefs.loadOrigin(for: size) ?? WindowPrefs.defaultOrigin(for: size)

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
        window.contentView = petView
        window.makeKeyAndOrderFront(nil)

        self.window = window
        self.petView = petView
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
