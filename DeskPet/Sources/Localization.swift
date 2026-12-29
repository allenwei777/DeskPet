import Foundation

/// 界面语言偏好：跟随系统 / 简体中文 / English
enum AppLanguage: String, CaseIterable {
    case system = "system"
    case simplifiedChinese = "zh-Hans"
    case english = "en"

    static let defaultsKey = "deskpet.ui.language"
    static let defaultLanguage: AppLanguage = .system

    static func load(from defaults: UserDefaults = .standard) -> AppLanguage {
        guard let raw = defaults.string(forKey: defaultsKey),
              let value = AppLanguage(rawValue: raw) else {
            return defaultLanguage
        }
        return value
    }
}

/// 实际解析后的界面语言
enum ResolvedLanguage: String {
    case simplifiedChinese
    case english
}

/// 语言偏好的读取、保存与系统语言解析（可注入 UserDefaults 与偏好语言列表便于测试）
final class LanguageStore {
    static let shared = LanguageStore()

    private let defaults: UserDefaults
    private let preferredLanguages: () -> [String]
    private(set) var setting: AppLanguage

    init(defaults: UserDefaults = .standard,
         preferredLanguages: @escaping () -> [String] = { Locale.preferredLanguages }) {
        self.defaults = defaults
        self.preferredLanguages = preferredLanguages
        self.setting = AppLanguage.load(from: defaults)
    }

    var resolved: ResolvedLanguage {
        switch setting {
        case .system: return Self.resolve(preferredLanguages())
        case .simplifiedChinese: return .simplifiedChinese
        case .english: return .english
        }
    }

    func set(_ newSetting: AppLanguage) {
        setting = newSetting
        defaults.set(newSetting.rawValue, forKey: AppLanguage.defaultsKey)
    }

    /// 中文系统（zh / zh-Hans / zh-Hant 等）显示简体中文，其余语言回退英文
    static func resolve(_ preferredLanguages: [String]) -> ResolvedLanguage {
        guard let first = preferredLanguages.first?.lowercased(), !first.isEmpty else {
            return .english
        }
        return first.hasPrefix("zh") ? .simplifiedChinese : .english
    }
}

/// 集中管理所有界面文案；每次访问 current 都会按最新语言偏好解析
struct Strings {
    let language: ResolvedLanguage

    static var current: Strings {
        Strings(language: LanguageStore.shared.resolved)
    }

    init(language: ResolvedLanguage) {
        self.language = language
    }

    private func pick(_ zh: String, _ en: String) -> String {
        language == .simplifiedChinese ? zh : en
    }

    // MARK: - 通用

    var meow: String { pick("喵~", "Meow~") }
    var readyToGo: String { pick("出发～", "Off we go~") }
    var edgeClimbStartedBubble: String { pick("去散步啦～", "Out for a walk~") }
    var edgeClimbStoppedBubble: String { pick("歇会儿～", "Taking a break~") }

    // MARK: - 语言菜单

    var languageMenuTitle: String { "Language / 语言" }

    func languageOptionTitle(_ setting: AppLanguage) -> String {
        switch setting {
        case .system: return language == .simplifiedChinese ? "跟随系统 / Follow System" : "Follow System / 跟随系统"
        case .simplifiedChinese: return "简体中文"
        case .english: return "English"
        }
    }

    func languageChangedBubble(_ setting: AppLanguage) -> String {
        switch setting {
        case .system:
            return pick("界面语言：跟随系统", "Language: Follow System")
        case .simplifiedChinese:
            return pick("已切换为简体中文", "Switched to 简体中文")
        case .english:
            return pick("已切换为 English", "Switched to English")
        }
    }

    // MARK: - 右键菜单：互动与外观

    func moodTitle(_ mood: Mood) -> String {
        switch mood {
        case .verySad: return pick("非常悲伤", "Very Sad")
        case .sad: return pick("悲伤", "Sad")
        case .calm: return pick("平和", "Calm")
        case .happy: return pick("快乐", "Happy")
        case .superHappy: return pick("超级快乐", "Super Happy")
        }
    }

    func moodBubbles(_ mood: Mood) -> [String] {
        switch mood {
        case .verySad:
            return language == .simplifiedChinese
                ? ["呜呜…", "好难过…", "别丢下我…", "喵……"]
                : ["Sniff...", "So sad...", "Don't leave me", "Meow..."]
        case .sad:
            return language == .simplifiedChinese
                ? ["有点难过…", "喵…", "摸摸我嘛", "陪陪我"]
                : ["A bit sad...", "Meow...", "Pat me?", "Stay with me"]
        case .calm:
            return language == .simplifiedChinese
                ? ["喵~", "摸摸头", "呼噜呼噜", "嗯~"]
                : ["Meow~", "Head pat", "Purr purr", "Mm~"]
        case .happy:
            return language == .simplifiedChinese
                ? ["喵~", "摸摸", "开心", "喵呜"]
                : ["Meow~", "Pat pat", "Happy!", "Purr meow"]
        case .superHappy:
            return language == .simplifiedChinese
                ? ["好开心！", "最喜欢你啦", "嘿嘿嘿", "太棒啦"]
                : ["So happy!", "Love you!", "Hehe~", "Yay!"]
        }
    }

    func moodMenuTitle(mood: Mood, value: Int, auto: Bool) -> String {
        let autoSuffix = auto ? pick("（每日自动）", " (auto)") : ""
        return pick("心情：\(moodTitle(mood)) · \(value)/100\(autoSuffix)",
                    "Mood: \(moodTitle(mood)) · \(value)/100\(autoSuffix)")
    }

    var weeklySchedule: String { pick("每日自动情绪（按星期）", "Daily auto mood (by weekday)") }
    var edgeSitting: String { pick("贴靠屏幕边缘（上 / 下 / 左 / 右）", "Snap to screen edge (top / bottom / left / right)") }
    var edgeClimbing: String { pick("去散步", "Go for a walk") }
    var edgeClimbingStop: String { pick("歇会", "Take a break") }
    var crawlSpeed: String { pick("散步速度", "Walk speed") }

    /// 速度短名称，用于气泡提示
    func crawlSpeedName(_ multiplier: CGFloat) -> String {
        switch multiplier {
        case 0.6: return pick("慢", "Slow")
        case 1.5: return pick("快", "Fast")
        case 2.0: return pick("飞快", "Very fast")
        default: return pick("标准", "Normal")
        }
    }

    /// 速度菜单项标题，带倍率
    func crawlSpeedPresetTitle(_ multiplier: CGFloat) -> String {
        let name = crawlSpeedName(multiplier)
        let factor: String
        if multiplier == floor(multiplier) {
            factor = "\(Int(multiplier))×"
        } else {
            factor = "\(multiplier)×"
        }
        return pick("\(name)（\(factor)）", "\(name) (\(factor))")
    }

    func speedBubble(_ multiplier: CGFloat) -> String {
        pick("速度：\(crawlSpeedName(multiplier))", "Speed: \(crawlSpeedName(multiplier))")
    }

    var patHead: String { pick("摸摸头", "Pat head") }
    var setMoodTest: String { pick("切换情绪（测试）", "Set mood (test)") }
    var appearance: String { pick("外观", "Appearance") }
    var coat: String { pick("毛色", "Coat") }

    func coatName(_ coat: CoatTheme) -> String {
        switch coat {
        case .cream: return pick("奶油", "Cream")
        case .orange: return pick("橘猫", "Orange")
        case .tuxedo: return pick("奶牛猫", "Tuxedo")
        case .black: return pick("黑猫", "Black")
        case .white: return pick("白猫", "White")
        }
    }

    func coatChangedBubble(_ coat: CoatTheme) -> String {
        pick("毛色：\(coatName(coat))", "Coat: \(coatName(coat))")
    }

    // MARK: - 自定义宠物图片

    var chooseCustomImage: String { pick("自定义图片…", "Custom Images…") }
    var useBuiltInCat: String { pick("恢复默认猫咪", "Use Built-in Cat") }
    var customImagePanelTitle: String { pick("添加宠物图片", "Add Pet Images") }
    var customImagePanelMessage: String {
        pick("支持 PNG/JPEG 等静态图和 GIF/APNG 动图；选中的图片会复制到本机应用数据目录，仅用于显示桌面宠物。",
             "Supports static PNG/JPEG and animated GIF/APNG files; selected images are copied to local app data and used only to display your desktop pet.")
    }
    var customImagePanelPrompt: String { pick("添加", "Add") }
    var customImageEditorTitle: String { pick("自定义宠物图片", "Custom Pet Images") }
    var customImageEditorHint: String {
        pick("顶部切换心情，点击图库图片可设为当前情绪的图片，右键可设置成任意情绪的图片。",
             "Switch moods at the top, click an image to set it for the current mood, or right-click any image to assign it to any mood.")
    }
    func customImageEditorCurrentImageLabel(_ mood: Mood) -> String {
        pick("\(moodTitle(mood)) · 当前图片", "\(moodTitle(mood)) · Current image")
    }
    var customImageEditorClearCurrentButton: String {
        pick("此情绪使用内置猫咪", "Use Built-in Cat for This Mood")
    }
    func customImageEditorLibraryTitle(count: Int) -> String {
        pick("图片库（\(count)）", "Image Library (\(count))")
    }
    var customImageEditorAddButton: String { pick("添加图片…", "Add Images…") }
    var customImageEditorSamplePackButton: String { pick("添加示例包", "Add Sample Pack") }
    var customImageEditorSamplePackTooltip: String {
        pick("内置示例「团子 Mochi」：5 张心情图 + 挥爪 GIF，无需联网",
             "Bundled Mochi sample: 5 mood images + waving GIF, fully offline")
    }
    func customImageEditorSamplePackAdded(newCount: Int, appliedCount: Int) -> String {
        pick("已添加团子 Mochi 示例包：新增 \(newCount) 张，自动应用 \(appliedCount) 个心情。",
             "Added the Mochi sample pack: \(newCount) new image(s), \(appliedCount) mood(s) applied automatically.")
    }
    var customImageEditorSamplePackUpToDate: String {
        pick("团子 Mochi 示例包已在图库中。", "The Mochi sample pack is already in your library.")
    }
    var customImageEditorSamplePackUnavailable: String {
        pick("找不到内置示例包资源，请通过源码或最新安装包重新构建应用。",
             "Bundled sample pack files are missing; rebuild the app from source or the latest package.")
    }
    var customImageEditorSamplePackSaveFailed: String {
        pick("示例包已加入图库，但保存情绪分配失败，请点「保存更改」重试。",
             "Sample pack images were added, but saving mood assignments failed. Try Save Changes again.")
    }
    var customImageEditorLibraryHint: String {
        pick("点击图片设为当前情绪，右键可设为任意情绪；支持 GIF/APNG 动图。添加图片立即保存，情绪分配点「保存更改」生效。",
             "Click an image for this mood; right-click for any mood. GIF/APNG supported. Added images save immediately; mood assignments need Save Changes.")
    }
    var customImageEditorEmptyLibrary: String {
        pick("还没有图片，可点「添加图片…」选本地图片，或点下方「添加示例包」一键体验团子 Mochi。",
             "No images yet. Click Add Images… to pick local files, or Add Sample Pack below to try Mochi instantly.")
    }
    var customImageEditorSetAsHeader: String { pick("设为情绪图片", "Set as Mood Image") }
    func customImageEditorAssignToMood(_ mood: Mood) -> String {
        pick("设为「\(moodTitle(mood))」图片", "Set as \(moodTitle(mood)) image")
    }
    var customImageEditorRemoveFromLibrary: String { pick("从图库移除", "Remove from Library") }
    func customImageEditorImportSkipped(count: Int) -> String {
        pick("有 \(count) 张图片无法读取，已跳过。", "Skipped \(count) unreadable image(s).")
    }
    var customImageEditorBuiltInPlaceholder: String { pick("内置猫咪", "Built-in cat") }
    var customImageEditorSaveButton: String { pick("保存", "Save") }
    var customImageEditorCancelButton: String { pick("取消", "Cancel") }
    var customImageEditorSaveChangesButton: String { pick("保存更改", "Save Changes") }
    var customImageEditorRevertButton: String { pick("还原", "Revert") }
    var customImageSaveFailedBubble: String { pick("图片保存失败，请重试～", "Couldn't save the images, try again~") }
    var customImageAppliedBubble: String { pick("自定义图片已更新～", "Custom images updated~") }
    var customImageFailedBubble: String { pick("这张图片读不了，换一张试试～", "Couldn't read that image, try another~") }
    var builtInCatRestoredBubble: String { pick("恢复默认猫咪～", "Back to the built-in cat~") }

    var size: String { pick("大小", "Size") }

    func scaleTitle(_ scale: CGFloat) -> String {
        switch scale {
        case 0.5: return pick("超小 50%", "Tiny 50%")
        case 0.7: return pick("小 70%", "Small 70%")
        case 1.4: return pick("大 140%", "Large 140%")
        case 1.8: return pick("超大 180%", "Extra large 180%")
        default: return pick("标准 100%", "Standard 100%")
        }
    }

    var resetPosition: String { pick("重置位置（右下角）", "Reset position (bottom-right)") }
    var quit: String { pick("退出", "Quit") }

    // MARK: - 番茄钟

    func pomodoroPhase(_ phase: PomodoroPhase) -> String {
        switch phase {
        case .idle: return pick("空闲", "Idle")
        case .focus: return pick("专注", "Focus")
        case .rest: return pick("休息", "Break")
        }
    }

    func pomodoroMenuTitle(phase: PomodoroPhase, isPaused: Bool, remaining: String) -> String {
        switch phase {
        case .idle:
            return pick("番茄钟", "Pomodoro")
        case .focus, .rest:
            if isPaused {
                return pick("番茄钟：已暂停 \(remaining)", "Pomodoro: Paused \(remaining)")
            }
            return pick("番茄钟：\(pomodoroPhase(phase))中 \(remaining)",
                        "Pomodoro: \(pomodoroPhase(phase)) \(remaining)")
        }
    }

    func pomodoroToggleTitle(isPaused: Bool, remaining: String) -> String {
        isPaused
            ? pick("继续（剩余 \(remaining)）", "Resume (\(remaining) left)")
            : pick("暂停（剩余 \(remaining)）", "Pause (\(remaining) left)")
    }

    func pomodoroSkipTitle(phase: PomodoroPhase) -> String {
        phase == .focus
            ? pick("跳过专注（直接休息）", "Skip focus (go to break)")
            : pick("跳过休息", "Skip break")
    }

    func pomodoroStartTitle(focusMinutes: Int) -> String {
        pick("开始专注（\(focusMinutes) 分钟）", "Start focus (\(focusMinutes) min)")
    }

    func pomodoroRestartTitle(focusMinutes: Int) -> String {
        pick("重新开始专注（\(focusMinutes) 分钟）", "Restart focus (\(focusMinutes) min)")
    }

    var pomodoroStop: String { pick("停止番茄钟", "Stop pomodoro") }
    var focusFinishedBubble: String { pick("专注完成！休息 5 分钟吧～", "Focus done! 5 min break~") }
    var restFinishedBubble: String { pick("休息结束，准备再次专注吗？", "Break over! Ready?") }

    func pomodoroStartedBubble(minutes: Int) -> String {
        pick("开始专注，\(minutes) 分钟后见～", "Focusing for \(minutes) min~")
    }

    func pomodoroRestartedBubble(minutes: Int) -> String {
        pick("重新开始专注，\(minutes) 分钟后见～", "Restarted! \(minutes) min~")
    }

    func pomodoroResumedBubble(phase: PomodoroPhase) -> String {
        switch phase {
        case .focus: return pick("继续专注", "Back to focus~")
        case .rest: return pick("继续休息", "Back to break~")
        case .idle: return pick("继续", "Resumed")
        }
    }

    var pomodoroPausedBubble: String { pick("已暂停，休息一下～", "Paused. Breathe~") }
    var pomodoroStoppedBubble: String { pick("番茄钟已停止", "Pomodoro stopped") }

    // MARK: - 久坐提醒

    func sittingReminderMenuTitle(isEnabled: Bool, remaining: String) -> String {
        isEnabled
            ? pick("久坐提醒：\(remaining)", "Sitting reminder: \(remaining)")
            : pick("久坐提醒", "Sitting reminder")
    }

    var sittingReminderEnable: String { pick("开启久坐提醒", "Enable sitting reminder") }
    var sittingReminderInterval: String { pick("提醒间隔", "Reminder interval") }

    func sittingReminderPresetTitle(seconds: TimeInterval, isDefault: Bool) -> String {
        let minutes = Int(seconds / 60)
        if isDefault {
            return pick("\(minutes) 分钟（默认）", "\(minutes) min (default)")
        }
        return pick("\(minutes) 分钟", "\(minutes) min")
    }

    func sittingReminderSnoozeTitle(minutes: Int) -> String {
        pick("暂缓 \(minutes) 分钟", "Snooze \(minutes) min")
    }

    var sittingReminderReset: String { pick("重新计时", "Restart timer") }
    var sittingReminderTest: String { pick("立即提醒一次（测试）", "Remind me now (test)") }
    var sittingReminderDueBubble: String { pick("坐久啦，起来活动一下吧～", "Time to stretch~") }

    func sittingReminderEnabledBubble(minutes: Int) -> String {
        pick("久坐提醒已开启，每 \(minutes) 分钟提醒一次～", "Reminder on: every \(minutes) min~")
    }

    var sittingReminderDisabledBubble: String { pick("久坐提醒已关闭", "Reminder off") }

    func sittingReminderIntervalBubble(minutes: Int) -> String {
        pick("久坐提醒间隔：\(minutes) 分钟", "Interval: \(minutes) min")
    }

    func sittingReminderSnoozeBubble(minutes: Int) -> String {
        pick("好，\(minutes) 分钟后再提醒你～", "OK, back in \(minutes) min~")
    }

    func sittingReminderResetBubble(minutes: Int) -> String {
        pick("已重新计时，\(minutes) 分钟后提醒～", "Restarted: \(minutes) min~")
    }

    // MARK: - 空闲打盹

    var napMenu: String { pick("空闲打盹", "Doze when idle") }
    var napEnable: String { pick("开启空闲打盹", "Enable doze when idle") }
    var napDelay: String { pick("打盹等待时间", "Idle delay") }

    func napDelayPresetTitle(seconds: TimeInterval, isDefault: Bool) -> String {
        let minutes = Int(seconds / 60)
        if isDefault {
            return pick("\(minutes) 分钟（默认）", "\(minutes) min (default)")
        }
        return pick("\(minutes) 分钟", "\(minutes) min")
    }

    func napEnabledBubble(minutes: Int) -> String {
        pick("空闲打盹已开启，\(minutes) 分钟无互动后会打盹～", "Doze on: after \(minutes) min idle~")
    }

    var napDisabledBubble: String { pick("空闲打盹已关闭", "Doze off") }

    func napDelayBubble(minutes: Int) -> String {
        pick("打盹等待时间：\(minutes) 分钟", "Idle delay: \(minutes) min")
    }

    var napStartBubble: String { pick("呼噜…先眯一会儿～", "Zzz... dozing off~") }
    var napWakeBubble: String { pick("唔…醒啦～", "Yawn... I'm awake~") }

    // MARK: - 设置窗口

    var settingsTitle: String { pick("设置…", "Settings…") }
    var settingsWindowTitle: String { pick("DeskPet 设置", "DeskPet Settings") }
    var settingsTabMoodAppearance: String { pick("心情与外观", "Mood & Appearance") }
    var settingsTabCustomImages: String { pick("自定义图片", "Custom Images") }
    var settingsTabDesktop: String { pick("桌面行为", "Desktop") }
    var settingsTabFocus: String { pick("专注与提醒", "Focus & Reminders") }
    var settingsTabNotifications: String { pick("通知", "Notifications") }
    var settingsTabGeneral: String { pick("通用", "General") }
    var settingsPageMoodSubtitle: String {
        pick("管理当前心情、每日自动情绪、毛色与大小。", "Manage current mood, daily auto-mood, coat, and size.")
    }
    var settingsPageCustomImagesSubtitle: String {
        pick("为五种心情管理本地图片；图片仅保存在本机，不上传。", "Manage local pictures for the five moods; images stay on this Mac.")
    }
    var settingsPageDesktopSubtitle: String {
        pick("设置屏幕边缘贴靠、去散步与空闲打盹。", "Configure screen-edge sitting, walks, and idle dozing.")
    }
    var settingsPageFocusSubtitle: String {
        pick("控制番茄钟和久坐提醒。", "Control the pomodoro timer and sitting reminders.")
    }
    var settingsPageNotificationsSubtitle: String {
        pick("番茄钟与久坐提醒的系统通知设置。", "Choose whether timers and reminders use macOS notifications.")
    }
    var settingsPageGeneralSubtitle: String {
        pick("界面语言、位置与版本信息。", "Language, position, and version information.")
    }
    var settingsSectionMood: String { pick("心情", "Mood") }
    var settingsSectionAppearance: String { pick("外观", "Appearance") }
    var settingsSectionEdge: String { pick("屏幕边缘", "Screen Edges") }
    var settingsSectionPresence: String { pick("互动", "Interaction") }
    var settingsGazeFollow: String { pick("鼠标靠近时眼神跟随", "Eyes follow cursor nearby") }
    var settingsGazeNote: String {
        pick("只在本机读取鼠标位置用于视线，不监听输入、不记录、不上报，也不需要额外系统权限。",
             "Reads pointer position locally only for gaze. No input monitoring, logging, upload, or extra permission.")
    }
    var settingsSectionNap: String { pick("空闲打盹", "Doze When Idle") }
    var settingsSectionPomodoro: String { pick("番茄钟", "Pomodoro") }
    var settingsSectionSitting: String { pick("久坐提醒", "Sitting Reminder") }
    var settingsSectionLanguage: String { pick("语言", "Language") }
    var settingsSectionSystemNotifications: String { pick("系统通知", "System Notifications") }
    var settingsSystemNotificationsSwitch: String { pick("使用系统通知", "Use system notifications") }
    var settingsNotificationsOff: String {
        pick("默认关闭；开启后需要 macOS 通知权限，仅用于番茄钟阶段结束和久坐提醒。",
             "Off by default. Turning it on requires macOS notification permission and is used only for pomodoro phase endings and sitting reminders.")
    }
    var settingsNotificationsPending: String {
        pick("正在等待系统通知授权…", "Waiting for notification permission…")
    }
    var settingsNotificationsOn: String {
        pick("已开启：番茄钟阶段结束和久坐提醒会同时发送 macOS 通知。",
             "On: pomodoro phase endings and sitting reminders will also send macOS notifications.")
    }
    var settingsNotificationsDenied: String {
        pick("通知权限未开启，请在「系统设置 → 通知 → DeskPet」中允许，或保持关闭仅使用气泡提醒。",
             "Notification permission is off. Allow DeskPet in System Settings → Notifications, or keep this off to use bubbles only.")
    }
    var settingsSectionPosition: String { pick("位置", "Position") }
    var settingsSectionAbout: String { pick("关于", "About") }
    var settingsCurrentMood: String { pick("当前心情", "Current mood") }
    func settingsMoodValue(_ mood: Mood, value: Int, auto: Bool) -> String {
        let suffix = auto ? pick(" · 每日自动", " · auto") : ""
        return "\(moodTitle(mood)) · \(value)/100\(suffix)"
    }
    var settingsManualMood: String { pick("手动切换心情", "Set mood manually") }
    var settingsManualMoodHint: String {
        pick("关闭「每日自动情绪」后可手动切换五档心情；选定后保持不变，点击小猫仍可增加情绪值。",
             "Turn off Daily auto mood to pick any mood manually. Your choice stays until you change it or pet the cat.")
    }
    var settingsCoat: String { pick("毛色", "Coat") }
    var settingsCustomImages: String { pick("自定义宠物图片", "Custom pet images") }
    var settingsCustomImagesNote: String {
        pick("图片仅保存在本机，不联网、不上传。",
             "Images stay on this Mac; nothing is uploaded.")
    }
    var settingsScale: String { pick("大小", "Size") }
    var settingsEdgeNote: String {
        pick("开启「去散步」后会把宠物贴到最近边缘并顺时针散步；也可在右键菜单快速开关。",
             "Going for a walk snaps the pet to the nearest edge and moves clockwise; you can also toggle it from the right-click menu.")
    }
    var settingsNapNote: String {
        pick("连续无互动达到等待时间后进入打盹；任意点击、拖动或右键都会唤醒。",
             "After the idle delay the pet dozes; any click, drag, or right-click wakes it.")
    }
    var settingsPomodoroNote: String {
        pick("25 分钟专注 + 5 分钟休息；阶段结束会冒气泡并短暂露出快乐表情。",
             "25 min focus + 5 min break; phase endings show a bubble and a brief happy expression.")
    }
    var settingsSittingNote: String {
        pick("默认通过宠物气泡和跳跃提醒；可在「通知」页开启系统通知。",
             "Reminders use the pet's bubble and hop by default; turn on system notifications in the Notifications page.")
    }
    var settingsLanguageLabel: String { pick("界面语言", "Interface language") }
    var settingsResetPositionLabel: String { pick("宠物位置", "Pet position") }
    var settingsResetPositionNote: String {
        pick("让宠物回到主屏幕右下角并取消贴边状态。",
             "Return the pet to the main screen's bottom-right corner and clear edge seating.")
    }
    var settingsStatus: String { pick("状态", "Status") }
    var settingsVersion: String { pick("版本", "Version") }
    var settingsPrivacyNote: String {
        pick("全部设置、位置与自定义图片只保存在本机，不联网、不上传。系统通知默认关闭，只有你在「通知」页开启时才会请求 macOS 通知权限。自定义图片只读取你在设置窗口中主动添加的文件。",
             "All settings, position, and custom images stay on this Mac. No network or uploads. System notifications are off by default; macOS notification permission is requested only when you turn them on in Notifications. Custom images read only files you add in Settings.")
    }
    var pomodoroMenuLabel: String { pick("番茄钟", "Pomodoro") }
    var sittingReminderLabel: String { pick("久坐提醒", "Sitting reminder") }

    // MARK: - VoiceOver 辅助功能

    var petAccessibilityLabel: String { pick("DeskPet 桌面宠物", "DeskPet desktop pet") }
    var petAccessibilityRoleDescription: String { pick("桌面宠物", "Desktop pet") }

    func petAccessibilityValue(mood: Mood, coat: CoatTheme, isResting: Bool, hasCustomImage: Bool = false) -> String {
        let state = isResting ? pick("正在打盹", "Dozing") : moodTitle(mood)
        if hasCustomImage {
            return pick("自定义图片，心情：\(state)", "Custom image, Mood: \(state)")
        }
        return pick("毛色：\(coatName(coat))，心情：\(state)", "Coat: \(coatName(coat)), Mood: \(state)")
    }

    var petAccessibilityHelp: String {
        pick("点按摸摸头；右键打开菜单，或按 Command 逗号打开设置，可调整语言、毛色、自定义图片、贴边去散步、番茄钟与打盹。",
             "Press to pat the cat; right-click for the menu or press Command-Comma for Settings to change language, coat, custom image, edge walks, pomodoro, and dozing.")
    }
}
