import Foundation

/// 番茄钟阶段：空闲 / 专注 / 休息
enum PomodoroPhase: String {
    case idle
    case focus
    case rest

    var title: String {
        switch self {
        case .idle: return "空闲"
        case .focus: return "专注"
        case .rest: return "休息"
        }
    }
}

/// 番茄钟阶段切换事件
enum PomodoroEvent: Equatable {
    case focusFinished
    case restFinished
}

/// 纯逻辑番茄钟状态机（默认 25 分钟专注 + 5 分钟休息），不依赖 UI / 计时器 / 网络
struct PomodoroState {
    static let focusDuration: TimeInterval = 25 * 60
    static let restDuration: TimeInterval = 5 * 60

    private(set) var phase: PomodoroPhase = .idle
    private(set) var remaining: TimeInterval = 0
    private(set) var isPaused = false

    var isActive: Bool {
        phase != .idle
    }

    /// 开始一轮 25 分钟专注（也会重置上一轮状态）
    mutating func start() {
        phase = .focus
        remaining = Self.focusDuration
        isPaused = false
    }

    mutating func pause() {
        guard isActive else { return }
        isPaused = true
    }

    mutating func resume() {
        guard isActive else { return }
        isPaused = false
    }

    /// 从当前阶段重新开始专注（例如休息中想直接进入下一轮专注）
    mutating func restartFocus() {
        start()
    }

    /// 跳过当前阶段：专注 → 直接进入运行中的休息；休息 → 回到空闲。返回对应阶段事件
    mutating func skip() -> PomodoroEvent? {
        guard isActive else { return nil }
        switch phase {
        case .focus:
            phase = .rest
            remaining = Self.restDuration
            isPaused = false
            return .focusFinished
        case .rest:
            stop()
            return .restFinished
        case .idle:
            return nil
        }
    }

    /// 停止番茄钟并回到空闲
    mutating func stop() {
        phase = .idle
        remaining = 0
        isPaused = false
    }

    /// 推进倒计时并返回本次推进中发生的阶段事件；专注结束自动进入休息，休息结束自动回到空闲
    @discardableResult
    mutating func advance(by seconds: TimeInterval) -> [PomodoroEvent] {
        guard isActive, !isPaused, seconds > 0 else { return [] }
        var budget = seconds
        var events: [PomodoroEvent] = []
        while budget > 0, isActive {
            if budget < remaining {
                remaining -= budget
                budget = 0
            } else {
                budget -= remaining
                remaining = 0
                switch phase {
                case .focus:
                    events.append(.focusFinished)
                    phase = .rest
                    remaining = Self.restDuration
                case .rest:
                    events.append(.restFinished)
                    stop()
                case .idle:
                    budget = 0
                }
            }
        }
        return events
    }

    var formattedRemaining: String {
        Self.format(remaining)
    }

    /// 显示格式 mm:ss；向上取整，开始时正好显示 25:00
    static func format(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(ceil(seconds - 0.0001)))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }
}
