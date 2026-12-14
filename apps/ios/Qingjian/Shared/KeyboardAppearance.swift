import UIKit

/// 主 App 与键盘扩展共用的键盘主题、布局档位和共享偏好。
enum KeyboardAppearance {
    static let appGroup = "group.com.predestina.qingjian"
    static let themeKey = "keyboardTheme"
    static let heightKey = "keyboardHeight"
    static let spacingKey = "keyboardSpacing"
    static let layoutKey = "keyboardLayout"

    enum Theme: String, CaseIterable, Identifiable {
        case system
        case light
        case dark

        var id: String { rawValue }
        var title: String {
            switch self {
            case .system: "跟随系统"
            case .light: "浅色"
            case .dark: "深色"
            }
        }

        func palette(systemStyle: UIUserInterfaceStyle) -> Palette {
            let isDark = self == .dark || (self == .system && systemStyle == .dark)
            return isDark
                ? Palette(background: UIColor(white: 0.12, alpha: 1), key: UIColor(white: 0.23, alpha: 1),
                          functionKey: UIColor(white: 0.31, alpha: 1), text: .white, secondaryText: .lightGray,
                          detail: UIColor(white: 0.18, alpha: 1), border: UIColor(white: 0.38, alpha: 1))
                : Palette(background: UIColor(white: 0.84, alpha: 1), key: .white,
                          functionKey: UIColor(white: 0.76, alpha: 1), text: .black,
                          secondaryText: UIColor(white: 0.32, alpha: 1), detail: .white,
                          border: UIColor(white: 0.68, alpha: 1))
        }
    }

    enum Height: String, CaseIterable, Identifiable {
        case extraCompact
        case compact
        case standard
        case comfortable
        case extraComfortable

        var id: String { rawValue }
        var title: String {
            switch self {
            case .extraCompact: "特紧凑"
            case .compact: "紧凑"
            case .standard: "标准"
            case .comfortable: "舒适"
            case .extraComfortable: "特舒适"
            }
        }
        var points: CGFloat {
            switch self {
            case .extraCompact: 36
            case .compact: 42
            case .standard: 48
            case .comfortable: 54
            case .extraComfortable: 60
            }
        }
    }

    /// 按键布局：标准齐宽；空格加宽收窄底部功能键；
    /// 二行缩进把 asdf 行左右各缩进约半个键宽（近系统键盘手感）。
    enum Layout: String, CaseIterable, Identifiable {
        case standard
        case wideSpace
        case secondRowInset

        var id: String { rawValue }
        var title: String {
            switch self {
            case .standard: "标准"
            case .wideSpace: "空格加宽"
            case .secondRowInset: "二行缩进"
            }
        }
        var globeWidth: CGFloat { self == .wideSpace ? 36 : 42 }
        var functionWidth: CGFloat { self == .wideSpace ? 36 : 44 }
        var returnWidth: CGFloat { self == .wideSpace ? 54 : 68 }
        var backWidth: CGFloat { self == .wideSpace ? 50 : 62 }
    }

    enum Spacing: String, CaseIterable, Identifiable {
        case compact
        case standard
        case loose

        var id: String { rawValue }
        var title: String {
            switch self {
            case .compact: "紧凑"
            case .standard: "标准"
            case .loose: "宽松"
            }
        }
        var points: CGFloat {
            switch self {
            case .compact: 1
            case .standard: 2
            case .loose: 4
            }
        }
    }

    struct Palette {
        let background: UIColor
        let key: UIColor
        let functionKey: UIColor
        let text: UIColor
        let secondaryText: UIColor
        let detail: UIColor
        let border: UIColor
    }

    struct Settings {
        var theme: Theme = .system
        var height: Height = .standard
        var spacing: Spacing = .standard
        var layout: Layout = .standard

        /// 键盘总高估算：候选栏（按键高 + 4）+ 四行按键
        /// + 行间与上下边距共 6 份间距。面板页同为三行 + 底部行，口径一致。
        var estimatedTotalHeight: CGFloat {
            height.points * 5 + 4 + spacing.points * 6
        }
    }

    static func load(from defaults: UserDefaults?) -> Settings {
        guard let defaults else { return Settings() }
        return Settings(
            theme: defaults.string(forKey: themeKey).flatMap(Theme.init(rawValue:)) ?? .system,
            height: defaults.string(forKey: heightKey).flatMap(Height.init(rawValue:)) ?? .standard,
            spacing: defaults.string(forKey: spacingKey).flatMap(Spacing.init(rawValue:)) ?? .standard,
            layout: defaults.string(forKey: layoutKey).flatMap(Layout.init(rawValue:)) ?? .standard
        )
    }

    static func save(_ settings: Settings) -> Bool {
        guard FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroup) != nil else { return false }
        guard let defaults = UserDefaults(suiteName: appGroup) else { return false }
        defaults.set(settings.theme.rawValue, forKey: themeKey)
        defaults.set(settings.height.rawValue, forKey: heightKey)
        defaults.set(settings.spacing.rawValue, forKey: spacingKey)
        defaults.set(settings.layout.rawValue, forKey: layoutKey)
        defaults.synchronize()
        let stored = load(from: defaults)
        return stored.theme == settings.theme && stored.height == settings.height
            && stored.spacing == settings.spacing && stored.layout == settings.layout
    }
}
