import UIKit

final class KeyboardViewController: UIInputViewController {
    private let engine = QingjianEngine.shared
    private let rowHeight: CGFloat = 48
    private var candidateButtons: [UIButton] = []
    private var preeditLabel: UILabel!
    private var backspaceButton: UIButton!
    private var backspaceTimer: Timer?
    private var didLongPressBackspace = false

    override func viewDidLoad() {
        super.viewDidLoad()
        buildUI()
        updateUI()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // 键盘收起时把学习数据落盘。
        engine.flush()
    }

    // MARK: - UI

    private func buildUI() {
        view.backgroundColor = .systemGray5
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 2
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 2),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -2),
            stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 2),
            stack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -2),
        ])
        stack.addArrangedSubview(makeCandidateBar())
        stack.addArrangedSubview(makeRow(["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"]))
        stack.addArrangedSubview(makeRow(["a", "s", "d", "f", "g", "h", "j", "k", "l"]))
        stack.addArrangedSubview(makeRow(["z", "x", "c", "v", "b", "n", "m", "⌫"], special: true))
        stack.addArrangedSubview(makeBottomRow())
    }

    private func makeCandidateBar() -> UIView {
        let bar = UIStackView()
        bar.axis = .horizontal
        bar.spacing = 2
        bar.distribution = .fill
        bar.alignment = .fill

        let left = UIButton(type: .system)
        left.setTitle("‹", for: .normal)
        left.titleLabel?.font = .systemFont(ofSize: 20, weight: .bold)
        left.backgroundColor = .systemGray4
        left.layer.cornerRadius = 6
        left.widthAnchor.constraint(equalToConstant: 30).isActive = true
        left.accessibilityIdentifier = "cursorLeft"
        left.addAction(UIAction { [weak self] _ in
            if self?.engine.cursorLeft() == true { self?.updateUI() }
        }, for: .touchUpInside)
        bar.addArrangedSubview(left)

        let preedit = UILabel()
        preedit.textAlignment = .center
        preedit.font = .systemFont(ofSize: 15)
        preedit.textColor = .label
        preedit.accessibilityIdentifier = "preeditLabel"
        preedit.widthAnchor.constraint(equalToConstant: 78).isActive = true
        preeditLabel = preedit
        bar.addArrangedSubview(preedit)

        let right = UIButton(type: .system)
        right.setTitle("›", for: .normal)
        right.titleLabel?.font = .systemFont(ofSize: 20, weight: .bold)
        right.backgroundColor = .systemGray4
        right.layer.cornerRadius = 6
        right.widthAnchor.constraint(equalToConstant: 30).isActive = true
        right.accessibilityIdentifier = "cursorRight"
        right.addAction(UIAction { [weak self] _ in
            if self?.engine.cursorRight() == true { self?.updateUI() }
        }, for: .touchUpInside)
        bar.addArrangedSubview(right)

        for i in 0..<6 {
            let b = UIButton(type: .system)
            b.titleLabel?.font = .systemFont(ofSize: 16)
            b.setTitleColor(.label, for: .normal)
            b.backgroundColor = .systemGray4
            b.layer.cornerRadius = 6
            b.accessibilityIdentifier = "candidate_\(i)"
            b.addAction(UIAction { [weak self] _ in self?.tapCandidate(i) }, for: .touchUpInside)
            candidateButtons.append(b)
            bar.addArrangedSubview(b)
        }
        return bar
    }

    private func makeRow(_ keys: [String], special: Bool = false) -> UIStackView {
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 2
        row.distribution = .fillEqually
        if special {
            let last = keys.last!
            for k in keys.dropLast() { row.addArrangedSubview(makeKeyButton(k)) }
            backspaceButton = makeKeyButton(last)
            backspaceButton.accessibilityIdentifier = "backspace"
            // 长按退格删一整个音节（重复触发）。
            let lp = UILongPressGestureRecognizer(
                target: self, action: #selector(backspaceLongPress(_:)))
            lp.minimumPressDuration = 0.5
            backspaceButton.addGestureRecognizer(lp)
            row.addArrangedSubview(backspaceButton)
        } else {
            for k in keys { row.addArrangedSubview(makeKeyButton(k)) }
        }
        row.heightAnchor.constraint(equalToConstant: rowHeight).isActive = true
        return row
    }

    private func makeKeyButton(_ title: String) -> UIButton {
        let b = UIButton(type: .system)
        b.setTitle(title, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: 20)
        b.setTitleColor(.label, for: .normal)
        b.backgroundColor = .white
        b.layer.cornerRadius = 6
        b.accessibilityIdentifier = "key_\(title)"
        b.addAction(UIAction { [weak self] _ in self?.tapKey(title) }, for: .touchUpInside)
        return b
    }

    private func makeBottomRow() -> UIStackView {
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 2
        row.distribution = .fillEqually
        row.heightAnchor.constraint(equalToConstant: rowHeight).isActive = true

        let globe = UIButton(type: .system)
        globe.setTitle("🌐", for: .normal)
        globe.titleLabel?.font = .systemFont(ofSize: 20)
        globe.backgroundColor = .systemGray4
        globe.layer.cornerRadius = 6
        globe.accessibilityIdentifier = "key_globe"
        globe.addAction(UIAction { [weak self] _ in
            self?.advanceToNextInputMode()
        }, for: .touchUpInside)
        row.addArrangedSubview(globe)

        let space = UIButton(type: .system)
        space.setTitle("空格", for: .normal)
        space.titleLabel?.font = .systemFont(ofSize: 16)
        space.setTitleColor(.label, for: .normal)
        space.backgroundColor = .white
        space.layer.cornerRadius = 6
        space.accessibilityIdentifier = "key_space"
        space.addAction(UIAction { [weak self] _ in self?.tapSpace() }, for: .touchUpInside)
        row.addArrangedSubview(space)

        let ret = UIButton(type: .system)
        ret.setTitle("换行", for: .normal)
        ret.titleLabel?.font = .systemFont(ofSize: 16)
        ret.setTitleColor(.label, for: .normal)
        ret.backgroundColor = .systemGray4
        ret.layer.cornerRadius = 6
        ret.accessibilityIdentifier = "key_return"
        ret.addAction(UIAction { [weak self] _ in self?.tapReturn() }, for: .touchUpInside)
        row.addArrangedSubview(ret)
        return row
    }

    // MARK: - 长按退格

    @objc private func backspaceLongPress(_ g: UILongPressGestureRecognizer) {
        switch g.state {
        case .began:
            didLongPressBackspace = true
            deleteSyllable()
            backspaceTimer = Timer.scheduledTimer(
                withTimeInterval: 0.15, repeats: true
            ) { [weak self] _ in self?.deleteSyllable() }
        case .ended, .cancelled, .failed:
            backspaceTimer?.invalidate()
            backspaceTimer = nil
        default:
            break
        }
    }

    private func deleteSyllable() {
        if engine.deleteSyllable() {
            updateUI()
        } else {
            textDocumentProxy.deleteBackward()
        }
    }

    // MARK: - 按键

    private func tapKey(_ title: String) {
        if title == "⌫" {
            if didLongPressBackspace {
                // 长按已删过音节，这次抬起不重复删。
                didLongPressBackspace = false
                return
            }
            if engine.backspace() {
                updateUI()
            } else {
                textDocumentProxy.deleteBackward()
            }
            return
        }
        guard let ch = title.first else { return }
        if engine.push(ch) { updateUI() }
    }

    private func tapCandidate(_ index: Int) {
        guard let committed = engine.select(index) else { return }
        // committed == "" 表示前缀词先 hold 住（未上屏），只刷新候选，不插文字。
        if !committed.isEmpty {
            textDocumentProxy.insertText(committed)
            engine.flush()
        }
        updateUI()
    }

    private func tapSpace() {
        if let committed = engine.space() {
            if !committed.isEmpty {
                textDocumentProxy.insertText(committed)
                engine.flush()
            }
            updateUI()
            return
        }
        textDocumentProxy.insertText(" ")
    }

    private func tapReturn() {
        if let committed = engine.commitRaw() {
            if !committed.isEmpty { textDocumentProxy.insertText(committed) }
            updateUI()
            return
        }
        textDocumentProxy.insertText("\n")
    }

    // MARK: - 刷新

    /// 拼音行：光标不在末尾时在光标处插一个可见的 `|`。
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

    private func updateUI() {
        preeditLabel.text = preeditDisplay()
        let cands = engine.candidates
        for (i, b) in candidateButtons.enumerated() {
            let text = i < cands.count ? cands[i] : ""
            b.setTitle(text, for: .normal)
        }
    }
}
