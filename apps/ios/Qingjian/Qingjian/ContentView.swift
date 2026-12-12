import SwiftUI

/// 容器 App 最小功能：放数据说明、开关页（自检）、调试输入框。
/// 真正的打字在键盘扩展里；这里的输入框用来在模拟器里调出键盘。
struct ContentView: View {
    @State private var text = ""
    @State private var selfTest = ""
    @State private var engineTest = ""
    @State private var learnInfo = ""
    @State private var glossEnabled = QingjianEngine.glossEnabledPref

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
                    Text("打拼音时候选下显示英文释义，点英文可直接上屏英文单词。")
                        .font(.footnote)
                }
                Section("启用键盘") {
                    Text("设置 → 通用 → 键盘 → 键盘 → 添加新键盘 → 青简；再回到这里点输入框，点地球仪键可切换回其他键盘。")
                        .font(.footnote)
                }
            }
            .navigationTitle("青简")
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
        engineTest = "preedit=\(preedit) candidates=\(cands.joined(separator: ",")) gloss=\(gloss) commit=\(commit)"
        e.reset()
    }

    private func showLearnInfo() {
        let e = QingjianEngine.shared
        let group = e.appGroupAvailable ? "App Group 可用" : "App Group 不可用（模拟器无签名构建）"
        let dir = e.learnDir ?? "（无，学习只在内存）"
        learnInfo = "\(group)\n学习目录：\(dir)"
    }
}
