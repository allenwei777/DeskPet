import Foundation

/// 拖拽松手后的轻微压缩回弹：只改变绘制缩放，不改变窗口位置与持久化坐标。
enum SettleBounce {
    static let duration: CGFloat = 0.28
    static let squashX: CGFloat = 0.08
    static let squashY: CGFloat = 0.10

    /// progress 为 0...1（超出范围会自动夹取）；返回围绕底部中心的 (x, y) 缩放。
    static func scales(progress: CGFloat) -> (x: CGFloat, y: CGFloat) {
        let p = min(max(progress, 0), 1)
        guard p < 1 else { return (1, 1) }
        let amount = cos(p * 2 * .pi) * exp(-5 * p)
        return (1 + squashX * amount, 1 - squashY * amount)
    }
}

/// 动画帧率策略：有跳跃、蠕动、气泡淡出、庆祝或回弹等平滑动画时用 30fps；安静/打盹时降到 10fps 省电。
enum AnimationCadence {
    static let activeInterval: TimeInterval = 1.0 / 30.0
    static let idleInterval: TimeInterval = 1.0 / 10.0

    static func interval(needsSmoothAnimation: Bool) -> TimeInterval {
        needsSmoothAnimation ? activeInterval : idleInterval
    }
}
