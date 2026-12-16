import AVFoundation
import UIKit

/// 青简键盘：拼音组句 + 候选译词（显示英文、点译词上屏英文），
/// 中/英切换、123 数字页、符号页、剪贴板历史、常用短语、Shift 大写。
/// 中文模式点 Shift 切英文大写（搜狗式）；英文模式 Shift 单击下一字母大写、双击锁定。
final class KeyboardViewController: UIInputViewController, UIInputViewAudioFeedback {
    private enum Mode { case chinese, english, numbers, symbols, clipboard, phrases }
    private enum Shift { case off, on, caps }

    private let engine = QingjianEngine.shared
    private var appearance = KeyboardAppearance.load(from: UserDefaults(suiteName: KeyboardAppearance.appGroup))
    private var palette: KeyboardAppearance.Palette {
        appearance.theme.palette(systemStyle: traitCollection.userInterfaceStyle)
    }
    private var mode: Mode = .chinese
    private var needsCustomInputModeSwitchKey = false
    private var symbolCategory: SymbolCatalog.Category = .frequent
    private var modeBeforeNumbers: Mode = .chinese
    private var modeBeforeClipboard: Mode = .chinese
    private var modeBeforePhrases: Mode = .chinese
    private var shift: Shift = .off
    private var lastShiftTap: Date?

    private var rootStack: UIStackView!
    private var geometryScale: CGFloat = 1
    private var edgeConstraints: [NSLayoutConstraint] = []
    private var pressedKeyColors: [ObjectIdentifier: UIColor] = [:]
    private var candidateButtons: [UIButton] = []
    private var glossButtons: [UIButton] = []
    private var candidateCells: [UIView] = []
    /// 首选候选音标缓存（候选词没变就不重复查详情）。
    private var firstIpaCache: (word: String, gloss: String, ipa: String)?
    private var preeditLabel: UILabel!
    private var backspaceTimer: Timer?
    private var backspaceStartedAt: Date?
    private var didLongPressBackspace = false
    private var didLongPressAccent = false
    /// 空格拖动移光标（系统键盘式触控板）：已应用的字符位移与松手后
    /// 短暂抑制空格上屏的截止时间（拖动松手不该再补一个空格）。
    private var spacePanAppliedChars = 0
    private var suppressSpaceTapUntil: Date?
    private var lastSpaceTap: Date?
    /// 长按候选的释义详情面板（全部释义+词性+音标，点一条上屏那条英文）。
    private var detailPanel: UIView?
    /// 候选栏容器（上屏学习条盖在它上面）。
    private var candidateBarContainer: UIView?
    /// 上屏学习条：中文上屏后短暂显示「中文 英文 音标」+ 收藏钮，
    /// 趁刚打完这个词再看一眼英文；继续打字或 3 秒后自动消失，不挡节奏。
    private var commitStrip: UIView?
    private var commitStripTimer: Timer?
    private let speechSynthesizer = AVSpeechSynthesizer()
    /// 空闲复习条：没在组句时候选栏不空着，显示待复习生词
    /// （英文+音标先行、点一下看中文、认识/忘了直接推进复习），
    /// 没有到期词时显示每日一词。开始打字立刻让位给候选。
    private var idleStrip: UIView?
    private var reverseStrip: UIView?
    private var reverseStripKey: String?
    private var idleStripKey: String?
    private var idleRevealed = false
    private var idleDailyCache: (day: String, word: QingjianEngine.DailyWord?)?
    /// 候选展开钮与展开面板：引擎最多给 32 个候选，候选栏只露 5 个，
    /// 其余以前够不着；点 ∨ 展开全部（中文+英文双行），点选上屏。
    private var expandButton: UIButton?
    private var expandedPanel: UIView?
    /// 按键放大预览：按下字母/数字/标点键时键上方浮出大字气泡，
    /// 和系统键盘一样，手指挡住键面也看得清按的是哪个，松手消失。
    private var keyPopup: UIView?
    private var accentVariantPanel: UIView?
    /// 回车键：文字随宿主输入框类型变（搜索/发送/完成…），系统键盘式。
    private weak var returnButton: UIButton?

    var enableInputClicksWhenVisible: Bool { true }

    override func viewDidLoad() {
        super.viewDidLoad()
        buildUI()
        updateUI()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        needsCustomInputModeSwitchKey = needsInputModeSwitchKey
        appearance = KeyboardAppearance.load(from: UserDefaults(suiteName: KeyboardAppearance.appGroup))
        // 只调四边边距；centerX/width 上限约束的 constant 不能动，
        // 误改 width 会把键盘压成 3pt 宽（第49轮实证）。
        edgeConstraints.forEach { constraint in
            switch constraint.firstAttribute {
            case .trailing, .bottom:
                constraint.constant = -3
            case .leading, .top:
                constraint.constant = 3
            default:
                break
            }
        }
        rebuildRows()
        // 主 App 里改的译词、模糊音、双拼方案、简繁输出与个人词库，键盘出现时同步。
        engine.applyGlossPref()
        engine.applyLearningPref()
        engine.syncCandidateLearningGeneration()
        engine.applyFuzzyPref()
        engine.applyShuangpinPref()
        engine.applyTraditionalPref()
        engine.reloadPersonalGlossary()
        // 扩展进程常驻：上次收起时没上屏的组句是残留，清掉再开始，
        // 不然切 App 回来拼音接着上次的、拼出重复词。
        engine.reset()
        hideCommitStrip()
        engine.reportExtensionDiagnostics()
        captureClipboardIfChanged()
        updateUI()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        guard appearance.theme == .system,
              previousTraitCollection?.userInterfaceStyle != traitCollection.userInterfaceStyle else { return }
        rebuildRows()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // 竖屏不收缩：键盘高度由系统按内容给，available 恒小于总高会误缩键高。
        // 不能用键盘自身宽高判横竖（竖屏键盘也宽大于高），看窗口方向。
        let isLandscape = view.window?.windowScene?.interfaceOrientation.isLandscape ?? false
        guard isLandscape else {
            if geometryScale != 1 { geometryScale = 1; rebuildRows() }
            return
        }
        let available = max(1, view.bounds.height - 6)
        let fixedCandidateHeight = appearance.candidateBarHeight
        let flexibleHeight = appearance.height.points * 4
            + appearance.spacing.verticalPoints * 4
        let scale = min(1, max(0.65, available / (flexibleHeight + fixedCandidateHeight)))
        guard abs(scale - geometryScale) > 0.02 else { return }
        geometryScale = scale
        rebuildRows()
    }

    /// 宿主换了输入框（或同一框改了类型）时回车键文字跟着变，
    /// 不用等键盘收起再弹。textDidChange 在焦点切换时也会回调。
    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        updateReturnKey()
        updateUI()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stopBackspaceTimer()
        didLongPressBackspace = false
        engine.flush()
        engine.reportExtensionDiagnostics()
        hideGlossDetail()
        hideCommitStrip()
        hideExpandedPanel()
        hideAccentVariantPanel()
    }

    // MARK: - UI 骨架

    private func buildUI() {
        view.backgroundColor = palette.background
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = appearance.spacing.verticalPoints * geometryScale
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        edgeConstraints = [
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 3),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -3),
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.widthAnchor.constraint(lessThanOrEqualToConstant: 760),
            // 窄屏撑满（减边距），宽屏被 760 上限截住居中；
            // 999 优先级让上限在宽屏时胜出，窄屏时等宽生效。
            {
                let fill = stack.widthAnchor.constraint(
                    equalTo: view.widthAnchor, constant: -6)
                fill.priority = UILayoutPriority(999)
                return fill
            }(),
            stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 3),
            stack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -3),
        ]
        NSLayoutConstraint.activate(edgeConstraints)
        rootStack = stack
        rebuildRows()
    }

    private func rebuildRows() {
        stopBackspaceTimer()
        didLongPressBackspace = false
        hideKeyPopup()
        hideAccentVariantPanel()
        hideIdleStrip()
        hideReverseStrip()
        hideCommitStrip()
        hideExpandedPanel()
        view.backgroundColor = palette.background
        for v in rootStack.arrangedSubviews {
            rootStack.removeArrangedSubview(v)
            v.removeFromSuperview()
        }
        candidateButtons = []
        glossButtons = []
        candidateCells = []
        rootStack.addArrangedSubview(makeCandidateBar())
        switch mode {
        case .chinese, .english:
            let upper = mode == .english && shift != .off
            rootStack.addArrangedSubview(makeLetterRow("qwertyuiop", upper: upper))
            rootStack.addArrangedSubview(makeLetterRow("asdfghjkl", upper: upper, secondRow: true))
            rootStack.addArrangedSubview(makeThirdLetterRow(upper: upper))
        case .numbers:
            rootStack.addArrangedSubview(makeDirectRow(["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]))
            rootStack.addArrangedSubview(makeDirectRow(["-", "/", ":", ";", "(", ")", "$", "&", "@", "\""]))
            rootStack.addArrangedSubview(makeSymbolThirdRow(pageKey: "#+=", puncts: [".", ",", "?", "!", "'"]))
        case .symbols:
            rootStack.addArrangedSubview(makeSymbolPanel())
        case .clipboard:
            rootStack.addArrangedSubview(makeClipboardPanel())
        case .phrases:
            rootStack.addArrangedSubview(makePhrasePanel())
        }
        rootStack.addArrangedSubview(makeBottomRow())
        updateUI()
    }

    // MARK: - 候选栏（候选 + 译词）

    private func makeCandidateBar() -> UIView {
        // 候选栏与键盘共用底色，以细线分开，避免独立卡片感。
        let container = UIView()
        container.backgroundColor = palette.candidateBar
        container.layer.borderColor = palette.border.withAlphaComponent(0.45).cgColor
        container.layer.borderWidth = 0
        container.accessibilityIdentifier = "candidateBar"
        container.heightAnchor.constraint(
            equalToConstant: max(44, appearance.candidateBarHeight * geometryScale)).isActive = true
        candidateBarContainer = container
        let divider = UIView()
        divider.backgroundColor = palette.border.withAlphaComponent(0.55)
        divider.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(divider)
        NSLayoutConstraint.activate([
            divider.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            divider.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            divider.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            divider.heightAnchor.constraint(equalToConstant: 0.5),
        ])

        let bar = UIStackView()
        bar.axis = .horizontal
        bar.spacing = 3
        bar.distribution = .fill
        bar.alignment = .fill
        bar.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(bar)
        NSLayoutConstraint.activate([
            bar.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 3),
            bar.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -3),
            bar.topAnchor.constraint(equalTo: container.topAnchor),
            bar.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        ])

        let preedit = UILabel()
        preedit.textAlignment = .center
        preedit.font = .systemFont(ofSize: 12)
        preedit.textColor = palette.secondaryText
        preedit.adjustsFontSizeToFitWidth = true
        preedit.minimumScaleFactor = 0.6
        preedit.accessibilityIdentifier = "preeditLabel"
        preedit.widthAnchor.constraint(equalToConstant: 42).isActive = true
        preeditLabel = preedit
        bar.addArrangedSubview(preedit)

        // 4 个候选格、首格加宽：右侧工具区保留稳定触控宽度，
        // 格子太窄英文只能截断，学不到东西。
        let cells = UIStackView()
        cells.axis = .horizontal
        cells.spacing = 2
        cells.distribution = .fill
        for i in 0..<4 {
            cells.addArrangedSubview(makeCandidateCell(i))
        }
        if candidateCells.count == 4 {
            candidateCells[0].widthAnchor.constraint(
                equalTo: candidateCells[1].widthAnchor, multiplier: 1.5).isActive = true
        }
        bar.addArrangedSubview(cells)

        // 展开钮：候选超过 5 个才露出来（updateUI 控制显隐），
        // 样式照系统键盘候选条右端的 ∨。
        let expand = UIButton(type: .system)
        expand.setImage(UIImage(systemName: "chevron.down",
                                withConfiguration: UIImage.SymbolConfiguration(pointSize: 12, weight: .medium)),
                        for: .normal)
        expand.tintColor = palette.secondaryText
        expand.widthAnchor.constraint(equalToConstant: 26).isActive = true
        expand.accessibilityIdentifier = "candidateExpand"
        expand.accessibilityLabel = "展开全部候选"
        expand.isHidden = true
        addPressedFeedback(to: expand)
        expand.addAction(UIAction { [weak self] _ in self?.toggleExpandedPanel() }, for: .touchUpInside)
        expandButton = expand
        bar.addArrangedSubview(expand)

        if mode == .chinese || mode == .english {
            let tools = UIStackView()
            tools.axis = .horizontal
            tools.spacing = 2
            tools.distribution = .fillEqually
            tools.widthAnchor.constraint(equalToConstant: 112).isActive = true
            let entries: [(symbol: String, id: String, label: String, action: () -> Void)] = [
                (
                    mode == .chinese ? "character.book.closed" : "character.book.closed.fill",
                    "key_mode", "切换中英文", { [weak self] in
                    guard let self else { return }
                    self.switchMode(self.mode == .chinese ? .english : .chinese)
                    }
                ),
                ("doc.on.clipboard", "key_clipboard", "剪贴", { [weak self] in self?.openClipboard() }),
                ("text.quote", "key_phrases", "短语", { [weak self] in self?.switchMode(.phrases) }),
            ]
            for (symbol, id, label, action) in entries {
                let button = makeKeyButton(title: "", id: id, action: action)
                button.setImage(UIImage(systemName: symbol,
                                        withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .regular)),
                                for: .normal)
                button.tintColor = palette.secondaryText
                button.backgroundColor = .clear
                button.layer.shadowOpacity = 0
                button.accessibilityLabel = label
                button.widthAnchor.constraint(greaterThanOrEqualToConstant: 36).isActive = true
                tools.addArrangedSubview(button)
            }
            bar.addArrangedSubview(tools)
        }
        return container
    }

    // MARK: - 候选展开面板

    private func toggleExpandedPanel() {
        if expandedPanel != nil { hideExpandedPanel() } else { showExpandedPanel() }
    }

    private func hideExpandedPanel() {
        expandedPanel?.removeFromSuperview()
        expandedPanel = nil
    }

    /// 展开全部候选：盖住键区的面板，4 列网格可滚动，
    /// 每格中文+英文双行（英文常显不打折），点中文上屏中文、
    /// 点英文上屏英文，选完自动收起；∧ 或再点 ∨ 收起不选。
    private func showExpandedPanel() {
        guard mode == .chinese, engine.isComposing,
              let container = candidateBarContainer else { return }
        let cands = engine.candidates
        let glosses = engine.candidateGlosses
        guard cands.count > 5 else { return }
        hideExpandedPanel()
        hideGlossDetail()
        let panel = UIView()
        panel.backgroundColor = palette.background
        panel.layer.cornerRadius = 8
        panel.layer.shadowColor = palette.keyShadow.cgColor
        panel.layer.shadowOffset = CGSize(width: 0, height: 1)
        panel.layer.shadowRadius = 0
        panel.layer.shadowOpacity = 1
        panel.accessibilityIdentifier = "expandedCandidatePanel"
        panel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(panel)
        NSLayoutConstraint.activate([
            panel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: appearance.spacing.points),
            panel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -appearance.spacing.points),
            panel.topAnchor.constraint(equalTo: container.bottomAnchor, constant: appearance.spacing.points),
            panel.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -appearance.spacing.points),
        ])

        let header = UIStackView()
        header.axis = .horizontal
        header.alignment = .center
        header.translatesAutoresizingMaskIntoConstraints = false
        panel.addSubview(header)
        let title = UILabel()
        title.text = "全部候选 · \(cands.count) 个"
        title.font = .systemFont(ofSize: 13, weight: .medium)
        title.textColor = palette.secondaryText
        title.accessibilityIdentifier = "expandedTitle"
        header.addArrangedSubview(title)
        let close = UIButton(type: .system)
        close.setImage(UIImage(systemName: "chevron.up",
                               withConfiguration: UIImage.SymbolConfiguration(pointSize: 13, weight: .semibold)),
                       for: .normal)
        close.tintColor = palette.secondaryText
        close.widthAnchor.constraint(equalToConstant: 40).isActive = true
        close.heightAnchor.constraint(equalToConstant: 30).isActive = true
        close.accessibilityIdentifier = "candidateExpandClose"
        close.accessibilityLabel = "收起候选"
        close.addAction(UIAction { [weak self] _ in self?.hideExpandedPanel() }, for: .touchUpInside)
        header.addArrangedSubview(close)
        NSLayoutConstraint.activate([
            header.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 12),
            header.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -4),
            header.topAnchor.constraint(equalTo: panel.topAnchor, constant: 2),
            header.heightAnchor.constraint(equalToConstant: 30),
        ])

        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.showsVerticalScrollIndicator = false
        scroll.accessibilityIdentifier = "expandedScroll"
        panel.addSubview(scroll)
        let grid = UIStackView()
        grid.axis = .vertical
        grid.spacing = appearance.spacing.points
        grid.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(grid)
        let perRow = 4
        for start in stride(from: 0, to: cands.count, by: perRow) {
            let row = UIStackView()
            row.axis = .horizontal
            row.spacing = appearance.spacing.points
            row.distribution = .fillEqually
            row.heightAnchor.constraint(equalToConstant: 56).isActive = true
            for i in start..<min(start + perRow, cands.count) {
                row.addArrangedSubview(makeExpandedCell(
                    i, word: cands[i], gloss: i < glosses.count ? glosses[i] : ""))
            }
            for _ in row.arrangedSubviews.count..<perRow {
                row.addArrangedSubview(UIView())
            }
            grid.addArrangedSubview(row)
        }
        NSLayoutConstraint.activate([
            scroll.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: appearance.spacing.points),
            scroll.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -appearance.spacing.points),
            scroll.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 2),
            scroll.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -appearance.spacing.points),
            grid.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            grid.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            grid.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            grid.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            grid.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),
        ])
        expandedPanel = panel
    }

    private func makeExpandedCell(_ i: Int, word: String, gloss: String) -> UIView {
        let cell = UIView()
        cell.backgroundColor = palette.key
        applyKeyStyle(cell)
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 0
        stack.translatesAutoresizingMaskIntoConstraints = false
        cell.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: cell.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: cell.trailingAnchor),
            stack.topAnchor.constraint(equalTo: cell.topAnchor),
            stack.bottomAnchor.constraint(equalTo: cell.bottomAnchor),
        ])
        let cand = UIButton(type: .system)
        cand.setTitle(word, for: .normal)
        cand.titleLabel?.font = .systemFont(ofSize: 18)
        cand.titleLabel?.adjustsFontSizeToFitWidth = true
        cand.titleLabel?.minimumScaleFactor = 0.6
        cand.setTitleColor(palette.text, for: .normal)
        cand.accessibilityIdentifier = "expandedCandidate_\(i)"
        cand.addAction(UIAction { [weak self] _ in
            self?.hideExpandedPanel()
            self?.tapCandidate(i)
        }, for: .touchUpInside)
        stack.addArrangedSubview(cand)
        let glossBtn = UIButton(type: .system)
        glossBtn.setTitle(gloss, for: .normal)
        glossBtn.titleLabel?.font = .systemFont(ofSize: 12, weight: .medium)
        glossBtn.titleLabel?.adjustsFontSizeToFitWidth = true
        glossBtn.titleLabel?.minimumScaleFactor = 0.7
        glossBtn.titleLabel?.lineBreakMode = .byTruncatingTail
        glossBtn.setTitleColor(palette.gloss, for: .normal)
        glossBtn.accessibilityIdentifier = "expandedGloss_\(i)"
        glossBtn.heightAnchor.constraint(equalToConstant: 19).isActive = true
        glossBtn.addAction(UIAction { [weak self] _ in
            self?.hideExpandedPanel()
            self?.tapGloss(i)
        }, for: .touchUpInside)
        stack.addArrangedSubview(glossBtn)
        return cell
    }


    /// 一个候选格：上行中文（点上屏中文），下行英文释义常显（点上屏英文）。
    /// 日常打字顺便学英文是核心功能，英文不藏长按里、字号颜色都要看得见。
    private func makeCandidateCell(_ i: Int) -> UIView {
        let cell = UIView()
        cell.backgroundColor = .clear
        cell.layer.cornerRadius = 0
        candidateCells.append(cell)
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 0
        stack.translatesAutoresizingMaskIntoConstraints = false
        cell.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: cell.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: cell.trailingAnchor),
            stack.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
            stack.heightAnchor.constraint(equalToConstant: 46 * geometryScale),
        ])

        let cand = UIButton(type: .system)
        cand.titleLabel?.font = .systemFont(ofSize: 18)
        cand.heightAnchor.constraint(equalToConstant: 29 * geometryScale).isActive = true
        cand.titleLabel?.adjustsFontSizeToFitWidth = true
        cand.titleLabel?.minimumScaleFactor = 0.6
        cand.setTitleColor(palette.text, for: .normal)
        cand.accessibilityIdentifier = "candidate_\(i)"
        cand.tag = i
        addPressedFeedback(to: cand, updatesButtonBackground: false, highlight: { [weak self, weak cell] in
            cell?.backgroundColor = self?.palette.pressedKey
        }, restore: { [weak cell] in
            cell?.backgroundColor = .clear
        })
        cand.addAction(UIAction { [weak self] _ in self?.tapCandidate(i) }, for: .touchUpInside)
        let candLP = UILongPressGestureRecognizer(
            target: self, action: #selector(candidateLongPress(_:)))
        candLP.minimumPressDuration = 0.45
        cand.addGestureRecognizer(candLP)
        candidateButtons.append(cand)
        stack.addArrangedSubview(cand)

        let gloss = UIButton(type: .system)
        gloss.titleLabel?.font = .systemFont(ofSize: i == 0 ? 12.5 : 12,
                                             weight: i == 0 ? .semibold : .medium)
        gloss.titleLabel?.adjustsFontSizeToFitWidth = true
        gloss.titleLabel?.minimumScaleFactor = 0.7
        gloss.titleLabel?.lineBreakMode = .byTruncatingTail
        gloss.setTitleColor(palette.gloss, for: .normal)
        gloss.accessibilityIdentifier = "gloss_\(i)"
        gloss.tag = i
        gloss.heightAnchor.constraint(equalToConstant: 17 * geometryScale).isActive = true
        addPressedFeedback(to: gloss, updatesButtonBackground: false, highlight: { [weak self, weak cell] in
            cell?.backgroundColor = self?.palette.pressedKey
        }, restore: { [weak cell] in
            cell?.backgroundColor = .clear
        })
        gloss.addAction(UIAction { [weak self] _ in self?.tapGloss(i) }, for: .touchUpInside)
        let glossLP = UILongPressGestureRecognizer(
            target: self, action: #selector(candidateLongPress(_:)))
        glossLP.minimumPressDuration = 0.45
        gloss.addGestureRecognizer(glossLP)
        glossButtons.append(gloss)
        stack.addArrangedSubview(gloss)
        return cell
    }

    // MARK: - 上屏学习条

    /// 中文候选上屏后调用：候选栏短暂变成学习条，
    /// 「你好  hello /həˈloʊ/」+ ☆收藏。只在上屏文本与候选词
    /// 完全一致时显示（整句上屏时首选释义对不上整句，不误导）。
    private func showCommitStrip(word: String, sense: QingjianEngine.GlossSense) {
        guard let container = candidateBarContainer, !sense.text.isEmpty else { return }
        hideCommitStrip()
        let strip = UIView()
        strip.backgroundColor = palette.candidateBar
        strip.layer.cornerRadius = 0
        strip.accessibilityIdentifier = "commitStrip"
        strip.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(strip)
        addStripDivider(to: strip)
        NSLayoutConstraint.activate([
            strip.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            strip.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -118), // 右端让出候选栏工具区（112+边距），学习条不盖中英/剪贴/短语
            strip.topAnchor.constraint(equalTo: container.topAnchor),
            strip.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        ])
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 8
        row.alignment = .center
        row.translatesAutoresizingMaskIntoConstraints = false
        strip.addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: strip.leadingAnchor, constant: 14),
            row.trailingAnchor.constraint(equalTo: strip.trailingAnchor, constant: -10),
            row.topAnchor.constraint(equalTo: strip.topAnchor),
            row.bottomAnchor.constraint(equalTo: strip.bottomAnchor),
        ])
        let label = UILabel()
        let learningText = NSMutableAttributedString(
            string: "\(word)  ",
            attributes: [.foregroundColor: palette.text,
                         .font: UIFont.systemFont(ofSize: 14, weight: .medium)])
        learningText.append(NSAttributedString(
            string: sense.text,
            attributes: [.foregroundColor: palette.gloss,
                         .font: UIFont.systemFont(ofSize: 13, weight: .regular)]))
        if !sense.ipa.isEmpty {
            learningText.append(NSAttributedString(
                string: "  \(sense.ipa)",
                attributes: [.foregroundColor: palette.secondaryText,
                             .font: UIFont.systemFont(ofSize: 12, weight: .regular)]))
        }
        label.attributedText = learningText
        label.accessibilityLabel = "\(word)，\(sense.text) \(sense.ipa)"
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.7
        label.accessibilityIdentifier = "commitStripLabel"
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        row.addArrangedSubview(label)
        if !sense.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            row.addArrangedSubview(makeSpeakButton(
                word: sense.text, identifier: "commitSpeak"))
        }
        let star = UIButton(type: .system)
        let collected = engine.wordbookContains(chinese: word, english: sense.text)
        star.setImage(UIImage(systemName: collected ? "star.fill" : "star",
                              withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .regular)), for: .normal)
        star.tintColor = palette.secondaryText
        star.accessibilityLabel = collected ? "已收藏" : "收藏"
        star.widthAnchor.constraint(equalToConstant: 32).isActive = true
        star.heightAnchor.constraint(equalToConstant: 34).isActive = true
        star.accessibilityIdentifier = "commitCollect"
        star.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            if self.engine.wordbookContains(chinese: word, english: sense.text) {
                self.engine.wordbookRemove(chinese: word, english: sense.text)
            } else {
                self.engine.wordbookAdd(
                    chinese: word, english: sense.text,
                    ipa: sense.ipa, pos: sense.pos)
            }
            let now = self.engine.wordbookContains(chinese: word, english: sense.text)
            star.setImage(UIImage(systemName: now ? "star.fill" : "star"), for: .normal)
            star.accessibilityLabel = now ? "已收藏" : "收藏"
            // 点了收藏说明在看，多留一会儿再消失。
            self.restartCommitStripTimer()
        }, for: .touchUpInside)
        row.addArrangedSubview(star)
        commitStrip = strip
        restartCommitStripTimer()
    }

    private func restartCommitStripTimer() {
        commitStripTimer?.invalidate()
        commitStripTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: false) {
            [weak self] _ in self?.hideCommitStrip()
        }
    }

    private func hideCommitStrip() {
        let wasShowing = commitStrip != nil
        commitStripTimer?.invalidate()
        commitStripTimer = nil
        commitStrip?.removeFromSuperview()
        commitStrip = nil
        // 学习条收起后，空闲复习条接回来（仍没在组句时）。
        if wasShowing { refreshIdleStrip() }
    }

    // MARK: - 空闲复习条

    private func hideIdleStrip() {
        idleStrip?.removeFromSuperview()
        idleStrip = nil
        idleStripKey = nil
        idleRevealed = false
    }

    private func hideReverseStrip() {
        reverseStrip?.removeFromSuperview()
        reverseStrip = nil
        reverseStripKey = nil
    }

    /// 提取光标前的英文单词；只把完整的所有格尾缀并入单词，不扩展到缩写。
    private func reverseLookupForm(before text: String) -> String {
        let chars = Array(text)
        guard let last = chars.last else { return "" }
        let letters: (Character) -> Bool = { $0.isASCII && $0.isLetter }
        if last == "s" || last == "S", chars.count >= 4,
           (chars[chars.count - 2] == "'" || chars[chars.count - 2] == "’") {
            var start = chars.count - 3
            while start >= 0, letters(chars[start]) { start -= 1 }
            if chars.count - 3 - start >= 2 {
                return String(chars[(start + 1)...])
            }
        }
        if (last == "'" || last == "’"), chars.count >= 4,
           chars[chars.count - 2] == "s" || chars[chars.count - 2] == "S" {
            var start = chars.count - 3
            while start >= 0, letters(chars[start]) { start -= 1 }
            if chars.count - 3 - start >= 2 {
                return String(chars[(start + 1)...])
            }
        }
        // 缩略词与所有格都以撇号连接，作为一个完整输入段提取；其它标点仍截断。
        var start = chars.count - 1
        while start >= 0 {
            let character = chars[start]
            guard letters(character) || character == "'" || character == "’" else { break }
            start -= 1
        }
        let segment = Array(chars[(start + 1)...])
        let trimmed = segment.drop(while: { $0 == "'" || $0 == "’" })
        return String(trimmed)
    }

    /// 英文光标前连续字母命中词典时显示反查；点中文将当前英文词替换上屏。
    private func refreshReverseStrip() {
        guard mode == .english, let container = candidateBarContainer,
              let before = textDocumentProxy.documentContextBeforeInput else {
            hideReverseStrip()
            return
        }
        let word = reverseLookupForm(before: before)
        guard let match = engine.reverseGlossaryMatch(for: word) else {
            hideReverseStrip()
            return
        }
        hideIdleStrip()
        let key = "\(match.typedForm.lowercased()):\(match.english.lowercased()):\(match.chinese)"
        if reverseStripKey == key, reverseStrip?.superview === container { return }
        hideReverseStrip()
        let strip = UIView()
        strip.backgroundColor = palette.candidateBar
        strip.layer.cornerRadius = 0
        strip.accessibilityIdentifier = "reverseLookupStrip"
        strip.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(strip)
        addStripDivider(to: strip)
        NSLayoutConstraint.activate([
            strip.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            strip.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -118), // 右端让出候选栏工具区（112+边距），学习条不盖中英/剪贴/短语
            strip.topAnchor.constraint(equalTo: container.topAnchor),
            strip.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        ])
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 8
        row.alignment = .center
        row.translatesAutoresizingMaskIntoConstraints = false
        strip.addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: strip.leadingAnchor, constant: 14),
            row.trailingAnchor.constraint(equalTo: strip.trailingAnchor, constant: -10),
            row.topAnchor.constraint(equalTo: strip.topAnchor),
            row.bottomAnchor.constraint(equalTo: strip.bottomAnchor),
        ])
        let label = UIButton(type: .system)
        let displayedEnglish = match.typedForm.lowercased() == match.english.lowercased()
            ? match.english
            : "\(match.typedForm) → \(match.english)"
        let title = NSMutableAttributedString(
            string: "\(displayedEnglish)  ",
            attributes: [.foregroundColor: palette.gloss, .font: UIFont.systemFont(ofSize: 14, weight: .regular)])
        title.append(NSAttributedString(
            string: match.chinese,
            attributes: [.foregroundColor: palette.text, .font: UIFont.systemFont(ofSize: 16, weight: .regular)]))
        if !match.ipa.isEmpty {
            title.append(NSAttributedString(
                string: "  \(match.ipa)",
                attributes: [.foregroundColor: palette.secondaryText, .font: UIFont.systemFont(ofSize: 12)]))
        }
        label.setAttributedTitle(title, for: .normal)
        label.contentHorizontalAlignment = .leading
        label.accessibilityIdentifier = "reverseLookupLabel"
        label.accessibilityLabel = "\(displayedEnglish)，\(match.chinese)，点按替换为中文"
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        label.addAction(UIAction { [weak self] _ in
            guard let self,
                  let before = self.textDocumentProxy.documentContextBeforeInput else { return }
            let current = self.reverseLookupForm(before: before)
            guard current.lowercased() == match.typedForm.lowercased() else { return }
            for _ in current { self.textDocumentProxy.deleteBackward() }
            self.textDocumentProxy.insertText(match.chinese)
            self.hideReverseStrip()
            self.updateUI()
        }, for: .touchUpInside)
        row.addArrangedSubview(label)
        row.addArrangedSubview(makeSpeakButton(word: match.english, identifier: "reverseLookupSpeak"))
        let collect = UIButton(type: .system)
        let collected = engine.wordbookContains(chinese: match.chinese, english: match.english)
        collect.setImage(UIImage(systemName: collected ? "star.fill" : "star"), for: .normal)
        collect.tintColor = palette.secondaryText
        collect.accessibilityLabel = collected ? "已收藏" : "收藏"
        collect.widthAnchor.constraint(equalToConstant: 32).isActive = true
        collect.heightAnchor.constraint(equalToConstant: 34).isActive = true
        collect.accessibilityIdentifier = "reverseLookupCollect"
        collect.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            if self.engine.wordbookContains(chinese: match.chinese, english: match.english) {
                self.engine.wordbookRemove(chinese: match.chinese, english: match.english)
            } else {
                self.engine.wordbookAdd(
                    chinese: match.chinese, english: match.english,
                    ipa: match.ipa, pos: "")
            }
            let now = self.engine.wordbookContains(chinese: match.chinese, english: match.english)
            collect.setImage(UIImage(systemName: now ? "star.fill" : "star"), for: .normal)
            collect.accessibilityLabel = now ? "已收藏" : "收藏"
        }, for: .touchUpInside)
        row.addArrangedSubview(collect)
        reverseStrip = strip
        reverseStripKey = key
    }

    /// 没在组句、中英文模式、上屏学习条不在时才显示。
    /// 有到期生词优先复习（最久没复习的在前），否则每日一词。
    private func refreshIdleStrip() {
        guard let container = candidateBarContainer,
              (mode == .chinese || mode == .english),
              !engine.isComposing, commitStrip == nil
        else {
            if commitStrip == nil { hideIdleStrip() }
            return
        }
        // 到期优先；没有到期的，刚收藏还没复习过的新生词也拿来复习
        // （收藏后等 1 天才到期太慢，趁热打铁记得牢）。
        let due = engine.wordbookDueEntries()
        let fresh = engine.wordbookEntries()
            .filter { !$0.mastered && $0.reviewStage == 0 && $0.nextReviewAt == nil }
            .sorted { $0.savedAt > $1.savedAt }
        if let entry = due.first ?? fresh.first {
            let label = due.isEmpty ? "新生词" : "待复习\(due.count)"
            let key = "due:\(entry.id):\(label):\(idleRevealed)"
            if idleStripKey == key, idleStrip?.superview === container { return }
            idleStrip?.removeFromSuperview()
            idleStripKey = key
            idleStrip = makeIdleStrip(
                container: container,
                english: entry.english,
                title: idleRevealed
                    ? "\(label) · \(entry.english) \(entry.ipa) = \(entry.chinese)"
                    : "\(label) · \(entry.english) \(entry.ipa) · 点我看中文",
                mainAction: { [weak self] in
                    self?.idleRevealed.toggle()
                    self?.refreshIdleStrip()
                },
                review: { [weak self] known in
                    guard let self else { return }
                    self.engine.wordbookReview(
                        chinese: entry.chinese, english: entry.english, known: known)
                    self.idleRevealed = false
                    self.idleStripKey = nil
                    self.refreshIdleStrip()
                })
            return
        }
        // 没有到期词：每日一词，中英一起显，扫一眼也算学。
        let day = QingjianEngine.footprintDayKey(Date())
        if idleDailyCache?.day != day {
            idleDailyCache = (day, engine.dailyWord())
        }
        guard let word = idleDailyCache?.word, !word.english.isEmpty else {
            hideIdleStrip()
            return
        }
        let key = "daily:\(day):\(word.chinese):\(word.english)"
        if idleStripKey == key, idleStrip?.superview === container { return }
        idleStrip?.removeFromSuperview()
        idleStripKey = key
        idleStrip = makeIdleStrip(
            container: container,
            english: word.english,
            title: "每日一词 · \(word.english)  \(word.chinese) \(word.ipa)",
            mainAction: nil, review: nil)
    }

    private func makeIdleStrip(
        container: UIView, english: String, title: String,
        mainAction: (() -> Void)?, review: ((Bool) -> Void)?
    ) -> UIView {
        let strip = UIView()
        strip.backgroundColor = palette.candidateBar
        strip.layer.cornerRadius = 0
        strip.accessibilityIdentifier = "idleStrip"
        strip.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(strip)
        addStripDivider(to: strip)
        NSLayoutConstraint.activate([
            strip.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            strip.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -118), // 右端让出候选栏工具区（112+边距），学习条不盖中英/剪贴/短语
            strip.topAnchor.constraint(equalTo: container.topAnchor),
            strip.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        ])
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 8
        row.alignment = .center
        row.translatesAutoresizingMaskIntoConstraints = false
        strip.addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: strip.leadingAnchor, constant: 14),
            row.trailingAnchor.constraint(equalTo: strip.trailingAnchor, constant: -10),
            row.topAnchor.constraint(equalTo: strip.topAnchor),
            row.bottomAnchor.constraint(equalTo: strip.bottomAnchor),
        ])
        let main = UIButton(type: .system)
        let idleText = NSMutableAttributedString(
            string: title,
            attributes: [.foregroundColor: palette.text,
                         .font: UIFont.systemFont(ofSize: 14, weight: .regular)])
        let englishRange = (title as NSString).range(of: english)
        if englishRange.location != NSNotFound {
            idleText.addAttribute(.foregroundColor, value: palette.gloss, range: englishRange)
            idleText.addAttribute(.font, value: UIFont.systemFont(ofSize: 13, weight: .regular),
                                  range: englishRange)
        }
        main.setAttributedTitle(idleText, for: .normal)
        main.titleLabel?.adjustsFontSizeToFitWidth = true
        main.titleLabel?.minimumScaleFactor = 0.7
        main.titleLabel?.lineBreakMode = .byTruncatingTail
        main.contentHorizontalAlignment = .leading
        main.setTitleColor(palette.text, for: .normal)
        main.accessibilityIdentifier = "idleStripMain"
        if let mainAction {
            main.addAction(UIAction { _ in mainAction() }, for: .touchUpInside)
        } else {
            main.isUserInteractionEnabled = false
        }
        main.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        row.addArrangedSubview(main)
        if !english.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            row.addArrangedSubview(makeSpeakButton(word: english, identifier: "idleSpeak"))
        }
        if let review {
            for (label, known, id) in [("认识", true, "idleKnown"), ("忘了", false, "idleForgot")] {
                let b = UIButton(type: .system)
                b.setTitle(label, for: .normal)
                b.titleLabel?.font = .systemFont(ofSize: 14)
                b.backgroundColor = .clear
                b.setTitleColor(palette.text, for: .normal)
                b.layer.cornerRadius = 5
                b.widthAnchor.constraint(equalToConstant: 56).isActive = true
                b.heightAnchor.constraint(equalToConstant: 34).isActive = true
                b.accessibilityIdentifier = id
                b.addAction(UIAction { _ in review(known) }, for: .touchUpInside)
                row.addArrangedSubview(b)
            }
        }
        return strip
    }

    private func makeSpeakButton(word: String, identifier: String) -> UIButton {
        let button = UIButton(type: .system)
        button.setImage(UIImage(systemName: "speaker.wave.2",
                                 withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .regular)), for: .normal)
        button.tintColor = palette.secondaryText
        button.backgroundColor = .clear
        button.layer.cornerRadius = 5
        button.widthAnchor.constraint(equalToConstant: 32).isActive = true
        button.heightAnchor.constraint(equalToConstant: 32).isActive = true
        button.accessibilityIdentifier = identifier
        button.accessibilityLabel = "朗读 \(word)"
        button.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.speechSynthesizer.stopSpeaking(at: .immediate)
            let utterance = AVSpeechUtterance(string: word)
            utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
            utterance.rate = 0.45
            self.speechSynthesizer.speak(utterance)
            if identifier == "commitSpeak" { self.restartCommitStripTimer() }
        }, for: .touchUpInside)
        return button
    }

    private func addStripDivider(to strip: UIView) {
        let divider = UIView()
        divider.backgroundColor = palette.border.withAlphaComponent(0.55)
        divider.translatesAutoresizingMaskIntoConstraints = false
        strip.addSubview(divider)
        NSLayoutConstraint.activate([
            divider.leadingAnchor.constraint(equalTo: strip.leadingAnchor),
            divider.trailingAnchor.constraint(equalTo: strip.trailingAnchor),
            divider.bottomAnchor.constraint(equalTo: strip.bottomAnchor),
            divider.heightAnchor.constraint(equalToConstant: 0.5),
        ])
    }

    // MARK: - 长按候选：释义详情面板

    @objc private func candidateLongPress(_ g: UILongPressGestureRecognizer) {
        guard g.state == .began, mode == .chinese,
            let button = g.view as? UIButton
        else { return }
        showGlossDetail(button.tag)
    }

    /// 详情面板盖在候选栏下方：标题（候选词，个人词条有标记）+
    /// 每条释义一行按钮（词性 英文 音标），点一条上屏那条英文。
    private func showGlossDetail(_ index: Int) {
        hideGlossDetail()
        guard let detail = engine.glossDetail(index) else { return }
        let panel = UIView()
        panel.backgroundColor = palette.detail
        panel.layer.cornerRadius = 8
        panel.layer.borderWidth = 1
        panel.layer.borderColor = palette.border.cgColor
        panel.translatesAutoresizingMaskIntoConstraints = false
        panel.accessibilityIdentifier = "glossDetailPanel"
        view.addSubview(panel)
        NSLayoutConstraint.activate([
            panel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 6),
            panel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -6),
            panel.topAnchor.constraint(equalTo: view.topAnchor, constant: 56),
        ])

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = appearance.spacing.points
        stack.translatesAutoresizingMaskIntoConstraints = false
        panel.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -8),
            stack.topAnchor.constraint(equalTo: panel.topAnchor, constant: 6),
            stack.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -6),
        ])

        let header = UIStackView()
        header.axis = .horizontal
        let title = UILabel()
        title.text = detail.isPersonal ? "\(detail.word)（个人词库）" : detail.word
        title.font = .systemFont(ofSize: 15, weight: .semibold)
        title.textColor = palette.text
        title.accessibilityIdentifier = "glossDetailTitle"
        header.addArrangedSubview(title)
        let close = UIButton(type: .system)
        close.setTitle("关闭", for: .normal)
        close.setTitleColor(palette.text, for: .normal)
        close.titleLabel?.font = .systemFont(ofSize: 14)
        close.accessibilityIdentifier = "glossDetailClose"
        close.addAction(UIAction { [weak self] _ in self?.hideGlossDetail() }, for: .touchUpInside)
        header.addArrangedSubview(close)
        stack.addArrangedSubview(header)

        for (senseIndex, sense) in detail.senses.enumerated() {
            let row = UIStackView()
            row.axis = .horizontal
            row.spacing = 6
            let b = UIButton(type: .system)
            var parts: [String] = []
            if !sense.pos.isEmpty { parts.append(sense.pos) }
            parts.append(sense.text)
            if !sense.ipa.isEmpty { parts.append(sense.ipa) }
            if sense.fresh { parts.append("生词") }
            b.setTitle(parts.joined(separator: "  "), for: .normal)
            b.titleLabel?.font = .systemFont(ofSize: 16)
            b.contentHorizontalAlignment = .leading
            b.backgroundColor = palette.key
            b.setTitleColor(palette.text, for: .normal)
            b.layer.cornerRadius = 5
            b.heightAnchor.constraint(equalToConstant: 38).isActive = true
            b.accessibilityIdentifier = "glossDetail_\(senseIndex)"
            b.addAction(UIAction { [weak self] _ in
                self?.tapGlossSense(index, sense: senseIndex)
            }, for: .touchUpInside)
            row.addArrangedSubview(b)

            // 收藏开关：只落盘，不上屏、不动组句，面板也不关，
            // 打字节奏不断。状态每次开面板现读生词本文件（主 App 删了
            // 这里立刻反映）；已收藏再点取消收藏，误点可撤销。
            let star = UIButton(type: .system)
            let collected = engine.wordbookContains(chinese: detail.word, english: sense.text)
            star.setImage(UIImage(systemName: collected ? "star.fill" : "star"), for: .normal)
            star.tintColor = palette.secondaryText
            star.accessibilityLabel = collected ? "已收藏" : "收藏"
            star.widthAnchor.constraint(equalToConstant: 36).isActive = true
            star.accessibilityIdentifier = "glossCollect_\(senseIndex)"
            star.addAction(UIAction { [weak self] _ in
                guard let self else { return }
                if self.engine.wordbookContains(chinese: detail.word, english: sense.text) {
                    self.engine.wordbookRemove(chinese: detail.word, english: sense.text)
                } else {
                    self.engine.wordbookAdd(
                        chinese: detail.word, english: sense.text,
                        ipa: sense.ipa, pos: sense.pos)
                }
                let now = self.engine.wordbookContains(chinese: detail.word, english: sense.text)
                star.setImage(UIImage(systemName: now ? "star.fill" : "star"), for: .normal)
                star.accessibilityLabel = now ? "已收藏" : "收藏"
            }, for: .touchUpInside)
            row.addArrangedSubview(star)
            stack.addArrangedSubview(row)

            // 例句行：核心传了例句才显示（Tatoeba 中英句对），英文在前、中文译文在后。
            if !sense.exampleTarget.isEmpty {
                let example = UILabel()
                example.text = sense.exampleSource.isEmpty
                    ? sense.exampleTarget
                    : "\(sense.exampleTarget)\n\(sense.exampleSource)"
                example.font = .systemFont(ofSize: 13)
                example.textColor = palette.secondaryText
                example.numberOfLines = 0
                example.accessibilityIdentifier = "glossDetailExample_\(senseIndex)"
                stack.addArrangedSubview(example)
            }
        }

        // 查不到例句时如实标注，不编造；有例句则不再显示此行。
        if detail.senses.allSatisfy({ $0.exampleTarget.isEmpty }) {
            let note = UILabel()
            note.text = "词库暂无例句/搭配"
            note.font = .systemFont(ofSize: 12)
            note.textColor = palette.secondaryText
            note.accessibilityIdentifier = "glossDetailNoExample"
            stack.addArrangedSubview(note)
        }
        detailPanel = panel
    }

    private func hideGlossDetail() {
        detailPanel?.removeFromSuperview()
        detailPanel = nil
    }

    private func tapGlossSense(_ index: Int, sense: Int) {
        hideGlossDetail()
        guard mode == .chinese, let committed = engine.selectGlossSense(index, sense: sense)
        else { return }
        if !committed.isEmpty {
            textDocumentProxy.insertText(committed)
            engine.flush()
        }
        updateUI()
    }

    // MARK: - 键行

    private func makeLetterRow(_ letters: String, upper: Bool, secondRow: Bool = false) -> UIView {
        let row = makeRowStack()
        for ch in letters {
            let title = upper ? String(ch).uppercased() : String(ch)
            let button = makeKeyButton(title: title, id: "key_\(ch)", popup: true) { [weak self] in
                self?.tapLetter(ch)
            }
            addAccentLongPress(to: button, letter: ch)
            row.addArrangedSubview(button)
        }
        // 二行缩进：asdf 行左右各缩进约半个键宽，键宽与第一行接近。
        guard secondRow, appearance.layout == .secondRowInset else { return row }
        let container = UIView()
        container.heightAnchor.constraint(equalToConstant: appearance.height.points * geometryScale).isActive = true
        row.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(row)
        let width = view.bounds.width
        let pad = width > 0
            ? max(12, (width - appearance.spacing.points * 11) / 20) : 18
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: pad),
            row.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -pad),
            row.topAnchor.constraint(equalTo: container.topAnchor),
            row.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        ])
        return container
    }

    private func makeThirdLetterRow(upper: Bool) -> UIStackView {
        let row = makeRowStack()
        let shiftBtn = makeKeyButton(title: "", id: "key_shift") { [weak self] in
            self?.tapShift()
        }
        setKeySymbol(shiftBtn, shift == .caps ? "capslock.fill" : "shift")
        // Shift 激活时白底黑图（系统键盘式），未激活灰底。
        shiftBtn.backgroundColor = shift == .off ? palette.functionKey : palette.key
        row.addArrangedSubview(shiftBtn)
        for ch in "zxcvbnm" {
            let title = upper ? String(ch).uppercased() : String(ch)
            let button = makeKeyButton(title: title, id: "key_\(ch)", popup: true) { [weak self] in
                self?.tapLetter(ch)
            }
            addAccentLongPress(to: button, letter: ch)
            row.addArrangedSubview(button)
        }
        row.addArrangedSubview(makeBackspaceButton())
        return row
    }

    private func makeDirectRow(_ keys: [String]) -> UIStackView {
        let row = makeRowStack()
        for k in keys {
            row.addArrangedSubview(makeKeyButton(title: k, id: Self.directKeyId(k), popup: true) { [weak self] in
                self?.tapDirectKey(k)
            })
        }
        return row
    }

    private func makeSymbolThirdRow(pageKey: String, puncts: [String]) -> UIStackView {
        let row = makeRowStack()
        let page = makeKeyButton(title: pageKey, id: "key_symbol_page") { [weak self] in
            guard let self else { return }
            self.switchMode(self.mode == .numbers ? .symbols : .numbers)
        }
        page.backgroundColor = palette.functionKey
        row.addArrangedSubview(page)
        for k in puncts {
            row.addArrangedSubview(makeKeyButton(title: k, id: Self.directKeyId(k), popup: true) { [weak self] in
                self?.tapDirectKey(k)
            })
        }
        row.addArrangedSubview(makeBackspaceButton())
        return row
    }

    /// 符号页：常用/标点/数学/货币/箭头/其他分类标签 + 可滚动网格。
    /// 点符号上屏并记使用次数，常用页按次数置顶（下次进常用页生效，
    /// 不当场重排免得键在手指底下跑）。标签行带 123 回数字页与退格。
    private func makeSymbolPanel() -> UIView {
        let panel = UIView()
        let rowHeight = appearance.height.points * geometryScale
        panel.heightAnchor.constraint(
            equalToConstant: rowHeight * 3 + appearance.spacing.points * 2).isActive = true

        let tabs = UIStackView()
        tabs.axis = .horizontal
        tabs.spacing = appearance.spacing.points
        tabs.distribution = .fill
        tabs.translatesAutoresizingMaskIntoConstraints = false
        panel.addSubview(tabs)

        let back = makeKeyButton(title: "123", id: "key_symbol_back_numbers") { [weak self] in
            self?.switchMode(.numbers)
        }
        back.titleLabel?.font = .systemFont(ofSize: 14)
        back.backgroundColor = palette.functionKey
        back.widthAnchor.constraint(equalToConstant: 40).isActive = true
        tabs.addArrangedSubview(back)

        var firstTab: UIButton?
        for category in SymbolCatalog.Category.allCases {
            let selected = category == symbolCategory
            let tab = makeKeyButton(
                title: category.title, id: "symbolCat_\(category.rawValue)"
            ) { [weak self] in
                guard let self else { return }
                self.symbolCategory = category
                SymbolCatalog.lastCategory = category
                self.rebuildRows()
            }
            tab.titleLabel?.font = .systemFont(ofSize: 15, weight: selected ? .bold : .regular)
            tab.backgroundColor = selected ? palette.key : palette.functionKey
            tabs.addArrangedSubview(tab)
            if let firstTab {
                tab.widthAnchor.constraint(equalTo: firstTab.widthAnchor).isActive = true
            } else {
                firstTab = tab
            }
        }
        let backspace = makeBackspaceButton()
        backspace.widthAnchor.constraint(equalToConstant: 46).isActive = true
        tabs.addArrangedSubview(backspace)

        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.showsVerticalScrollIndicator = false
        scroll.accessibilityIdentifier = "symbolScroll"
        panel.addSubview(scroll)

        let grid = UIStackView()
        grid.axis = .vertical
        grid.spacing = appearance.spacing.points
        grid.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(grid)

        let symbols = SymbolCatalog.symbols(in: symbolCategory)
        let perRow = 10
        for start in stride(from: 0, to: symbols.count, by: perRow) {
            let row = makeRowStack()
            for symbol in symbols[start..<min(start + perRow, symbols.count)] {
                let key = makeKeyButton(title: symbol, id: Self.directKeyId(symbol)) { [weak self] in
                    self?.textDocumentProxy.insertText(symbol)
                    SymbolCatalog.recordUse(symbol)
                }
                key.titleLabel?.font = .systemFont(ofSize: 18)
                row.addArrangedSubview(key)
            }
            // 末行不满 10 个时补空位，键宽与整行一致不拉伸。
            for _ in row.arrangedSubviews.count..<perRow {
                row.addArrangedSubview(UIView())
            }
            grid.addArrangedSubview(row)
        }

        NSLayoutConstraint.activate([
            tabs.leadingAnchor.constraint(equalTo: panel.leadingAnchor),
            tabs.trailingAnchor.constraint(equalTo: panel.trailingAnchor),
            tabs.topAnchor.constraint(equalTo: panel.topAnchor),
            tabs.heightAnchor.constraint(equalToConstant: 36),
            scroll.leadingAnchor.constraint(equalTo: panel.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: panel.trailingAnchor),
            scroll.topAnchor.constraint(
                equalTo: tabs.bottomAnchor, constant: appearance.spacing.points),
            scroll.bottomAnchor.constraint(equalTo: panel.bottomAnchor),
            grid.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            grid.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            grid.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            grid.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            grid.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),
        ])
        return panel
    }


    // MARK: - 剪贴板历史

    /// 读系统剪贴板收录：没开「允许完全访问」时扩展读不到，直接跳过
    /// （面板里会明说）；changeCount 没变不重复读，免得每次弹键盘都碰剪贴板。
    private func captureClipboardIfChanged() {
        guard hasFullAccess, ClipboardHistory.isEnabled else { return }
        let pasteboard = UIPasteboard.general
        let defaults = ClipboardHistory.defaults
        guard defaults.integer(forKey: ClipboardHistory.lastChangeCountKey)
                != pasteboard.changeCount else { return }
        defaults.set(pasteboard.changeCount, forKey: ClipboardHistory.lastChangeCountKey)
        if let text = pasteboard.string {
            ClipboardHistory.record(text)
        }
    }

    private func openClipboard() {
        captureClipboardIfChanged()
        switchMode(.clipboard)
    }

    /// 剪贴板面板：条目列表（新的在前），点一条上屏并回原模式，
    /// ✕ 删单条，标题行可清空。没开完全访问/没条目时明说原因，不装有。
    private func makeClipboardPanel() -> UIView {
        let panel = UIView()
        let rowHeight = appearance.height.points * geometryScale
        panel.heightAnchor.constraint(
            equalToConstant: rowHeight * 3 + appearance.spacing.points * 2).isActive = true

        let header = UIStackView()
        header.axis = .horizontal
        header.spacing = appearance.spacing.points
        header.translatesAutoresizingMaskIntoConstraints = false
        panel.addSubview(header)

        let title = UILabel()
        title.text = "剪贴板历史"
        title.font = .systemFont(ofSize: 15, weight: .semibold)
        title.textColor = palette.text
        title.accessibilityIdentifier = "clipboardTitle"
        header.addArrangedSubview(title)

        let entries = ClipboardHistory.entries()
        let count = UILabel()
        count.text = "\(entries.count) 条"
        count.font = .systemFont(ofSize: 13)
        count.textColor = palette.secondaryText
        count.accessibilityIdentifier = "clipboardCount"
        header.addArrangedSubview(count)

        let spacer = UIView()
        header.addArrangedSubview(spacer)

        let clear = makeKeyButton(title: "清空", id: "clipboardClear") { [weak self] in
            ClipboardHistory.clear()
            self?.rebuildRows()
        }
        clear.titleLabel?.font = .systemFont(ofSize: 14)
        clear.backgroundColor = palette.functionKey
        clear.widthAnchor.constraint(equalToConstant: 52).isActive = true
        clear.isEnabled = !entries.isEmpty
        header.addArrangedSubview(clear)

        let backspace = makeBackspaceButton()
        backspace.widthAnchor.constraint(equalToConstant: 46).isActive = true
        header.addArrangedSubview(backspace)

        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.showsVerticalScrollIndicator = false
        scroll.accessibilityIdentifier = "clipboardScroll"
        panel.addSubview(scroll)

        let list = UIStackView()
        list.axis = .vertical
        list.spacing = appearance.spacing.points
        list.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(list)

        if !hasFullAccess {
            list.addArrangedSubview(makeClipboardNote(
                "还没开「允许完全访问」：键盘读不到系统剪贴板，新复制的内容不会收录。"
                + "去设置 → 通用 → 键盘 → 键盘 → 青简打开后即可；下面已收录的仍可点选上屏。",
                id: "clipboardNoAccessNote"))
        } else if !ClipboardHistory.isEnabled {
            list.addArrangedSubview(makeClipboardNote(
                "收录已在主 App 关闭，新复制的内容不会进历史；下面已收录的仍可点选上屏。",
                id: "clipboardDisabledNote"))
        }
        if entries.isEmpty {
            list.addArrangedSubview(makeClipboardNote(
                "暂无记录。复制一段文字，再打开这个面板就会收录（纯文本、单条不超过 2000 字）。",
                id: "clipboardEmptyNote"))
        }

        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd HH:mm"
        for (index, entry) in entries.enumerated() {
            let row = UIStackView()
            row.axis = .horizontal
            row.spacing = appearance.spacing.points

            let button = UIButton(type: .system)
            let preview = entry.text
                .replacingOccurrences(of: "\n", with: " ")
            button.setTitle(
                "\(preview)  ·  \(formatter.string(from: Date(timeIntervalSince1970: entry.copiedAt)))",
                for: .normal)
            button.titleLabel?.font = .systemFont(ofSize: 15)
            button.titleLabel?.lineBreakMode = .byTruncatingTail
            button.contentHorizontalAlignment = .leading
            button.backgroundColor = palette.key
            button.setTitleColor(palette.text, for: .normal)
            button.layer.cornerRadius = 5
            button.heightAnchor.constraint(equalToConstant: 40).isActive = true
            button.accessibilityIdentifier = "clipboardEntry_\(index)"
            button.addAction(UIAction { [weak self] _ in
                guard let self else { return }
                self.textDocumentProxy.insertText(entry.text)
                self.switchMode(self.modeBeforeClipboard)
            }, for: .touchUpInside)
            row.addArrangedSubview(button)

            let delete = makeKeyButton(title: "✕", id: "clipboardDelete_\(index)") {
                [weak self] in
                ClipboardHistory.remove(entry.text)
                self?.rebuildRows()
            }
            delete.titleLabel?.font = .systemFont(ofSize: 14)
            delete.backgroundColor = palette.functionKey
            delete.widthAnchor.constraint(equalToConstant: 40).isActive = true
            row.addArrangedSubview(delete)

            list.addArrangedSubview(row)
        }

        NSLayoutConstraint.activate([
            header.leadingAnchor.constraint(equalTo: panel.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: panel.trailingAnchor),
            header.topAnchor.constraint(equalTo: panel.topAnchor),
            header.heightAnchor.constraint(equalToConstant: 36),
            scroll.leadingAnchor.constraint(equalTo: panel.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: panel.trailingAnchor),
            scroll.topAnchor.constraint(
                equalTo: header.bottomAnchor, constant: appearance.spacing.points),
            scroll.bottomAnchor.constraint(equalTo: panel.bottomAnchor),
            list.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            list.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            list.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            list.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            list.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),
        ])
        return panel
    }

    private func makeClipboardNote(_ text: String, id: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: 13)
        label.textColor = palette.secondaryText
        label.numberOfLines = 0
        label.accessibilityIdentifier = id
        return label
    }

    // MARK: - 常用短语

    /// 常用短语面板：整句列表（主 App 里加的顺序），点一条整句上屏并回原模式，
    /// ✕ 删单条。与个人词库不同：这里是原文整句、不进拼音候选，
    /// 也不用完全访问（不读剪贴板）。没加过时明说去哪加，不装有。
    private func makePhrasePanel() -> UIView {
        let panel = UIView()
        let rowHeight = appearance.height.points * geometryScale
        panel.heightAnchor.constraint(
            equalToConstant: rowHeight * 3 + appearance.spacing.points * 2).isActive = true

        let header = UIStackView()
        header.axis = .horizontal
        header.spacing = appearance.spacing.points
        header.translatesAutoresizingMaskIntoConstraints = false
        panel.addSubview(header)

        let title = UILabel()
        title.text = "常用短语"
        title.font = .systemFont(ofSize: 15, weight: .semibold)
        title.textColor = palette.text
        title.accessibilityIdentifier = "phraseTitle"
        header.addArrangedSubview(title)

        let phrases = PhraseLibrary.phrases()
        let count = UILabel()
        count.text = "\(phrases.count) 条"
        count.font = .systemFont(ofSize: 13)
        count.textColor = palette.secondaryText
        count.accessibilityIdentifier = "phraseCount"
        header.addArrangedSubview(count)

        header.addArrangedSubview(UIView())

        let backspace = makeBackspaceButton()
        backspace.widthAnchor.constraint(equalToConstant: 46).isActive = true
        header.addArrangedSubview(backspace)

        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.showsVerticalScrollIndicator = false
        scroll.accessibilityIdentifier = "phraseScroll"
        panel.addSubview(scroll)

        let list = UIStackView()
        list.axis = .vertical
        list.spacing = appearance.spacing.points
        list.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(list)

        if phrases.isEmpty {
            list.addArrangedSubview(makeClipboardNote(
                "还没有短语。去主 App「常用短语」一节添加整句（如地址、固定回复），"
                + "回来点「短语」就能整句上屏；不用开完全访问。",
                id: "phraseEmptyNote"))
        }

        for (index, phrase) in phrases.enumerated() {
            let row = UIStackView()
            row.axis = .horizontal
            row.spacing = appearance.spacing.points

            let button = UIButton(type: .system)
            button.setTitle(
                phrase.replacingOccurrences(of: "\n", with: " "), for: .normal)
            button.titleLabel?.font = .systemFont(ofSize: 15)
            button.titleLabel?.lineBreakMode = .byTruncatingTail
            button.contentHorizontalAlignment = .leading
            button.backgroundColor = palette.key
            button.setTitleColor(palette.text, for: .normal)
            button.layer.cornerRadius = 5
            button.heightAnchor.constraint(equalToConstant: 40).isActive = true
            button.accessibilityIdentifier = "phraseEntry_\(index)"
            button.addAction(UIAction { [weak self] _ in
                guard let self else { return }
                self.textDocumentProxy.insertText(phrase)
                self.switchMode(self.modeBeforePhrases)
            }, for: .touchUpInside)
            row.addArrangedSubview(button)

            let delete = makeKeyButton(title: "✕", id: "phraseDelete_\(index)") {
                [weak self] in
                PhraseLibrary.remove(phrase)
                self?.rebuildRows()
            }
            delete.titleLabel?.font = .systemFont(ofSize: 14)
            delete.backgroundColor = palette.functionKey
            delete.widthAnchor.constraint(equalToConstant: 40).isActive = true
            delete.accessibilityLabel = "删除短语：\(phrase)"
            row.addArrangedSubview(delete)

            list.addArrangedSubview(row)
        }

        NSLayoutConstraint.activate([
            header.leadingAnchor.constraint(equalTo: panel.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: panel.trailingAnchor),
            header.topAnchor.constraint(equalTo: panel.topAnchor),
            header.heightAnchor.constraint(equalToConstant: 36),
            scroll.leadingAnchor.constraint(equalTo: panel.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: panel.trailingAnchor),
            scroll.topAnchor.constraint(
                equalTo: header.bottomAnchor, constant: appearance.spacing.points),
            scroll.bottomAnchor.constraint(equalTo: panel.bottomAnchor),
            list.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            list.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            list.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            list.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            list.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),
        ])
        return panel
    }

    private static func directKeyId(_ k: String) -> String {
        if k.count == 1, let ch = k.first, ch.isLetter || ch.isNumber {
            return "key_\(k)"
        }
        let hex = k.unicodeScalars.map { String($0.value, radix: 16) }.joined(separator: "_")
        return "key_punct_\(hex)"
    }

    private func makeRowStack() -> UIStackView {
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = appearance.spacing.horizontalPoints
        row.distribution = .fillEqually
        row.heightAnchor.constraint(equalToConstant: appearance.height.points * geometryScale).isActive = true
        return row
    }

    /// 系统键盘式按键：圆角约 5pt + 底部一道细阴影（键下沿）。
    private func applyKeyStyle(_ view: UIView) {
        view.layer.cornerRadius = 5
        view.layer.shadowColor = palette.keyShadow.cgColor
        view.layer.shadowOffset = CGSize(width: 0, height: 1)
        view.layer.shadowRadius = 0
        view.layer.shadowOpacity = 1
        view.layer.masksToBounds = false
    }

    private func makeKeyButton(title: String, id: String, popup: Bool = false,
                               action: @escaping () -> Void) -> UIButton {
        let b = UIButton(type: .system)
        b.setTitle(title, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: 22)
        b.titleLabel?.adjustsFontSizeToFitWidth = true
        b.titleLabel?.minimumScaleFactor = 0.6
        b.setTitleColor(palette.text, for: .normal)
        b.tintColor = palette.text
        b.backgroundColor = palette.key
        applyKeyStyle(b)
        b.accessibilityIdentifier = id
        addPressedFeedback(to: b)
        // 候选按钮不经此构造器，因此候选上屏不会发按键音。
        b.addAction(UIAction { _ in UIDevice.current.playInputClick() }, for: .touchDown)
        b.addAction(UIAction { _ in action() }, for: .touchUpInside)
        // 单字键按下即浮出放大预览（系统键盘式）；功能键不浮。
        // 英文重音键按下先浮预览，长按变体条出现时再收掉。
        if popup, title.count == 1 {
            b.addAction(UIAction { [weak self, weak b] _ in
                guard let self, let b else { return }
                self.showKeyPopup(for: b, title: title)
            }, for: .touchDown)
            b.addAction(UIAction { [weak self] _ in
                self?.hideKeyPopup()
            }, for: [.touchUpInside, .touchUpOutside, .touchCancel, .touchDragExit])
        }
        return b
    }

    private func addPressedFeedback(to button: UIButton,
                                    updatesButtonBackground: Bool = true,
                                    highlight: (() -> Void)? = nil,
                                    restore: (() -> Void)? = nil) {
        button.addAction(UIAction { [weak self, weak button] _ in
            guard let button else { return }
            if updatesButtonBackground, let self { self.highlightKey(button) }
            highlight?()
        }, for: [.touchDown, .touchDragEnter])
        button.addAction(UIAction { [weak self, weak button] _ in
            guard let button else { return }
            if updatesButtonBackground, let self { self.restoreKey(button) }
            restore?()
        }, for: [.touchUpInside, .touchUpOutside, .touchCancel, .touchDragExit])
    }

    private func highlightKey(_ button: UIButton) {
        let key = ObjectIdentifier(button)
        pressedKeyColors[key] = button.backgroundColor ?? palette.key
        let id = button.accessibilityIdentifier ?? ""
        let isFunction = id == "key_globe" || id == "key_123" || id == "key_mode"
            || id == "key_shift" || id == "backspace" || id == "key_return"
            || id == "key_space" || id == "key_clipboard" || id == "key_phrases"
            || id == "key_symbol_page"
        button.backgroundColor = isFunction ? palette.pressedFunctionKey : palette.pressedKey
    }

    private func restoreKey(_ button: UIButton) {
        if let color = pressedKeyColors.removeValue(forKey: ObjectIdentifier(button)) {
            button.backgroundColor = color
        }
    }

    /// 按键放大预览采用圆角主体与下方收窄尖端，并限制在键盘左右边界内。
    /// 气泡不吃触摸；具体触感与系统时序需真机比对。
    private func showKeyPopup(for button: UIButton, title: String) {
        hideKeyPopup()
        let keyFrame = button.convert(button.bounds, to: view)
        guard keyFrame.width > 0, view.bounds.width > 0 else { return }
        let width = min(max(keyFrame.width + 16, 52), view.bounds.width - 8)
        let height: CGFloat = 76
        let x = min(max(keyFrame.midX - width / 2, 4), view.bounds.width - width - 4)
        let y = max(keyFrame.minY - height, 2)
        let bubble = UIView(frame: CGRect(x: x, y: y, width: width, height: height))
        bubble.backgroundColor = .clear
        bubble.layer.shadowColor = palette.keyShadow.cgColor
        bubble.layer.shadowOffset = CGSize(width: 0, height: 2)
        bubble.layer.shadowRadius = 3
        bubble.layer.shadowOpacity = 0.32
        let shape = UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: width, height: height - 12),
                                 cornerRadius: min(9, width / 6))
        let mid = width / 2
        shape.move(to: CGPoint(x: mid - 9, y: height - 12))
        shape.addLine(to: CGPoint(x: mid, y: height))
        shape.addLine(to: CGPoint(x: mid + 9, y: height - 12))
        shape.close()
        let silhouette = CAShapeLayer()
        silhouette.frame = bubble.bounds
        silhouette.path = shape.cgPath
        silhouette.fillColor = palette.key.cgColor
        bubble.layer.insertSublayer(silhouette, at: 0)
        bubble.layer.shadowPath = shape.cgPath
        bubble.isUserInteractionEnabled = false
        bubble.isAccessibilityElement = true
        bubble.accessibilityIdentifier = "keyPopup"
        bubble.accessibilityLabel = title
        let label = UILabel(frame: CGRect(x: 0, y: 0, width: width, height: height - 15))
        label.text = title
        label.font = .systemFont(ofSize: 36, weight: .regular)
        label.textColor = palette.text
        label.textAlignment = .center
        bubble.addSubview(label)
        view.addSubview(bubble)
        keyPopup = bubble
    }

    private func hideKeyPopup() {
        keyPopup?.removeFromSuperview()
        keyPopup = nil
    }

    private func addAccentLongPress(to button: UIButton, letter: Character) {
        guard Self.accentVariants[String(letter)] != nil else { return }
        let gesture = UILongPressGestureRecognizer(target: self, action: #selector(accentLongPress(_:)))
        gesture.minimumPressDuration = 0.45
        gesture.allowableMovement = 1000
        gesture.cancelsTouchesInView = true
        button.addGestureRecognizer(gesture)
    }

    @objc private func accentLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard mode == .english,
              let button = gesture.view as? UIButton,
              let title = button.accessibilityIdentifier?.replacingOccurrences(of: "key_", with: ""),
              let variants = Self.accentVariants[title] else { return }
        switch gesture.state {
        case .began:
            didLongPressAccent = true
            hideKeyPopup()
            showAccentVariantPanel(variants, above: button)
        case .changed:
            updateAccentVariantSelection(at: gesture.location(in: view))
        case .ended:
            if let selected = selectedAccentVariant(at: gesture.location(in: view)),
               let value = selected.accessibilityLabel {
                selectAccentVariant(value)
            } else {
                // 没滑到变体上就松手：变体条保留，可再点选；
                // 抑制标记清掉，免得吞掉下一个正常字母。
                didLongPressAccent = false
            }
        case .cancelled, .failed:
            didLongPressAccent = false
            hideAccentVariantPanel()
        default:
            break
        }
    }

    private func showAccentVariantPanel(_ variants: [String], above button: UIButton) {
        hideAccentVariantPanel()
        let labels = variants.map { value -> String in
            guard shift != .off else { return value }
            // 大写 ß 用 ẞ，避免 String.uppercased() 扩成两个字符 SS。
            return value == "ß" ? "ẞ" : value.uppercased()
        }
        // 窄屏（如分屏）时按钮等比收窄，变体条整体不出键盘边界。
        let buttonWidth = min(36, (view.bounds.width - 8) / CGFloat(labels.count))
        let width = CGFloat(labels.count) * buttonWidth
        let height: CGFloat = 52
        let keyFrame = button.convert(button.bounds, to: view)
        let x = min(max(keyFrame.midX - width / 2, 4), view.bounds.width - width - 4)
        let y = max(keyFrame.minY - height - 6, 2)
        let panel = UIView(frame: CGRect(x: x, y: y, width: width, height: height))
        panel.backgroundColor = palette.key
        panel.layer.cornerRadius = 10
        panel.layer.shadowColor = palette.keyShadow.cgColor
        panel.layer.shadowOffset = CGSize(width: 0, height: 2)
        panel.layer.shadowRadius = 6
        panel.layer.shadowOpacity = 0.25
        panel.accessibilityIdentifier = "accentVariantPanel"
        let row = UIStackView(frame: panel.bounds)
        row.axis = .horizontal
        row.distribution = .fillEqually
        for value in labels {
            let choice = UIButton(type: .system)
            choice.setTitle(value, for: .normal)
            choice.setTitleColor(palette.text, for: .normal)
            choice.titleLabel?.font = .systemFont(ofSize: 20)
            choice.accessibilityIdentifier = "accentVariant_\(value)"
            choice.accessibilityLabel = value
            choice.addAction(UIAction { [weak self] _ in self?.selectAccentVariant(value) }, for: .touchUpInside)
            row.addArrangedSubview(choice)
        }
        panel.addSubview(row)
        view.addSubview(panel)
        accentVariantPanel = panel
    }

    private func selectedAccentVariant(at point: CGPoint) -> UIButton? {
        guard let panel = accentVariantPanel else { return nil }
        let buttons = panel.subviews.compactMap { $0 as? UIStackView }
            .first?.arrangedSubviews.compactMap { $0 as? UIButton } ?? []
        let localPoint = panel.convert(point, from: view)
        return buttons.first { $0.frame.contains(localPoint) }
    }

    private func updateAccentVariantSelection(at point: CGPoint) {
        guard let panel = accentVariantPanel else { return }
        let buttons = panel.subviews.compactMap { $0 as? UIStackView }
            .first?.arrangedSubviews.compactMap { $0 as? UIButton } ?? []
        let selected = selectedAccentVariant(at: point)
        for button in buttons {
            button.backgroundColor = button === selected ? palette.pressedKey : .clear
        }
        panel.accessibilityValue = selected?.accessibilityLabel
    }

    private func selectAccentVariant(_ value: String) {
        // 长按后滑到变体上松手时原键的 tapLetter 不会触发，
        // 抑制标记在这里清掉，免得吞掉下一个正常字母。
        didLongPressAccent = false
        textDocumentProxy.insertText(value)
        hideAccentVariantPanel()
        if shift == .on {
            shift = .off
            rebuildRows()
        }
    }

    private func hideAccentVariantPanel() {
        accentVariantPanel?.removeFromSuperview()
        accentVariantPanel = nil
    }

    private static let accentVariants: [String: [String]] = [
        "a": ["a", "à", "á", "â", "ä", "æ", "ã", "å", "ā"],
        "e": ["e", "è", "é", "ê", "ë", "ē", "ė", "ę"],
        "i": ["i", "ì", "í", "î", "ï", "ī", "į"],
        "o": ["o", "ò", "ó", "ô", "ö", "õ", "ø", "ō", "œ"],
        "u": ["u", "ù", "ú", "û", "ü", "ū"],
        "y": ["y", "ÿ"], "n": ["n", "ñ"], "c": ["c", "ç", "ć", "č"],
        "s": ["s", "ß", "ś", "š"], "l": ["l", "ł"],
        "z": ["z", "ź", "ż", "ž"], "d": ["d", "ð"],
    ]

    /// 功能键改用 SF Symbol 图标（地球仪/Shift/退格），与系统键盘同一套符号。
    private func setKeySymbol(_ button: UIButton, _ name: String, size: CGFloat = 19) {
        button.setTitle(nil, for: .normal)
        button.setImage(UIImage(systemName: name,
                                withConfiguration: UIImage.SymbolConfiguration(pointSize: size)),
                        for: .normal)
    }

    private func makeBackspaceButton() -> UIButton {
        let b = makeKeyButton(title: "", id: "backspace") { [weak self] in
            self?.tapBackspace()
        }
        setKeySymbol(b, "delete.left", size: 18)
        b.backgroundColor = palette.functionKey
        b.setTitleColor(palette.text, for: .normal)
        let lp = UILongPressGestureRecognizer(target: self, action: #selector(backspaceLongPress(_:)))
        lp.minimumPressDuration = 0.5
        b.addGestureRecognizer(lp)
        return b
    }

    private func makeBottomRow() -> UIStackView {
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = appearance.spacing.horizontalPoints
        row.distribution = .fill
        row.heightAnchor.constraint(equalToConstant: appearance.height.points * geometryScale).isActive = true

        if needsCustomInputModeSwitchKey {
            let globe = makeKeyButton(title: "", id: "key_globe") { [weak self] in
                self?.advanceToNextInputMode()
            }
            setKeySymbol(globe, "globe", size: 20)
            globe.backgroundColor = palette.functionKey
            globe.widthAnchor.constraint(equalToConstant: 30).isActive = true
            row.addArrangedSubview(globe)
        }

        if mode == .chinese || mode == .english {
            let num = makeKeyButton(title: "123", id: "key_123") { [weak self] in
                self?.switchMode(.numbers)
            }
            num.titleLabel?.font = .systemFont(ofSize: 16)
            num.backgroundColor = palette.functionKey
            num.widthAnchor.constraint(equalToConstant: 50).isActive = true
            row.addArrangedSubview(num)
        } else {
            let backTarget = mode == .clipboard ? modeBeforeClipboard
                : mode == .phrases ? modeBeforePhrases : modeBeforeNumbers
            let back = makeKeyButton(
                title: backTarget == .chinese ? "拼音" : "ABC", id: "key_mode"
            ) { [weak self] in
                guard let self else { return }
                self.switchMode(backTarget)
            }
            back.titleLabel?.font = .systemFont(ofSize: 16)
            back.backgroundColor = palette.functionKey
            back.widthAnchor.constraint(equalToConstant: 50).isActive = true
            row.addArrangedSubview(back)
        }

        let space = makeKeyButton(title: "空格", id: "key_space") { [weak self] in
            self?.tapSpace()
        }
        space.titleLabel?.font = .systemFont(ofSize: 16)
        space.setContentHuggingPriority(.defaultLow, for: .horizontal)
        space.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        space.setTitleColor(palette.secondaryText, for: .normal)
        // 按住空格左右拖动移光标，和系统键盘一样；组句中不移（空格是选首选）。
        let pan = UIPanGestureRecognizer(target: self, action: #selector(spacePan(_:)))
        pan.maximumNumberOfTouches = 1
        space.addGestureRecognizer(pan)
        row.addArrangedSubview(space)

        let ret = makeKeyButton(title: "换行", id: "key_return") { [weak self] in
            self?.tapReturn()
        }
        ret.widthAnchor.constraint(equalToConstant: 72).isActive = true
        returnButton = ret
        applyReturnKeyStyle(ret)
        row.addArrangedSubview(ret)
        return row
    }

    /// 回车键文字与强调色照系统键盘：普通输入框是灰底「换行」，
    /// 搜索/发送/前往/加入/路线/完成是蓝底白字，动作一眼看得出。
    /// 读的是宿主输入框声明的 returnKeyType，键盘不猜。
    private func returnKeySpec() -> (title: String, highlighted: Bool) {
        switch textDocumentProxy.returnKeyType {
        case .go: return ("前往", true)
        case .google, .search, .yahoo: return ("搜索", true)
        case .send: return ("发送", true)
        case .join: return ("加入", true)
        case .route: return ("路线", true)
        case .done: return ("完成", true)
        case .next: return ("下一项", false)
        case .continue: return ("继续", false)
        case .emergencyCall: return ("紧急呼叫", false)
        default: return ("换行", false)
        }
    }

    private func applyReturnKeyStyle(_ button: UIButton) {
        let spec = returnKeySpec()
        button.setTitle(spec.title, for: .normal)
        button.accessibilityLabel = spec.title
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: spec.highlighted ? .semibold : .regular)
        if spec.highlighted {
            button.backgroundColor = UIColor(red: 0, green: 0.478, blue: 1, alpha: 1)
            button.setTitleColor(.white, for: .normal)
            button.tintColor = .white
        } else {
            button.backgroundColor = palette.functionKey
            button.setTitleColor(palette.text, for: .normal)
            button.tintColor = palette.text
        }
    }

    private func updateReturnKey() {
        guard let returnButton else { return }
        applyReturnKeyStyle(returnButton)
    }

    // MARK: - 模式切换

    /// 切模式前把正在组的拼音先上屏（首选），不丢字。
    private func commitCompositionIfNeeded() {
        guard engine.isComposing else { return }
        if let committed = engine.space(), !committed.isEmpty {
            textDocumentProxy.insertText(committed)
            engine.flush()
        } else if let raw = engine.commitRaw(), !raw.isEmpty {
            textDocumentProxy.insertText(raw)
        }
        engine.reset()
    }

    private func switchMode(_ newMode: Mode) {
        if newMode == .numbers || newMode == .symbols {
            if mode == .chinese || mode == .english { modeBeforeNumbers = mode }
        }
        if newMode == .clipboard, mode == .chinese || mode == .english {
            modeBeforeClipboard = mode
        }
        if newMode == .phrases, mode == .chinese || mode == .english {
            modeBeforePhrases = mode
        }
        if mode == .chinese && newMode != .chinese {
            commitCompositionIfNeeded()
        }
        if newMode == .symbols {
            symbolCategory = SymbolCatalog.lastCategory
        }
        mode = newMode
        if newMode == .chinese { shift = .off }
        rebuildRows()
    }

    private func tapShift() {
        if mode == .chinese {
            // 中文模式 Shift：切英文并大写（搜狗式）。
            commitCompositionIfNeeded()
            mode = .english
            shift = .on
            rebuildRows()
            return
        }
        let now = Date()
        if let last = lastShiftTap, now.timeIntervalSince(last) < 0.35 {
            shift = .caps
        } else {
            shift = shift == .off ? .on : .off
        }
        lastShiftTap = now
        rebuildRows()
    }

    // MARK: - 长按退格

    @objc private func backspaceLongPress(_ g: UILongPressGestureRecognizer) {
        switch g.state {
        case .began:
            stopBackspaceTimer()
            didLongPressBackspace = true
            backspaceStartedAt = Date()
            deleteSyllable()
            scheduleBackspaceRepeat(after: 0.15)
        case .ended:
            stopBackspaceTimer()
        case .cancelled, .failed:
            stopBackspaceTimer()
            didLongPressBackspace = false
        default:
            break
        }
    }

    private func scheduleBackspaceRepeat(after interval: TimeInterval) {
        backspaceTimer?.invalidate()
        backspaceTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: false) { [weak self] _ in
            guard let self, let startedAt = self.backspaceStartedAt else { return }
            self.backspaceTimer = nil
            self.deleteDuringLongPress(elapsed: Date().timeIntervalSince(startedAt))
            self.scheduleBackspaceRepeat(after: self.backspaceRepeatInterval(
                elapsed: Date().timeIntervalSince(startedAt)))
        }
    }

    private func stopBackspaceTimer() {
        backspaceTimer?.invalidate()
        backspaceTimer = nil
        backspaceStartedAt = nil
    }

    private func backspaceRepeatInterval(elapsed: TimeInterval) -> TimeInterval {
        // 整词阶段一词一顿：间隔放回约 0.16 秒，避免 0.05 秒一词把整段一口删光。
        if elapsed >= 1.8 { return 0.16 }
        if elapsed >= 1.2 { return 0.05 }
        if elapsed >= 0.6 { return 0.09 }
        return 0.15
    }

    private func deleteDuringLongPress(elapsed: TimeInterval) {
        guard elapsed >= 1.8, !(mode == .chinese && engine.isComposing),
              let count = asciiWordDeletionCount(before: textDocumentProxy.documentContextBeforeInput) else {
            deleteSyllable()
            return
        }
        for _ in 0..<count { textDocumentProxy.deleteBackward() }
    }

    /// 只把光标前连续的 ASCII 字母/数字当作词；词内撇号须夹在字母/数字之间。
    /// 词后标点不属于词，会先由逐字退格删掉；词前空白随词一起删。
    private func asciiWordDeletionCount(before context: String?) -> Int? {
        guard let context else { return nil }
        let characters = Array(context)
        guard let last = characters.last, isASCIIWordCharacter(last) else { return nil }

        var start = characters.count
        while start > 0 {
            let character = characters[start - 1]
            if isASCIIWordCharacter(character) {
                start -= 1
            } else if isApostrophe(character), start >= 2,
                      isASCIIWordCharacter(characters[start - 2]) {
                start -= 1
            } else {
                break
            }
        }
        guard start < characters.count else { return nil }
        let word = characters[start...]
        guard let first = word.first, isASCIIWordCharacter(first) else { return nil }
        var deletionStart = start
        if deletionStart > 0, characters[deletionStart - 1].isWhitespace {
            deletionStart -= 1
        }
        return characters.count - deletionStart
    }

    private func isASCIIWordCharacter(_ character: Character) -> Bool {
        character.unicodeScalars.count == 1
            && character.unicodeScalars.first.map {
                (0x41...0x5A).contains($0.value)
                    || (0x61...0x7A).contains($0.value)
                    || (0x30...0x39).contains($0.value)
            } == true
    }

    private func isApostrophe(_ character: Character) -> Bool {
        character == "'" || character == "’"
    }

    private func deleteSyllable() {
        if mode == .chinese, engine.deleteSyllable() {
            updateUI()
        } else {
            textDocumentProxy.deleteBackward()
        }
    }

    // MARK: - 按键

    private func tapLetter(_ ch: Character) {
        lastSpaceTap = nil
        if didLongPressAccent {
            didLongPressAccent = false
            return
        }
        hideAccentVariantPanel()
        if mode == .english {
            let text = shift != .off ? String(ch).uppercased() : String(ch)
            textDocumentProxy.insertText(text)
            if shift == .on {
                shift = .off
                rebuildRows()
            }
            updateUI()
            return
        }
        hideCommitStrip()
        if engine.push(ch) { updateUI() }
    }

    /// 数字页直打键统一处理上屏副作用与智能标点；符号目录等明确选符号的入口不经过这里。
    private func tapDirectKey(_ key: String) {
        lastSpaceTap = nil
        hideCommitStrip()
        guard !engine.isComposing else {
            textDocumentProxy.insertText(key)
            return
        }

        let before = textDocumentProxy.documentContextBeforeInput
        let previous = before?.last
        switch key {
        case "\"":
            // 第三方键盘读不到系统智能标点设置；宿主未声明或声明默认/开启时按开启处理。
            guard textDocumentProxy.smartQuotesType != .no else {
                textDocumentProxy.insertText(key)
                return
            }
            let opening = previous.map(isOpeningQuoteContext) ?? true
            textDocumentProxy.insertText(opening ? "“" : "”")
        case "'":
            guard textDocumentProxy.smartQuotesType != .no else {
                textDocumentProxy.insertText(key)
                return
            }
            if let previous, previous.isLetter || previous.isNumber {
                textDocumentProxy.insertText("’")
            } else if previous == nil || previous.map(isOpeningSingleQuoteContext) == true {
                textDocumentProxy.insertText("‘")
            } else {
                textDocumentProxy.insertText("’")
            }
        case "-":
            // 第三方键盘读不到系统智能标点设置；宿主未声明或声明默认/开启时按开启处理。
            if textDocumentProxy.smartDashesType != .no,
               let before, before.hasSuffix("-"),
               before.dropLast().last.map({ $0 != "-" && $0 != "—" && $0 != "–" }) ?? true {
                textDocumentProxy.deleteBackward()
                textDocumentProxy.insertText("—")
            } else {
                textDocumentProxy.insertText(key)
            }
        case ".":
            if let before, before.hasSuffix(".."),
               before.dropLast(2).last.map({ $0 != "." && $0 != "…" }) ?? true {
                textDocumentProxy.deleteBackward()
                textDocumentProxy.deleteBackward()
                textDocumentProxy.insertText("…")
            } else {
                textDocumentProxy.insertText(key)
            }
        default:
            textDocumentProxy.insertText(key)
        }
    }

    private func isOpeningQuoteContext(_ character: Character) -> Bool {
        character.isWhitespace
            || "([{“‘—–/".contains(character)
    }

    private func isOpeningSingleQuoteContext(_ character: Character) -> Bool {
        character.isWhitespace || "([{“‘".contains(character)
    }

    private func tapBackspace() {
        lastSpaceTap = nil
        hideCommitStrip()
        if didLongPressBackspace {
            didLongPressBackspace = false
            return
        }
        if mode == .chinese, engine.backspace() {
            updateUI()
        } else {
            textDocumentProxy.deleteBackward()
        }
    }

    private func tapCandidate(_ index: Int) {
        guard mode == .chinese else { return }
        let detail = engine.glossDetail(index)
        guard let committed = engine.select(index) else { return }
        if !committed.isEmpty {
            textDocumentProxy.insertText(committed)
            engine.flush()
        }
        updateUI()
        if let detail, committed == detail.word, let sense = detail.senses.first {
            showCommitStrip(word: detail.word, sense: sense)
        }
    }

    /// 点译词：上屏英文单词，组合按选中文候选一样推进。
    private func tapGloss(_ index: Int) {
        guard mode == .chinese, let committed = engine.selectGloss(index) else { return }
        if !committed.isEmpty {
            textDocumentProxy.insertText(committed)
            engine.flush()
        }
        updateUI()
    }

    /// 空格触控板：横向每拖约 18pt 移一个字符，拖动中空格键变灰示意
    /// 已进入移光标状态；松手后 0.3 秒内抑制空格上屏，拖动不补空格。
    /// 只在没组句时生效——组句中空格是选首选，拖动不抢。
    @objc private func spacePan(_ g: UIPanGestureRecognizer) {
        guard !engine.isComposing else { return }
        let button = g.view as? UIButton
        switch g.state {
        case .began:
            spacePanAppliedChars = 0
        case .changed:
            let dx = g.translation(in: g.view).x
            guard abs(dx) > 6 else { return }
            button?.backgroundColor = palette.functionKey
            let target = Int(dx / 14)
            let delta = target - spacePanAppliedChars
            if delta != 0 {
                textDocumentProxy.adjustTextPosition(byCharacterOffset: delta)
                spacePanAppliedChars = target
            }
        case .ended, .cancelled, .failed:
            button?.backgroundColor = palette.key
            if spacePanAppliedChars != 0 {
                suppressSpaceTapUntil = Date().addingTimeInterval(0.3)
                hideCommitStrip()
            }
            spacePanAppliedChars = 0
        default:
            break
        }
    }

    private func tapSpace() {
        if let until = suppressSpaceTapUntil, Date() < until {
            suppressSpaceTapUntil = nil
            return
        }
        if mode == .chinese {
            let detail = engine.glossDetail(0)
            if let committed = engine.space() {
                if !committed.isEmpty {
                    textDocumentProxy.insertText(committed)
                    engine.flush()
                }
                updateUI()
                if let detail, committed == detail.word, let sense = detail.senses.first {
                    showCommitStrip(word: detail.word, sense: sense)
                }
                return
            }
        }
        // 双击空格出句号，和系统键盘一样：英文把刚打的空格换成
        // 「. 」并自动大写下一句首字母，中文没组句时换成「。」。
        // 前一个字符是标点/空格时不触发，不出「..」或「。。」。
        let now = Date()
        if mode == .chinese || mode == .english,
           let last = lastSpaceTap, now.timeIntervalSince(last) < 0.45,
           let before = textDocumentProxy.documentContextBeforeInput,
           before.hasSuffix(" "),
           let prev = before.dropLast().last, prev.isLetter || prev.isNumber {
            hideCommitStrip()
            textDocumentProxy.deleteBackward()
            if mode == .english {
                textDocumentProxy.insertText(". ")
                if shift == .off, textDocumentProxy.autocapitalizationType != .none {
                    shift = .on
                    rebuildRows()
                }
            } else {
                textDocumentProxy.insertText("。")
            }
            lastSpaceTap = nil
            return
        }
        lastSpaceTap = now
        hideCommitStrip()
        textDocumentProxy.insertText(" ")
        applyAutoCapitalizationAfterBoundary()
        updateUI()
    }

    /// 句首自动大写（系统键盘式）：英文模式手动打完句末标点
    /// （. ! ? …，可带收尾引号/括号）再按空格，下一句首字母自动大写，
    /// 不用自己够 Shift；换行后同理。读宿主输入框声明的
    /// autocapitalizationType：声明不自动大写（.none，如密码/代码框）
    /// 就不抢，声明每词大写（.words）则每个空格后都大写，
    /// 声明全大写（.allCharacters）则锁定大写。
    /// 缩写（e.g. / i.e. / U.S. 这类单字母加点连写）不误大写下一词。
    /// 只在空格/换行上屏这一刻判定，用户随后手动关 Shift 不会被立刻顶回去。
    private func applyAutoCapitalizationAfterBoundary() {
        guard mode == .english, shift == .off else { return }
        // 宿主没声明时按系统默认的句首大写处理。
        switch textDocumentProxy.autocapitalizationType ?? .sentences {
        case .none:
            return
        case .allCharacters:
            shift = .caps
        case .words:
            shift = .on
        case .sentences:
            guard let before = textDocumentProxy.documentContextBeforeInput else { return }
            if before.hasSuffix("\n") {
                shift = .on
                break
            }
            var core = before
            while let last = core.last, last == " " || last == "\t" {
                core.removeLast()
            }
            while let last = core.last, "\"'\u{201D}\u{2019})]}".contains(last) {
                core.removeLast()
            }
            guard let end = core.last, ".!?\u{2026}".contains(end) else { return }
            // 缩写守卫：e.g. / U.S. 结尾是「.字母.」，后面还是同一句。
            let chars = Array(core)
            if end == ".", chars.count >= 3,
               chars[chars.count - 2].isLetter, chars[chars.count - 3] == "." {
                return
            }
            shift = .on
        @unknown default:
            return
        }
        rebuildRows()
    }

    private func tapReturn() {
        lastSpaceTap = nil
        if mode == .chinese, let committed = engine.commitRaw() {
            if !committed.isEmpty { textDocumentProxy.insertText(committed) }
            updateUI()
            return
        }
        textDocumentProxy.insertText("\n")
        applyAutoCapitalizationAfterBoundary()
    }

    // MARK: - 刷新

    private func preeditDisplay() -> String {
        let preedit = engine.preedit
        guard engine.isComposing else { return "" }
        let cur = engine.cursor
        guard cur > 0, cur < preedit.count else { return preedit }
        let idx = preedit.index(preedit.startIndex, offsetBy: cur)
        var s = preedit
        s.insert("|", at: idx)
        return s
    }

    /// 候选栏只放首义的短显示文本；完整译文仍用于无障碍朗读与点按上屏。
    private func candidateGlossDisplay(_ gloss: String) -> String {
        let withoutNotes = gloss.replacingOccurrences(
            of: #"\s*\([^)]*\)"#, with: "", options: .regularExpression)
        var firstMeaning = withoutNotes
            .components(separatedBy: CharacterSet(charactersIn: ";；"))
            .first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        // 整条释义都在括号里时净化会清空显示，退回原文，英文不能凭空消失。
        if firstMeaning.isEmpty {
            firstMeaning = gloss.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        let limit = 22
        guard firstMeaning.count > limit else { return firstMeaning }
        let prefix = String(firstMeaning.prefix(limit))
        if let boundary = prefix.lastIndex(where: \.isWhitespace), boundary > prefix.startIndex {
            return String(prefix[..<boundary]).trimmingCharacters(in: .whitespaces) + "…"
        }
        return prefix + "…"
    }

    private func updateUI() {
        guard preeditLabel != nil else { return }
        // 候选变了，旧详情/展开面板不再对应当前候选，收起。
        hideGlossDetail()
        hideExpandedPanel()
        preeditLabel.text = mode == .chinese ? preeditDisplay() : ""
        let cands = mode == .chinese ? engine.candidates : []
        let glosses = mode == .chinese ? engine.candidateGlosses : []
        for (i, b) in candidateButtons.enumerated() {
            b.setTitle(i < cands.count ? cands[i] : "", for: .normal)
        }
        for (i, b) in glossButtons.enumerated() {
            let fullGloss = i < glosses.count ? glosses[i] : ""
            var title = candidateGlossDisplay(fullGloss)
            var label = fullGloss
            // 首选英文带音标一起常显（如 hello /həˈloʊ/），打字顺便学发音；
            // 无障碍标签用完整译文加音标，朗读不丢信息。
            if i == 0, !title.isEmpty, let first = cands.first {
                if firstIpaCache?.word != first || firstIpaCache?.gloss != fullGloss {
                    let ipa = engine.glossDetail(0)?.senses.first?.ipa ?? ""
                    firstIpaCache = (first, fullGloss, ipa)
                }
                if let ipa = firstIpaCache?.ipa, !ipa.isEmpty {
                    title = "\(title) \(ipa)"
                    label = "\(fullGloss) \(ipa)"
                }
            }
            b.setTitle(title, for: .normal)
            b.accessibilityLabel = label
            b.accessibilityValue = title
            // 没释义只显中文：英文行留固定高但空着，
            // 各格中文上下对齐，候选栏高度也不随释义有无跳动。
        }
        // 首选格高亮（系统候选式），其余透明；没候选时不高亮。
        for (i, cell) in candidateCells.enumerated() {
            cell.backgroundColor = (i == 0 && !cands.isEmpty) ? palette.key : .clear
            if i == 0 && !cands.isEmpty {
                cell.layer.shadowColor = palette.keyShadow.cgColor
                cell.layer.shadowOffset = CGSize(width: 0, height: 1)
                cell.layer.shadowRadius = 0
                cell.layer.shadowOpacity = 1
            } else {
                cell.layer.shadowOpacity = 0
            }
        }
        // 展开钮只在候选超过候选栏 4 格时露出来。
        expandButton?.isHidden = !(mode == .chinese && cands.count > 4)
        // 组句中让位给候选；没在组句显示空闲复习条/每日一词。
        if engine.isComposing || (mode != .chinese && mode != .english) {
            hideIdleStrip()
        } else {
            refreshIdleStrip()
        }
        refreshReverseStrip()
    }
}
