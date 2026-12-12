import SwiftUI

/// 容器 App 最小功能：放数据说明、开关页（自检）、调试输入框。
/// 真正的打字在键盘扩展里；这里的输入框用来在模拟器里调出键盘。
struct ContentView: View {
    @State private var text = ""
    @State private var selfTest = ""
    @State private var engineTest = ""
    @State private var learnInfo = ""
    @State private var glossEnabled = QingjianEngine.glossEnabledPref
    @State private var personal: [(word: String, english: String)] = []
    @State private var newWord = ""
    @State private var newEnglish = ""
    @State private var personalMessage = ""
    @State private var diagInfo = ""
    @State private var stressInfo = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("调试输入框") {
                    TextField("点这里，用青简键盘打字", text: $text)
                        .accessibilityIdentifier("debugField")
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Text("当前内容：\(text)")
                        .accessibilityIdentifier("debugText")
                }
                Section("自检") {
                    Button("运行自检") { runSelfTest() }
                        .accessibilityIdentifier("selfTestButton")
                    Text(selfTest)
                        .accessibilityIdentifier("selfTestResult")
                    Text(engineTest)
                        .accessibilityIdentifier("engineResult")
                }
                Section("P3 诊断") {
                    Button("刷新诊断") { diagInfo = QingjianEngine.shared.diagnosticsText() }
                        .accessibilityIdentifier("diagButton")
                    Text(diagInfo)
                        .accessibilityIdentifier("diagResult")
                        .font(.footnote)
                    Button("压力测试（500 次选词）") {
                        stressInfo = QingjianEngine.shared.stressTest()
                    }
                    .accessibilityIdentifier("stressButton")
                    Text(stressInfo)
                        .accessibilityIdentifier("stressResult")
                        .font(.footnote)
                    Text("真机验证：先在任意输入框用青简键盘打几个字，再回这里点「刷新诊断」截图即可。键盘须在设置里允许完全访问，扩展内存与共享状态才上报得过来。")
                        .font(.footnote)
                }
                Section("学习数据") {
                    Button("查看学习目录") { showLearnInfo() }
                        .accessibilityIdentifier("learnInfoButton")
                    Text(learnInfo)
                        .accessibilityIdentifier("learnInfoResult")
                        .font(.footnote)
                }
                Section("译词") {
                    Toggle("候选旁显示英文译词", isOn: $glossEnabled)
                        .accessibilityIdentifier("glossToggle")
                        .onChange(of: glossEnabled) { _, on in
                            QingjianEngine.glossEnabledPref = on
                            QingjianEngine.shared.applyGlossPref()
                        }
                    Text("打拼音时候选下显示英文释义，点英文可直接上屏英文单词。长按候选可看全部释义和音标。")
                        .font(.footnote)
                }
                Section("个人词库") {
                    Text("自己加的中文→英文，候选译词优先显示你的。加完切回键盘即生效。")
                        .font(.footnote)
                    HStack {
                        TextField("中文词", text: $newWord)
                            .accessibilityIdentifier("personalWordField")
                            .autocorrectionDisabled()
                        TextField("英文", text: $newEnglish)
                            .accessibilityIdentifier("personalEnglishField")
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        Button("添加") { addPersonal() }
                            .accessibilityIdentifier("personalAddButton")
                    }
                    if !personalMessage.isEmpty {
                        Text(personalMessage)
                            .font(.footnote)
                            .accessibilityIdentifier("personalMessage")
                    }
                    ForEach(personal, id: \.word) { entry in
                        HStack {
                            Text(entry.word)
                            Spacer()
                            Text(entry.english)
                                .foregroundStyle(.secondary)
                        }
                        .accessibilityIdentifier("personalEntry_\(entry.word)")
                    }
                    .onDelete { offsets in
                        for i in offsets {
                            QingjianEngine.shared.personalRemove(word: personal[i].word)
                        }
                        refreshPersonal()
                    }
                }
                Section("启用键盘") {
                    Text("设置 → 通用 → 键盘 → 键盘 → 添加新键盘 → 青简；再回到这里点输入框，点地球仪键可切换回其他键盘。")
                        .font(.footnote)
                }
            }
            .navigationTitle("青简")
            .onAppear { refreshPersonal(); diagInfo = QingjianEngine.shared.diagnosticsText() }
        }
    }

    private func refreshPersonal() {
        personal = QingjianEngine.shared.personalEntries()
    }

    private func addPersonal() {
        let word = newWord.trimmingCharacters(in: .whitespaces)
        let english = newEnglish.trimmingCharacters(in: .whitespaces)
        guard !word.isEmpty, !english.isEmpty else {
            personalMessage = "中文词和英文都要填。"
            return
        }
        if QingjianEngine.shared.personalSet(word: word, english: english) {
            personalMessage = "已加：\(word) → \(english)"
            newWord = ""
            newEnglish = ""
            refreshPersonal()
        } else {
            personalMessage = "没存上：个人词库文件不可写（App Group 不可用时键盘与主 App 不共享）。"
        }
    }

    private func runSelfTest() {
        selfTest = QingjianEngine.fontSelfTest()
        let e = QingjianEngine.shared
        if !e.ready {
            engineTest = "引擎未就绪：\(e.lastError)"
            return
        }
        for ch in "nihao" { _ = e.push(ch) }
        let preedit = e.preedit
        let cands = e.candidates
        let gloss = e.candidateGlosses.first ?? ""
        let commit = e.select(0) ?? ""
        let footprint = String(format: "%.1f", QingjianEngine.physFootprintMB())
        engineTest = "preedit=\(preedit) candidates=\(cands.joined(separator: ",")) gloss=\(gloss) commit=\(commit) ipaLoaded=\(e.ipaLoaded) physFootprintMB=\(footprint)"
        e.reset()
    }

    private func showLearnInfo() {
        let e = QingjianEngine.shared
        let group = e.appGroupAvailable ? "App Group 可用" : "App Group 不可用（模拟器无签名构建）"
        let dir = e.learnDir ?? "（无，学习只在内存）"
        learnInfo = "\(group)\n学习目录：\(dir)"
    }
}
