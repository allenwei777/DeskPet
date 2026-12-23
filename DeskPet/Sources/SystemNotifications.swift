import Foundation
import UserNotifications

/// 系统通知偏好：默认关闭；只有用户主动开启时才请求 macOS 通知权限
enum SystemNotificationPrefs {
    static let enabledKey = "deskpet.notifications.enabled"

    static func loadEnabled(from defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: enabledKey)
    }

    static func saveEnabled(_ enabled: Bool, to defaults: UserDefaults = .standard) {
        defaults.set(enabled, forKey: enabledKey)
    }
}

/// 轻量 UserNotifications 封装：请求授权与发送本地通知
final class SystemNotificationManager {
    static let shared = SystemNotificationManager()

    private init() {}

    func requestAuthorization(completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, error in
            let ok = granted && error == nil
            DispatchQueue.main.async { completion(ok) }
        }
    }

    func send(body: String) {
        let content = UNMutableNotificationContent()
        content.title = "DeskPet"
        content.body = body
        content.sound = .default
        let request = UNNotificationRequest(identifier: UUID().uuidString,
                                            content: content,
                                            trigger: nil)
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }
}
