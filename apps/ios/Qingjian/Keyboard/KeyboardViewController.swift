import UIKit

/// 键盘扩展：26 键 QWERTY + 顶部候选条 + 地球仪键。
/// 打字逻辑全在 Rust 引擎里（QingjianEngine），这里只做画键、转发触摸、
/// 用 textDocumentProxy 上屏。P1 只做竖屏；横屏不重排（后续再做）。
final class KeyboardViewController: UIInputViewController {
    private let engine = QingjianEngine.shared
    private var candidateButtons: [UIButton] = []
    private let preeditLabel = UILabel()
    private let candidateBar = UIStackView()
    private let rootStack = UIStackView()

    private let letterRows = ["qwertyuiop", "asdfghjkl", "zxcvbnm"]
    private let rowHeight: CGFloat = 46
    private let candidateHeight: CGFloat = 38

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.systemGray6
        buildUI()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        engine.reset()
        updateUI()
    }

    // MARK: - 界面

    private func keyWidth() -> CGFloat {
        // 扩展进程里 UIScreen.main 换算会报 Fault；用自己 view 的宽度（加载时已有 402x260）
        let w = view.bounds.width
        return ((w > 0 ? w : UIScreen.main.bounds.width) - 12) / 10
    }

    private func buildUI() {
        // 候选条：拼音行 + 最多 8 个候选
        preeditLabel.font = UIFont.systemFont(ofSize: 15)
        preeditLabel.textColor = UIColor.secondaryLabel
        preeditLabel.textAlignment = .center
        preeditLabel.accessibilityIdentifier = "preeditLabel"
        candidateBar.axis = .horizontal
        candidateBar.spacing = 2
        candidateBar.alignment = .fill
        candidateBar.distribution = .fill
        candidateBar.addArrangedSubview(preeditLabel)
        preeditLabel.widthAnchor.constraint(equalToConstant: 64).isActive = true
        for i in 0..<8 {
            let b = UIButton(type: .system)
            b.titleLabel?.font = UIFont.systemFont(ofSize: 17)
            b.setTitleColor(UIColor.label, for: .normal)
            b.accessibilityIdentifier = "candidate_\(i)"
            b.addAction(UIAction { [weak self] _ in self?.tapCandidate(i) }, for: .touchUpInside)
            candidateButtons.append(b)
            candidateBar.addArrangedSubview(b)
        }
        candidateBar.heightAnchor.constraint(equalToConstant: candidateHeight).isActive = true

        rootStack.axis = .vertical
        rootStack.spacing = 6
        rootStack.alignment = .fill
        rootStack.distribution = .fill
        rootStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(rootStack)
        NSLayoutConstraint.activate([
            rootStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 4),
            rootStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -4),
            rootStack.topAnchor.constraint(equalTo: view.topAnchor, constant: 4),
            rootStack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -4),
        ])
        rootStack.addArrangedSubview(candidateBar)
        for (index, row) in letterRows.enumerated() {
            rootStack.addArrangedSubview(letterRow(row, leadingUnits: index == 0 ? 0 : (index == 1 ? 0.5 : 1.5)))
        }
        rootStack.addArrangedSubview(bottomRow())
        // 固定总高：候选条 + 4 行键 + 间距 + 上下边距
        let total = candidateHeight + 4 * rowHeight + 5 * 6 + 8
        view.heightAnchor.constraint(equalToConstant: total).isActive = true
    }

    private func letterRow(_ letters: String, leadingUnits: CGFloat) -> UIStackView {
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 4
        row.alignment = .fill
        row.distribution = .fill
        let kw = keyWidth()
        if leadingUnits > 0 {
            row.addArrangedSubview(spacer(width: kw * leadingUnits))
        }
        for ch in letters {
            let b = makeKeyButton(title: String(ch), id: "key_\(ch)")
            b.addAction(UIAction { [weak self] _ in self?.tapLetter(ch) }, for: .touchUpInside)
            b.widthAnchor.constraint(equalToConstant: kw - 4).isActive = true
            row.addArrangedSubview(b)
        }
        if leadingUnits > 0 {
            row.addArrangedSubview(spacer(width: kw * leadingUnits))
        }
        row.heightAnchor.constraint(equalToConstant: rowHeight).isActive = true
        return row
    }

    private func bottomRow() -> UIStackView {
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 4
        row.alignment = .fill
        row.distribution = .fill
        let kw = keyWidth()
        let globe = makeKeyButton(title: "🌐", id: "key_globe", function: true)
        globe.addAction(UIAction { [weak self] _ in self?.advanceToNextInputMode() }, for: .touchUpInside)
        globe.widthAnchor.constraint(equalToConstant: kw * 1.5 - 4).isActive = true
        let space = makeKeyButton(title: "空格", id: "key_space", function: true)
        space.addAction(UIAction { [weak self] _ in self?.tapSpace() }, for: .touchUpInside)
        space.widthAnchor.constraint(equalToConstant: kw * 5 - 4).isActive = true
        let back = makeKeyButton(title: "⌫", id: "key_backspace", function: true)
        back.addAction(UIAction { [weak self] _ in self?.tapBackspace() }, for: .touchUpInside)
        back.widthAnchor.constraint(equalToConstant: kw * 1.5 - 4).isActive = true
        let ret = makeKeyButton(title: "换行", id: "key_return", function: true)
        ret.addAction(UIAction { [weak self] _ in self?.tapReturn() }, for: .touchUpInside)
        ret.widthAnchor.constraint(equalToConstant: kw * 2 - 4).isActive = true
        [globe, space, back, ret].forEach { row.addArrangedSubview($0) }
        row.heightAnchor.constraint(equalToConstant: rowHeight).isActive = true
        return row
    }

    private func spacer(width: CGFloat) -> UIView {
        let v = UIView()
        v.widthAnchor.constraint(equalToConstant: width).isActive = true
        return v
    }

    private func makeKeyButton(title: String, id: String, function: Bool = false) -> UIButton {
        let b = UIButton(type: .system)
        b.setTitle(title, for: .normal)
        b.titleLabel?.font = UIFont.systemFont(ofSize: 22)
        b.setTitleColor(UIColor.label, for: .normal)
        b.backgroundColor = function ? UIColor.systemGray4 : UIColor.systemBackground
        b.layer.cornerRadius = 5
        b.clipsToBounds = true
        b.accessibilityIdentifier = id
        return b
    }

    // MARK: - 按键

    private func tapLetter(_ ch: Character) {
        engine.push(ch)
        updateUI()
    }

    private func tapCandidate(_ index: Int) {
        guard let commit = engine.select(index) else { return }
        textDocumentProxy.insertText(commit)
        updateUI()
    }

    private func tapSpace() {
        if let commit = engine.space() {
            textDocumentProxy.insertText(commit)
        } else {
            textDocumentProxy.insertText(" ")
        }
        updateUI()
    }

    private func tapBackspace() {
        if engine.backspace() {
            updateUI()
        } else {
            textDocumentProxy.deleteBackward()
        }
    }

    private func tapReturn() {
        if let raw = engine.commitRaw() {
            textDocumentProxy.insertText(raw)
        } else {
            textDocumentProxy.insertText("\n")
        }
        updateUI()
    }

    /// 刷新候选条 + 拼音行 marked text。
    private func updateUI() {
        preeditLabel.text = engine.preedit
        let cands = engine.candidates
        for (i, b) in candidateButtons.enumerated() {
            if i < cands.count {
                b.setTitle(cands[i], for: .normal)
                b.accessibilityLabel = cands[i]
                b.isHidden = false
            } else {
                b.setTitle(nil, for: .normal)
                b.isHidden = true
            }
        }
        if engine.isComposing {
            let preedit = engine.preedit
            textDocumentProxy.setMarkedText(preedit, selectedRange: NSRange(location: preedit.count, length: 0))
        } else {
            textDocumentProxy.unmarkText()
        }
    }
}
