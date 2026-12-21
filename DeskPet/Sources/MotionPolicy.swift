import Foundation

/// 系统「减弱动态效果」（Reduce Motion）下的动画取舍。
/// 纯决策逻辑，便于单元测试；开启后保留位移/贴边/蠕动/气泡等必要反馈，
/// 关闭跳跃、呼吸、伸缩形变、转角补间、装饰回弹与装饰浮动。
enum MotionPolicy {
    static let crawlCreepStretch: CGFloat = 0.11
    static let crawlCreepSquash: CGFloat = 0.05

    /// 呼吸缩放倍率；减弱动态效果时固定为 1
    static func breathingScale(reduceMotion: Bool, time: CGFloat, speed: CGFloat, amplitude: CGFloat) -> CGFloat {
        guard !reduceMotion else { return 1 }
        return 1 + sin(time * speed) * amplitude
    }

    /// 蠕动伸缩形变倍率 (x, y)；减弱动态效果时保持原尺寸不变，但位置仍可沿边缘移动
    static func crawlCreep(reduceMotion: Bool, phase: CGFloat) -> (x: CGFloat, y: CGFloat) {
        guard !reduceMotion else { return (1, 1) }
        let creep = sin(phase)
        return (1 + crawlCreepStretch * creep, 1 - crawlCreepSquash * creep)
    }

    /// 跳跃初速度；减弱动态效果时返回 nil（不启动跳跃）
    static func hopVelocity(reduceMotion: Bool, base: CGFloat) -> CGFloat? {
        reduceMotion ? nil : base
    }

    /// 松手后的挤压回弹是否播放
    static func shouldPlaySettleBounce(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    /// 绕过屏幕转角时是否播放插值动画；减弱动态效果时直接切换姿态
    static func shouldAnimateCornerTurn(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    /// 转角动画进度（0...1）；减弱动态效果时立即完成
    static func cornerTurnProgress(reduceMotion: Bool, elapsed: CGFloat, duration: CGFloat) -> CGFloat {
        guard !reduceMotion else { return 1 }
        guard duration > 0 else { return 1 }
        return min(max(elapsed / duration, 0), 1)
    }

    /// 平滑缓动 0...1，用于转角旋转
    static func easedProgress(_ progress: CGFloat) -> CGFloat {
        let p = min(max(progress, 0), 1)
        return p * p * (3 - 2 * p)
    }

    /// 装饰性浮动偏移（爱心、打盹 z 等）；减弱动态效果时固定为 0
    static func floatOffset(reduceMotion: Bool, time: CGFloat, speed: CGFloat, amplitude: CGFloat, phase: CGFloat = 0) -> CGFloat {
        guard !reduceMotion else { return 0 }
        return sin(time * speed + phase) * amplitude
    }
}
