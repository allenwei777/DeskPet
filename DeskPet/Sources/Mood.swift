import Foundation

/// 五种情绪档位：由情绪值 0~100 映射而来
enum Mood: Int, CaseIterable {
    case verySad = 0      // 0 ~ 19
    case sad = 1          // 20 ~ 39
    case calm = 2         // 40 ~ 59
    case happy = 3        // 60 ~ 79
    case superHappy = 4   // 80 ~ 100

    var title: String {
        switch self {
        case .verySad: return "非常悲伤"
        case .sad: return "悲伤"
        case .calm: return "平和"
        case .happy: return "快乐"
        case .superHappy: return "超级快乐"
        }
    }

    /// 该档位下点击/互动时的气泡文案
    var bubbles: [String] {
        switch self {
        case .verySad: return ["呜呜…", "好难过…", "别丢下我…", "喵……"]
        case .sad: return ["有点难过…", "喵…", "摸摸我嘛", "陪陪我"]
        case .calm: return ["喵~", "摸摸头", "呼噜呼噜", "嗯~"]
        case .happy: return ["喵~", "摸摸", "开心", "喵呜"]
        case .superHappy: return ["好开心！", "最喜欢你啦", "嘿嘿嘿", "太棒啦"]
        }
    }

    static func from(value: Double) -> Mood {
        if value >= 80 { return .superHappy }
        if value >= 60 { return .happy }
        if value >= 40 { return .calm }
        if value >= 20 { return .sad }
        return .verySad
    }

    /// 档位对应的中点值，用于测试菜单直接切换
    var midValue: Double {
        switch self {
        case .verySad: return 10
        case .sad: return 30
        case .calm: return 50
        case .happy: return 70
        case .superHappy: return 90
        }
    }

    /// 每日自动情绪：按星期排定的档位
    /// 周一 非常悲伤 / 周二 悲伤 / 周三 平和 / 周四 快乐 / 周五 超级快乐 / 周六 超级快乐 / 周日 快乐
    static func scheduled(for date: Date = Date()) -> Mood {
        let weekday = Calendar.current.component(.weekday, from: date)   // 1 = 周日 … 7 = 周六
        switch weekday {
        case 2: return .verySad      // 周一
        case 3: return .sad          // 周二
        case 4: return .calm         // 周三
        case 5: return .happy        // 周四
        case 6: return .superHappy   // 周五
        case 7: return .superHappy   // 周六
        default: return .happy       // 周日
        }
    }
}

/// 情绪值存储：负责读写、时间衰减、每日自动情绪与档位变化通知
final class MoodStore {
    static let shared = MoodStore()

    private enum Keys {
        static let value = "deskpet.mood.value"
        static let lastDecay = "deskpet.mood.lastDecay"
        static let weeklyMode = "deskpet.mood.weeklyMode"
        static let scheduledDay = "deskpet.mood.scheduledDay"
    }

    /// 点击/摸摸头增加的情绪值
    static let interactionBoost: Double = 6
    /// 连续点击冷却（秒），防连点刷情绪
    static let interactionCooldown: TimeInterval = 0.35
    /// 时间衰减节奏：每 120 秒 -1（仅手动情绪模式，无人互动时慢慢回落）
    static let decayInterval: TimeInterval = 120

    private let defaults: UserDefaults
    /// 可注入时钟，便于单元测试复算冷却与衰减
    private let now: () -> Date

    private(set) var value: Double = 50
    private(set) var mood: Mood = .calm
    private var lastDecayDate = Date()
    private var lastInteractionAt: Date?

    /// 每日自动情绪开关（默认开）：按星期决定当天档位
    private(set) var weeklyScheduleEnabled = true
    private var scheduledDayKey = ""

    /// 档位切换回调：(旧档位, 新档位)
    var onMoodChange: ((Mood, Mood) -> Void)?

    /// 默认使用标准偏好与系统时钟；测试可注入独立 UserDefaults 与假时钟。
    init(defaults: UserDefaults = .standard, now: @escaping () -> Date = { Date() }) {
        self.defaults = defaults
        self.now = now

        if defaults.object(forKey: Keys.value) != nil {
            value = min(100, max(0, defaults.double(forKey: Keys.value)))
        }
        if defaults.object(forKey: Keys.lastDecay) != nil {
            let current = now()
            lastDecayDate = Date(timeIntervalSinceReferenceDate: defaults.double(forKey: Keys.lastDecay))
            if lastDecayDate > current { lastDecayDate = current }   // 防止时钟回拨
        }
        if defaults.object(forKey: Keys.weeklyMode) != nil {
            weeklyScheduleEnabled = defaults.bool(forKey: Keys.weeklyMode)
        }
        if let day = defaults.object(forKey: Keys.scheduledDay) as? String {
            scheduledDayKey = day
        }
        mood = Mood.from(value: value)

        if weeklyScheduleEnabled {
            // 启动时直接落到今天的档位
            applyScheduledMood(notify: false)
        } else {
            tickDecay()   // 关掉期间流逝的时间也算衰减
        }
    }

    /// 用户点击 / 摸摸头：0.35 秒内重复触发返回 false；成功后 +6 并重置衰减计时。
    /// 自动情绪模式下仍返回 true（让宠物照常跳跃、冒气泡），但数值不变。
    @discardableResult
    func interact() -> Bool {
        let timestamp = now()
        if let last = lastInteractionAt,
           timestamp.timeIntervalSince(last) < Self.interactionCooldown {
            return false
        }
        lastInteractionAt = timestamp
        add(Self.interactionBoost)
        return true
    }

    /// 增减情绪值（点击互动 +、时间流逝 -）；每日自动情绪模式下不生效
    func add(_ delta: Double) {
        guard !weeklyScheduleEnabled else { return }
        set(value + delta)
    }

    func set(_ newValue: Double) {
        let old = mood
        value = min(100, max(0, newValue))
        mood = Mood.from(value: value)
        lastDecayDate = now()
        save()
        if mood != old { onMoodChange?(old, mood) }
    }

    /// 每秒调用：自动情绪模式下检查是否跨天；手动模式下做时间衰减
    func tickDecay() {
        let current = now()
        if weeklyScheduleEnabled {
            if Self.dayKey(for: current) != scheduledDayKey {
                applyScheduledMood(notify: true)
            }
            return
        }

        let elapsed = current.timeIntervalSince(lastDecayDate)
        guard elapsed >= Self.decayInterval else { return }
        let steps = floor(elapsed / Self.decayInterval)
        let old = mood
        lastDecayDate = lastDecayDate.addingTimeInterval(steps * Self.decayInterval)
        value = min(100, max(0, value - steps))
        mood = Mood.from(value: value)
        save()
        if mood != old { onMoodChange?(old, mood) }
    }

    /// 开关每日自动情绪；开启时立刻切到今天的档位
    func setWeeklyScheduleEnabled(_ enabled: Bool) {
        guard enabled != weeklyScheduleEnabled else { return }
        weeklyScheduleEnabled = enabled
        defaults.set(enabled, forKey: Keys.weeklyMode)
        if enabled {
            applyScheduledMood(notify: true)
        } else {
            // 切回手动模式时重置衰减计时，避免把自动模式期间的时间一次性扣掉
            lastDecayDate = now()
            save()
        }
    }

    private func applyScheduledMood(notify: Bool) {
        let current = now()
        let old = mood
        let new = Mood.scheduled(for: current)
        value = new.midValue
        mood = new
        scheduledDayKey = Self.dayKey(for: current)
        defaults.set(scheduledDayKey, forKey: Keys.scheduledDay)
        save()
        if notify && new != old { onMoodChange?(old, new) }
    }

    private static func dayKey(for date: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
    }

    private func save() {
        defaults.set(value, forKey: Keys.value)
        defaults.set(lastDecayDate.timeIntervalSinceReferenceDate, forKey: Keys.lastDecay)
    }
}
