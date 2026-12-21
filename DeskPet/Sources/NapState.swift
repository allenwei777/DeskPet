import Foundation

/// 空闲打盹纯逻辑状态机：默认关闭；开启后连续无互动达到阈值会进入打盹，任意互动或提醒事件会唤醒并重新计时。
struct NapState {
    static let defaultThreshold: TimeInterval = 10 * 60
    static let minThreshold: TimeInterval = 60
    static let maxThreshold: TimeInterval = 60 * 60
    static let thresholdPresets: [TimeInterval] = [5 * 60, 10 * 60, 15 * 60, 30 * 60]

    private(set) var isEnabled: Bool
    private(set) var threshold: TimeInterval
    private(set) var idleElapsed: TimeInterval = 0
    private(set) var isResting = false

    init(isEnabled: Bool = false, threshold: TimeInterval = defaultThreshold) {
        self.isEnabled = isEnabled
        self.threshold = Self.clampThreshold(threshold)
    }

    static func clampThreshold(_ seconds: TimeInterval) -> TimeInterval {
        min(max(seconds, minThreshold), maxThreshold)
    }

    /// 开关打盹：无论开或关都从头计时并退出打盹
    mutating func setEnabled(_ enabled: Bool) {
        isEnabled = enabled
        idleElapsed = 0
        isResting = false
    }

    /// 调整打盹等待时间并重新计时
    mutating func setThreshold(_ seconds: TimeInterval) {
        threshold = Self.clampThreshold(seconds)
        idleElapsed = 0
        isResting = false
    }

    /// 记录一次互动：重置空闲时间并醒来；返回这次是否真的从打盹中醒来
    @discardableResult
    mutating func noteInteraction() -> Bool {
        let wasResting = isResting
        idleElapsed = 0
        isResting = false
        return wasResting
    }

    /// 推进空闲时间；只在首次跨过阈值进入打盹时返回 true，大跨度也只触发一次
    @discardableResult
    mutating func advance(by seconds: TimeInterval) -> Bool {
        guard isEnabled, !isResting, seconds > 0 else { return false }
        idleElapsed += seconds
        if idleElapsed >= threshold {
            idleElapsed = threshold
            isResting = true
            return true
        }
        return false
    }
}

/// 空闲打盹偏好持久化：默认关闭、等待时间默认 10 分钟
enum NapPrefs {
    static let enabledKey = "deskpet.nap.enabled"
    static let thresholdKey = "deskpet.nap.idleSeconds"

    static func loadEnabled(from defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: enabledKey)
    }

    static func saveEnabled(_ enabled: Bool, to defaults: UserDefaults = .standard) {
        defaults.set(enabled, forKey: enabledKey)
    }

    static func loadThreshold(from defaults: UserDefaults = .standard) -> TimeInterval {
        guard defaults.object(forKey: thresholdKey) != nil else { return NapState.defaultThreshold }
        let seconds = defaults.double(forKey: thresholdKey)
        guard seconds >= NapState.minThreshold, seconds <= NapState.maxThreshold else {
            return NapState.defaultThreshold
        }
        return seconds
    }

    static func saveThreshold(_ seconds: TimeInterval, to defaults: UserDefaults = .standard) {
        defaults.set(Double(NapState.clampThreshold(seconds)), forKey: thresholdKey)
    }
}
