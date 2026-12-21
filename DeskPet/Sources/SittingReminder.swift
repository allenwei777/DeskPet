import Foundation

/// 久坐提醒纯逻辑状态机：默认关闭，开启后每隔 interval 触发一次提醒；支持暂缓、重新计时
struct SittingReminderState {
    static let defaultInterval: TimeInterval = 60 * 60
    static let snoozeDuration: TimeInterval = 10 * 60
    static let minInterval: TimeInterval = 5 * 60
    static let maxInterval: TimeInterval = 4 * 60 * 60
    static let intervalPresets: [TimeInterval] = [30 * 60, 45 * 60, 60 * 60, 90 * 60]

    private(set) var isEnabled: Bool
    private(set) var interval: TimeInterval
    private(set) var remaining: TimeInterval

    init(isEnabled: Bool = false, interval: TimeInterval = defaultInterval) {
        self.isEnabled = isEnabled
        self.interval = Self.clampInterval(interval)
        self.remaining = self.interval
    }

    static func clampInterval(_ seconds: TimeInterval) -> TimeInterval {
        min(max(seconds, minInterval), maxInterval)
    }

    /// 开关提醒；无论开或关都从完整的当前间隔重新开始计时
    mutating func setEnabled(_ enabled: Bool) {
        isEnabled = enabled
        remaining = interval
    }

    /// 调整提醒间隔并重置倒计时
    mutating func setInterval(_ seconds: TimeInterval) {
        interval = Self.clampInterval(seconds)
        remaining = interval
    }

    /// 重新计时：回到完整间隔
    mutating func reset() {
        remaining = interval
    }

    /// 暂缓：默认 10 分钟后再提醒（不超过当前间隔）
    mutating func snooze(_ duration: TimeInterval = snoozeDuration) {
        remaining = min(max(duration, 1), interval)
    }

    /// 推进倒计时；到点触发一次提醒并把下一次提醒重置为完整间隔。
    /// 一次推进跨过多个间隔也只触发一次，避免睡醒后连续刷屏。
    @discardableResult
    mutating func advance(by seconds: TimeInterval) -> Bool {
        guard isEnabled, seconds > 0 else { return false }
        remaining -= seconds
        if remaining <= 0 {
            remaining = interval
            return true
        }
        return false
    }

    var formattedRemaining: String {
        PomodoroState.format(remaining)
    }
}
