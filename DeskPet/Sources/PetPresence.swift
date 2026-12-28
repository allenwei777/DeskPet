import AppKit

/// 宠物视线方向，x/y 取值范围 -1…1，+x 向右、+y 向上（宠物本地坐标）。
struct GazeDirection: Equatable {
    var x: CGFloat
    var y: CGFloat

    static let zero = GazeDirection(x: 0, y: 0)

    var isActive: Bool {
        abs(x) > 0.01 || abs(y) > 0.01
    }
}

/// 低权限「生命感」动画曲线：只读取本机鼠标位置与交互状态，不监听全局输入、不需要额外系统权限。
enum PetPresence {
    /// 判定「鼠标靠近」的距离（设计坐标，随窗口 scale 缩放）
    static let noticeDistance: CGFloat = 340
    /// 视线方向达到最大偏转的距离
    static let maxGazeDistance: CGFloat = 210
    /// 鼠标压在小猫身上时的死区，避免瞳孔乱抖
    static let deadZone: CGFloat = 14
    static let gazeSmoothingRate: CGFloat = 12
    static let patDuration: CGFloat = 0.34
    static let focusAnticipationDuration: CGFloat = 0.55
    static let dragLiftRate: CGFloat = 14

    static func gazeTarget(mouse: NSPoint,
                           petCenter: NSPoint,
                           scale: CGFloat,
                           rotation: CGFloat) -> GazeDirection {
        let s = max(scale, 0.2)
        let dx = mouse.x - petCenter.x
        let dy = mouse.y - petCenter.y
        let distance = hypot(dx, dy)
        guard distance >= deadZone * s, distance <= noticeDistance * s else { return .zero }

        // 屏幕向量逆旋转到宠物本地坐标，保证贴边/散步旋转后仍看向鼠标真实方向
        let c = cos(rotation)
        let sn = sin(rotation)
        let localX = dx * c + dy * sn
        let localY = -dx * sn + dy * c
        let maxDistance = maxGazeDistance * s
        return GazeDirection(x: clamp(localX / maxDistance, -1, 1),
                             y: clamp(localY / maxDistance, -1, 1))
    }

    static func smoothGaze(current: GazeDirection, target: GazeDirection, dt: CGFloat) -> GazeDirection {
        let factor = min(1, max(0, 1 - exp(-max(0, dt) * gazeSmoothingRate)))
        return GazeDirection(x: current.x + (target.x - current.x) * factor,
                             y: current.y + (target.y - current.y) * factor)
    }

    static func smoothValue(current: CGFloat, target: CGFloat, dt: CGFloat, rate: CGFloat) -> CGFloat {
        let factor = min(1, max(0, 1 - exp(-max(0, dt) * max(rate, 0.001))))
        return current + (target - current) * factor
    }

    /// 摸摸头时的短促左右晃动 + 轻轻压扁回弹；progress 从 0 到 1
    static func patWiggle(progress: CGFloat) -> (rotation: CGFloat, scaleX: CGFloat, scaleY: CGFloat) {
        let p = clamp(progress, 0, 1)
        let wave = sin(p * .pi * 2) * (1 - p)
        return (rotation: wave * 0.075, scaleX: 1 + wave * 0.035, scaleY: 1 - wave * 0.03)
    }

    /// 番茄钟开始时的两次小幅蓄力伸缩；progress 从 0 到 1
    static func focusAnticipation(progress: CGFloat) -> (scaleX: CGFloat, scaleY: CGFloat) {
        let p = clamp(progress, 0, 1)
        let wave = sin(p * .pi * 2) * (1 - p * 0.5)
        return (scaleX: 1 + wave * 0.045, scaleY: 1 - wave * 0.035)
    }

    private static func clamp(_ value: CGFloat, _ lower: CGFloat, _ upper: CGFloat) -> CGFloat {
        min(max(value, lower), upper)
    }
}
