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

        /// 配色照 iOS 系统键盘：浅色背景 #D1D3D9、字母键白、功能键 #ABB0BA；
        /// 深色背景近黑、字母键 #3A3A3C、功能键反比字母键暗一档（与系统一致）。
        /// gloss 是候选英文专用色——学习是核心功能，英文要一眼看得见，
        /// 用蓝色与中文拉开，不再用灰字弱化。
        func palette(systemStyle: UIUserInterfaceStyle) -> Palette {
            let isDark = self == .dark || (self == .system && systemStyle == .dark)
            return isDark
                ? Palette(background: UIColor(red: 0.11, green: 0.11, blue: 0.12, alpha: 1),
                          key: UIColor(red: 0.23, green: 0.23, blue: 0.24, alpha: 1),
                          functionKey: UIColor(red: 0.16, green: 0.16, blue: 0.17, alpha: 1),
                          text: .white, secondaryText: UIColor(white: 0.72, alpha: 1),
                          detail: UIColor(red: 0.17, green: 0.17, blue: 0.18, alpha: 1),
                          border: UIColor(white: 0.32, alpha: 1),
                          candidateBar: UIColor(red: 0.11, green: 0.11, blue: 0.12, alpha: 1),
                          keyShadow: UIColor.black.withAlphaComponent(0.55),
                          pressedKey: UIColor(red: 0.32, green: 0.32, blue: 0.34, alpha: 1),
                          pressedFunctionKey: UIColor(white: 0.96, alpha: 1),
                          gloss: UIColor(red: 0.45, green: 0.68, blue: 1.0, alpha: 1))
                : Palette(background: UIColor(red: 0.82, green: 0.83, blue: 0.85, alpha: 1),
                          key: .white,
                          functionKey: UIColor(red: 0.67, green: 0.69, blue: 0.73, alpha: 1),
                          text: .black, secondaryText: UIColor(white: 0.38, alpha: 1),
                          detail: .white,
                          border: UIColor(red: 0.72, green: 0.74, blue: 0.78, alpha: 1),
                          candidateBar: UIColor(red: 0.82, green: 0.83, blue: 0.85, alpha: 1),
                          keyShadow: UIColor(red: 0.45, green: 0.47, blue: 0.52, alpha: 0.9),
                          pressedKey: UIColor(red: 0.67, green: 0.69, blue: 0.73, alpha: 1),
                          pressedFunctionKey: .white,
                          gloss: UIColor(red: 0.05, green: 0.32, blue: 0.85, alpha: 1))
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
            case .standard: 43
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
            case .standard: 3
            case .loose: 5
            }
        }

        var horizontalPoints: CGFloat {
            switch self {
            case .compact: 4
            case .standard: 6
            case .loose: 8
            }
        }

        var verticalPoints: CGFloat {
            switch self {
            case .compact: 8
            case .standard: 10
            case .loose: 12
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
        /// 候选栏底色（比键盘背景亮一档，近系统候选条）。
        let candidateBar: UIColor
        /// 按键底部细阴影色（系统键盘的键下沿）。
        let keyShadow: UIColor
        let pressedKey: UIColor
        let pressedFunctionKey: UIColor
        /// 候选英文释义色。
        let gloss: UIColor
    }

    struct Settings {
        var theme: Theme = .system
        var height: Height = .standard
        var spacing: Spacing = .standard
        var layout: Layout = .standard

        /// 候选栏高：双行（中文 + 英文释义）常显，比单行候选高一截；
        /// 跟按键高档位走但有下限，紧凑档也不挤英文。
        var candidateBarHeight: CGFloat { max(54, height.points + 10) }

        /// 键盘总高估算：候选栏 + 四行按键
        /// + 行间与上下边距共 6 份间距。面板页同为三行 + 底部行，口径一致。
        var estimatedTotalHeight: CGFloat {
            candidateBarHeight + height.points * 4 + spacing.verticalPoints * 4 + 6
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
