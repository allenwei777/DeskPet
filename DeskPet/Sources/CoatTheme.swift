import AppKit

/// 一只猫的整套矢量配色（描边、毛色、内耳、五官、肚皮、腮红、鼻子、尾巴、泪滴、爱心、可选斑纹）
struct CatPalette {
    let outline: NSColor
    let fur: NSColor
    let earInner: NSColor
    let ink: NSColor
    let belly: NSColor
    let blush: NSColor
    let nose: NSColor
    let tail: NSColor
    let tear: NSColor
    let heart: NSColor
    let patch: NSColor?
}

/// 可切换的毛色主题；默认奶油（保持现有外观不变）
enum CoatTheme: String, CaseIterable {
    case cream
    case orange
    case tuxedo
    case black
    case white

    static let defaultCoat: CoatTheme = .cream

    var palette: CatPalette {
        switch self {
        case .cream:
            return CatPalette(
                outline: Self.rgb(0.29, 0.22, 0.20),
                fur: Self.rgb(1.0, 0.97, 0.93),
                earInner: Self.rgb(1.0, 0.78, 0.82),
                ink: Self.rgb(0.16, 0.13, 0.12),
                belly: NSColor(calibratedWhite: 1.0, alpha: 0.75),
                blush: Self.rgb(1.0, 0.58, 0.64),
                nose: Self.rgb(0.95, 0.55, 0.60),
                tail: Self.rgb(1.0, 0.97, 0.93),
                tear: Self.rgb(0.45, 0.72, 1.0, 0.92),
                heart: Self.rgb(1.0, 0.45, 0.55, 0.9),
                patch: nil
            )
        case .orange:
            return CatPalette(
                outline: Self.rgb(0.42, 0.25, 0.14),
                fur: Self.rgb(0.98, 0.66, 0.36),
                earInner: Self.rgb(1.0, 0.78, 0.72),
                ink: Self.rgb(0.22, 0.14, 0.10),
                belly: Self.rgb(1.0, 0.91, 0.79, 0.85),
                blush: Self.rgb(1.0, 0.48, 0.50),
                nose: Self.rgb(0.90, 0.45, 0.50),
                tail: Self.rgb(0.98, 0.66, 0.36),
                tear: Self.rgb(0.45, 0.72, 1.0, 0.92),
                heart: Self.rgb(1.0, 0.45, 0.55, 0.9),
                patch: nil
            )
        case .tuxedo:
            let charcoal = Self.rgb(0.14, 0.14, 0.18)
            return CatPalette(
                outline: Self.rgb(0.10, 0.10, 0.13),
                fur: Self.rgb(0.98, 0.98, 0.99),
                earInner: Self.rgb(1.0, 0.74, 0.78),
                ink: Self.rgb(0.10, 0.10, 0.13),
                belly: NSColor(calibratedWhite: 1.0, alpha: 0.9),
                blush: Self.rgb(1.0, 0.56, 0.62),
                nose: Self.rgb(0.95, 0.52, 0.58),
                tail: charcoal,
                tear: Self.rgb(0.45, 0.72, 1.0, 0.92),
                heart: Self.rgb(1.0, 0.45, 0.55, 0.9),
                patch: charcoal
            )
        case .black:
            return CatPalette(
                outline: Self.rgb(0.06, 0.06, 0.09),
                fur: Self.rgb(0.20, 0.20, 0.26),
                earInner: Self.rgb(0.58, 0.40, 0.52),
                ink: Self.rgb(0.96, 0.80, 0.40),
                belly: Self.rgb(0.27, 0.27, 0.34, 0.7),
                blush: Self.rgb(0.95, 0.45, 0.57),
                nose: Self.rgb(0.90, 0.50, 0.60),
                tail: Self.rgb(0.20, 0.20, 0.26),
                tear: Self.rgb(0.50, 0.78, 1.0, 0.95),
                heart: Self.rgb(1.0, 0.50, 0.62, 0.95),
                patch: nil
            )
        case .white:
            return CatPalette(
                outline: Self.rgb(0.42, 0.42, 0.48),
                fur: Self.rgb(0.99, 0.99, 1.0),
                earInner: Self.rgb(1.0, 0.80, 0.84),
                ink: Self.rgb(0.18, 0.18, 0.24),
                belly: NSColor(calibratedWhite: 1.0, alpha: 0.9),
                blush: Self.rgb(1.0, 0.62, 0.68),
                nose: Self.rgb(0.95, 0.55, 0.62),
                tail: Self.rgb(0.99, 0.99, 1.0),
                tear: Self.rgb(0.45, 0.72, 1.0, 0.92),
                heart: Self.rgb(1.0, 0.45, 0.55, 0.9),
                patch: nil
            )
        }
    }

    private static func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor {
        NSColor(calibratedRed: r, green: g, blue: b, alpha: a)
    }
}

/// 毛色偏好的持久化；非法值回退默认奶油
enum AppearancePrefs {
    static let coatKey = "deskpet.appearance.coat"

    static func loadCoat(from defaults: UserDefaults = .standard) -> CoatTheme {
        guard let raw = defaults.string(forKey: coatKey),
              let coat = CoatTheme(rawValue: raw) else {
            return CoatTheme.defaultCoat
        }
        return coat
    }

    static func saveCoat(_ coat: CoatTheme, to defaults: UserDefaults = .standard) {
        defaults.set(coat.rawValue, forKey: coatKey)
    }
}
