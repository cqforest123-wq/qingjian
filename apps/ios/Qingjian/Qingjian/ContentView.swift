import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// 容器 App 最小功能：放数据说明、开关页（自检）、调试输入框。
/// 真正的打字在键盘扩展里；这里的输入框用来在模拟器里调出键盘。
struct ContentView: View {
    private enum WordbookSort: String, CaseIterable, Identifiable {
        case newest = "最新收藏"
        case oldest = "最早收藏"
        case dueFirst = "到期优先"
        case englishAZ = "英文 A–Z"

        var id: String { rawValue }
    }

    private enum WordbookFilter: String, CaseIterable, Identifiable {
        case all = "全部"
        case due = "到期"
        case pending = "待复习"
        case mastered = "已掌握"

        var id: String { rawValue }
    }
    #if DEBUG
    /// UI 测试种子只在启动时种一次，复习页返回触发 onAppear 时不能重种。
    private static var didSeedReview = false
    #endif
    @State private var text = ""
    @State private var debugSearchText = ""
    @State private var debugSentenceText = ""
    @State private var selfTest = ""
    @State private var engineTest = ""
    @State private var learnInfo = ""
    @State private var glossEnabled = QingjianEngine.glossEnabledPref
    @State private var fuzzyMask = QingjianEngine.fuzzyMaskPref
    @State private var shuangpinCode = QingjianEngine.shuangpinCodePref
    @State private var traditionalCode = QingjianEngine.traditionalCodePref
    @State private var symbolMessage = ""
    @State private var clipboardEnabled = ClipboardHistory.isEnabled
    @State private var clipboardCount = ClipboardHistory.count()
    @State private var clipboardMessage = ""
    @State private var learningEnabled = CandidateLearning.isEnabled
    @State private var learningStats = CandidateLearning.Stats()
    @State private var learningMessage = ""
    @State private var showClearLearningConfirm = false
    @State private var phrases: [String] = []
    @State private var newPhrase = ""
    @State private var phraseMessage = ""
    @State private var learningLanguage = QingjianEngine.learningLanguagePref
    @State private var personal: [(word: String, english: String)] = []
    @State private var newWord = ""
    @State private var newEnglish = ""
    @State private var personalMessage = ""
    @State private var diagInfo = ""
    @State private var stressInfo = ""
    @State private var wordbook: [QingjianEngine.WordbookEntry] = []
    @State private var wordbookSearch = ""
    @State private var wordbookFilter: WordbookFilter = .all
    @AppStorage("wordbookSort") private var wordbookSort = WordbookSort.newest
    @State private var exportFileURL: URL?
    @State private var wordbookImportMessage = ""
    @State private var showWordbookFileImport = false
    @State private var showWordbookPasteImport = false
    @State private var wordbookPasteText = ""
    @State private var dailyWord: QingjianEngine.DailyWord?
    @State private var keyboardTheme = KeyboardAppearance.load(
        from: UserDefaults(suiteName: KeyboardAppearance.appGroup)).theme
    @State private var keyboardHeight = KeyboardAppearance.load(
        from: UserDefaults(suiteName: KeyboardAppearance.appGroup)).height
    @State private var keyboardSpacing = KeyboardAppearance.load(
        from: UserDefaults(suiteName: KeyboardAppearance.appGroup)).spacing
    @State private var keyboardLayout = KeyboardAppearance.load(
        from: UserDefaults(suiteName: KeyboardAppearance.appGroup)).layout
    @State private var keyboardAppearanceMessage = ""

    private var wordbookDueCount: Int {
        wordbook.filter { !$0.mastered && $0.isDue() }.count
    }

    private var wordbookMasteredCount: Int {
        wordbook.filter { $0.mastered }.count
    }

    private var wordbookFiltered: [QingjianEngine.WordbookEntry] {
        // 状态互斥：已掌握优先独立归类，不受过期日期影响。
        let byStatus = wordbook.filter { entry in
            switch wordbookFilter {
            case .all: return true
            case .due: return !entry.mastered && entry.isDue()
            case .pending: return !entry.mastered && !entry.isDue()
            case .mastered: return entry.mastered
            }
        }
        let q = wordbookSearch.trimmingCharacters(in: .whitespaces)
        let searched = q.isEmpty ? byStatus : byStatus.filter {
            $0.chinese.contains(q) || $0.english.lowercased().contains(q.lowercased())
        }
        return searched.sorted(by: wordbookSortsBefore)
    }

    private func wordbookSortsBefore(
        _ lhs: QingjianEngine.WordbookEntry,
        _ rhs: QingjianEngine.WordbookEntry
    ) -> Bool {
        switch wordbookSort {
        case .newest:
            if lhs.savedAt != rhs.savedAt { return lhs.savedAt > rhs.savedAt }
        case .oldest:
            if lhs.savedAt != rhs.savedAt { return lhs.savedAt < rhs.savedAt }
        case .dueFirst:
            if lhs.mastered != rhs.mastered { return !lhs.mastered }
            if lhs.dueAt != rhs.dueAt { return lhs.dueAt < rhs.dueAt }
        case .englishAZ:
            let lhsEnglish = lhs.english.lowercased()
            let rhsEnglish = rhs.english.lowercased()
            if lhsEnglish != rhsEnglish { return lhsEnglish < rhsEnglish }
        }

        if lhs.savedAt != rhs.savedAt { return lhs.savedAt > rhs.savedAt }
        if lhs.chinese != rhs.chinese { return lhs.chinese < rhs.chinese }
        return lhs.english.lowercased() < rhs.english.lowercased()
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("每日一词") {
                    if let dailyWord {
                        Text(dailyWord.chinese).font(.title3.weight(.semibold)).accessibilityIdentifier("dailyWordChinese")
                        HStack {
                            Text(dailyWord.english)
                            if !dailyWord.ipa.isEmpty { Text(dailyWord.ipa).foregroundStyle(.secondary) }
                        }
                        if !dailyWord.pos.isEmpty { Text(dailyWord.pos).font(.footnote).foregroundStyle(.secondary) }
                        if !dailyWord.exampleTarget.isEmpty {
                            Text(dailyWord.exampleTarget + (dailyWord.exampleSource.isEmpty ? "" : "\n\(dailyWord.exampleSource)"))
                                .font(.footnote)
                        }
                        HStack {
                            Button("查看词条") {
                                QingjianEngine.shared.recordFootprint(.lookup)
                            }
                            Spacer()
                            Button(QingjianEngine.shared.wordbookContains(chinese: dailyWord.chinese, english: dailyWord.english) ? "已收藏" : "收藏") {
                                _ = QingjianEngine.shared.wordbookAdd(chinese: dailyWord.chinese, english: dailyWord.english,
                                                                      ipa: dailyWord.ipa, pos: dailyWord.pos)
                                refreshWordbook()
                            }
                        }
                    } else {
                        Text("暂时没有可显示的词条")
                    }
                }
                Section("调试输入框") {
                    TextField("点这里，用青简键盘打字", text: $text)
                        .accessibilityIdentifier("debugField")
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("点这里，句首应自动大写", text: $debugSentenceText)
                        .accessibilityIdentifier("debugSentenceField")
                        .textInputAutocapitalization(.sentences)
                        .autocorrectionDisabled()
                    Text("当前内容：\(text)")
                        .accessibilityIdentifier("debugText")
                    TextField("点这里，回车键应变「搜索」", text: $debugSearchText)
                        .accessibilityIdentifier("debugSearchField")
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.search)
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
                    ForEach(QingjianEngine.LearningLanguage.allCases, id: \.rawValue) { lang in
                        Button {
                            learningLanguage = lang
                            QingjianEngine.learningLanguagePref = lang
                            refreshPersonal()
                            refreshWordbook()
                        } label: {
                            HStack {
                                Text(lang.isAvailable
                                     ? "学习语言：\(lang.displayName)"
                                     : "学习语言：\(lang.displayName)（词库未备）")
                                Spacer()
                                if learningLanguage == lang {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                        .disabled(!lang.isAvailable)
                        .accessibilityIdentifier("learningLanguage_\(lang.rawValue)")
                    }
                    Text("日语词库还没备好，先留位置；词库到位后这里就能选，个人词库和生词本按语言分开存，不会混。")
                        .font(.footnote)
                }
                Section("键盘外观") {
                    Text("青简 iOS \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?") (\(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"))")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Picker("主题", selection: $keyboardTheme) {
                        ForEach(KeyboardAppearance.Theme.allCases) { theme in
                            Text(theme.title).tag(theme)
                        }
                    }
                    .accessibilityIdentifier("keyboardThemePicker")
                    Picker("按键高度", selection: $keyboardHeight) {
                        ForEach(KeyboardAppearance.Height.allCases) { height in
                            Text(height.title).tag(height)
                        }
                    }
                    .accessibilityIdentifier("keyboardHeightPicker")
                    Picker("按键间距", selection: $keyboardSpacing) {
                        ForEach(KeyboardAppearance.Spacing.allCases) { spacing in
                            Text(spacing.title).tag(spacing)
                        }
                    }
                    .accessibilityIdentifier("keyboardSpacingPicker")
                    Picker("按键布局", selection: $keyboardLayout) {
                        ForEach(KeyboardAppearance.Layout.allCases) { layout in
                            Text(layout.title).tag(layout)
                        }
                    }
                    .accessibilityIdentifier("keyboardLayoutPicker")
                    Text("布局三档：标准齐宽；空格加宽收窄底部功能键、空格更宽；二行缩进把 asdf 行左右各缩进约半个键宽。改动在下面预览即时生效，切回键盘下次出现时应用；键盘总高约 \(Int(KeyboardAppearance.Settings(theme: keyboardTheme, height: keyboardHeight, spacing: keyboardSpacing, layout: keyboardLayout).estimatedTotalHeight)) pt（候选栏 + 四行）。")
                        .font(.footnote)
                        .accessibilityIdentifier("keyboardLayoutSummary")
                    KeyboardAppearancePreview(
                        settings: KeyboardAppearance.Settings(
                            theme: keyboardTheme, height: keyboardHeight,
                            spacing: keyboardSpacing, layout: keyboardLayout))
                        .accessibilityIdentifier("keyboardAppearancePreview")
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("键盘外观预览")
                    if !keyboardAppearanceMessage.isEmpty {
                        Text(keyboardAppearanceMessage)
                            .font(.footnote)
                            .foregroundStyle(keyboardAppearanceMessage.hasPrefix("已保存")
                                             ? Color.secondary : Color.red)
                            .accessibilityIdentifier("keyboardAppearanceSaveStatus")
                    }
                }
                Section("模糊音") {
                    Text("分不清平翘舌、前后鼻音时打开，打 si 也能出「是」。只在你打开的规则内放宽，精确拼音仍排前面。")
                        .font(.footnote)
                    ForEach(QingjianEngine.fuzzyRules, id: \.key) { rule in
                        Toggle(rule.title, isOn: Binding(
                            get: { fuzzyMask & rule.bit != 0 },
                            set: { enabled in
                                if enabled {
                                    fuzzyMask |= rule.bit
                                } else {
                                    fuzzyMask &= ~rule.bit
                                }
                            }))
                            .accessibilityIdentifier("fuzzyToggle_\(rule.key)")
                    }
                    .onChange(of: fuzzyMask) { _, mask in
                        QingjianEngine.fuzzyMaskPref = mask
                        QingjianEngine.shared.applyFuzzyPref()
                    }
                }
                Section("双拼") {
                    Picker("双拼方案", selection: $shuangpinCode) {
                        ForEach(QingjianEngine.shuangpinOptions, id: \.code) { option in
                            Text(option.title).tag(option.code)
                        }
                    }
                    .accessibilityIdentifier("shuangpinPicker")
                    .onChange(of: shuangpinCode) { _, code in
                        QingjianEngine.shuangpinCodePref = code
                        QingjianEngine.shared.applyShuangpinPref()
                    }
                    Text("两键一个音节：如「开发」小鹤打 kdfa、自然码打 klfa，拼音行显示解码后的全拼。微软、搜狗、紫光三套的 ing 在分号键上，26 键键盘打不出，这里不提供。")
                        .font(.footnote)
                }
                Section("简繁输出") {
                    Picker("输出字形", selection: $traditionalCode) {
                        ForEach(QingjianEngine.traditionalOptions, id: \.code) { option in
                            Text(option.title).tag(option.code)
                        }
                    }
                    .accessibilityIdentifier("traditionalPicker")
                    .onChange(of: traditionalCode) { _, code in
                        QingjianEngine.traditionalCodePref = code
                        QingjianEngine.shared.applyTraditionalPref()
                    }
                    Text("候选与上屏换成所选字形，如「开发」出「開發」、「这里」台湾出「這裡」、香港出「這裏」。只换字形不换用语；词库与学习仍是简体，改回简体后已学到的照样管用。")
                        .font(.footnote)
                }
                Section("符号页") {
                    Text("键盘 123 页点 #+= 进符号页，分常用、标点、数学、货币、箭头、其他六类，中文标点在标点类最前面。常用页按你用过的次数置顶，没用过时先给中文写作最常用的标点；记录只存符号和次数、不存上下文。")
                        .font(.footnote)
                    Button("清除常用符号记录") {
                        SymbolCatalog.clearUsage()
                        symbolMessage = "已清除，常用页回到默认置顶"
                    }
                    .accessibilityIdentifier("symbolClearUsageButton")
                    if !symbolMessage.isEmpty {
                        Text(symbolMessage)
                            .font(.footnote)
                            .accessibilityIdentifier("symbolMessage")
                    }
                    Text("手写与笔画暂不提供：引擎没有手写识别模型与笔画数据，硬凑入口只会误认；生僻字可先用拼音或拆字，符号走上面的分类页。")
                        .font(.footnote)
                }
                Section("剪贴板历史") {
                    Toggle("收录复制的文字", isOn: $clipboardEnabled)
                        .accessibilityIdentifier("clipboardToggle")
                        .onChange(of: clipboardEnabled) { _, enabled in
                            ClipboardHistory.isEnabled = enabled
                            clipboardMessage = enabled
                                ? "已开收录，键盘打开剪贴板面板时收录新复制的文字。"
                                : "已关收录，新复制的文字不再进历史；已收录的保留，清空在下面。"
                        }
                    Text("键盘底部点「剪贴」打开面板，点一条上屏。收录要先开「允许完全访问」（设置 → 通用 → 键盘 → 键盘 → 青简）：没开时键盘读不到系统剪贴板、新复制的不会收录，面板里已有的仍可上屏。只收纯文本、单条不超过 2000 字、最多留 50 条，只存本机不联网。验证码、密码复制过也会被收录，介意就关掉收录或用完清空。")
                        .font(.footnote)
                    Text("已收录 \(clipboardCount) 条")
                        .font(.footnote)
                        .accessibilityIdentifier("clipboardCountText")
                    Button("清空剪贴板历史") {
                        ClipboardHistory.clear()
                        clipboardCount = ClipboardHistory.count()
                        clipboardMessage = "已清空，面板里不再有旧条目。"
                    }
                    .accessibilityIdentifier("clipboardClearButton")
                    if !clipboardMessage.isEmpty {
                        Text(clipboardMessage)
                            .font(.footnote)
                            .accessibilityIdentifier("clipboardMessage")
                    }
                }
                Section("常用短语") {
                    Text("整句原文（如地址、问候、固定回复），键盘底部点「短语」、点一条整句上屏，不用开完全访问。和个人词库不同：个人词库是中文词→英文译文、打拼音时进候选；短语不参与拼音候选。最多 100 条、单条不超过 500 字，只存本机。左滑一条可删除，键盘面板里点 ✕ 也能删。")
                        .font(.footnote)
                    HStack {
                        TextField("短语整句", text: $newPhrase)
                            .accessibilityIdentifier("phraseField")
                            .autocorrectionDisabled()
                        Button("添加") { addPhrase() }
                            .accessibilityIdentifier("phraseAddButton")
                    }
                    if !phraseMessage.isEmpty {
                        Text(phraseMessage)
                            .font(.footnote)
                            .accessibilityIdentifier("phraseMessage")
                    }
                    Text("共 \(phrases.count) 条")
                        .font(.footnote)
                        .accessibilityIdentifier("phraseCountText")
                    ForEach(phrases, id: \.self) { phrase in
                        Text(phrase)
                            .accessibilityIdentifier("phraseListEntry_\(phrase)")
                    }
                    .onDelete { offsets in
                        for i in offsets {
                            PhraseLibrary.remove(phrases[i])
                        }
                        phrases = PhraseLibrary.phrases()
                        phraseMessage = "已删除，键盘面板里同步消失。"
                    }
                }
                Section("候选排序学习") {
                    Toggle("记住我选过的词", isOn: $learningEnabled)
                        .accessibilityIdentifier("candidateLearningToggle")
                        .onChange(of: learningEnabled) { _, enabled in
                            CandidateLearning.isEnabled = enabled
                            QingjianEngine.shared.applyLearningPref()
                            learningMessage = enabled
                                ? "已开学习，选过的候选会慢慢排到前面。"
                                : "已关学习，不再记新选择；已学的仍参与排序，连已学的一起去掉用下面的清零。"
                        }
                    Text("打字时选过的候选会被记住：同一拼音下选过的词下次排前面，常连着打的词也会提前。只存本机、不联网。完全访问口径：学习本身不用开完全访问也能记，但记录存在与主 App 共享的目录里，键盘没开「允许完全访问」时进不了共享目录、只能在自己沙盒里学——这里的条数、开关和清零只作用于共享目录那份，传不到没开完全访问的键盘；开了完全访问，两边是同一份。")
                        .font(.footnote)
                    Text("已学 \(learningStats.totalEntries) 条：词 \(learningStats.wordEntries) 个（累计选过 \(learningStats.wordSelections) 次）· 拼音选择 \(learningStats.choiceEntries) 条 · 上下文 \(learningStats.ngramEntries) 条 · 自造词 \(learningStats.userWords) 个\(learningStats.otherEntries > 0 ? " · 其他 \(learningStats.otherEntries) 条" : "")")
                        .font(.footnote)
                        .accessibilityIdentifier("candidateLearningStats")
                    Button("清零学习记录", role: .destructive) {
                        showClearLearningConfirm = true
                    }
                    .accessibilityIdentifier("candidateLearningClearButton")
                    .confirmationDialog("清零学习记录？", isPresented: $showClearLearningConfirm,
                                        titleVisibility: .visible) {
                        Button("清零", role: .destructive) {
                            QingjianEngine.shared.clearCandidateLearning()
                            learningStats = QingjianEngine.shared.candidateLearningStats()
                            learningMessage = "已清零，候选回到默认排序；个人词库、生词本、常用短语和剪贴板历史没动。键盘下次出现时同步清掉它内存里的旧记录。"
                        }
                        .accessibilityIdentifier("candidateLearningClearConfirm")
                        Button("取消", role: .cancel) {}
                    } message: {
                        Text("选词次数、拼音选择、上下文和自造词全部清掉，候选回到默认排序。个人词库、生词本、常用短语、剪贴板历史不受影响。清掉找不回来。")
                    }
                    if !learningMessage.isEmpty {
                        Text(learningMessage)
                            .font(.footnote)
                            .accessibilityIdentifier("candidateLearningMessage")
                    }
                }
                Section("个人词库") {
                    Text("自己加的中文→英文，候选译词优先显示你的。加完切回键盘即生效。")
                        .font(.footnote)
                    NavigationLink {
                        PersonalGlossaryView()
                    } label: {
                        Text("管理个人词库（\(personal.count) 条）")
                    }
                    .accessibilityIdentifier("personalManageLink")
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
                Section("生词本") {
                    Text("打字时长按候选，在释义旁点☆收藏，中文+英文+音标存这里，共 \(wordbook.count) 条（已掌握 \(wordbookMasteredCount) 条），默认新收藏在最前，可切换排序。收藏后 1 天到期复习，认识依次隔 3、7、15 天，不认识回到 1 天；复习卡点「已掌握」就退出队列，长按列表条目可改回。想起来就翻，不推送、不打卡。")
                        .font(.footnote)
                    NavigationLink {
                        ReviewView()
                    } label: {
                        Text(wordbookDueCount > 0
                             ? "复习到期生词（\(wordbookDueCount) 个）"
                             : "复习生词（今天没有到期的）")
                    }
                    .accessibilityIdentifier("reviewEntryLink")
                    NavigationLink {
                        WordbookStatisticsView()
                    } label: {
                        Text("复习统计")
                    }
                    .accessibilityIdentifier("wordbookStatisticsLink")
                    TextField("搜中文或英文", text: $wordbookSearch)
                        .accessibilityIdentifier("wordbookSearchField")
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.search)
                    Picker("生词状态", selection: $wordbookFilter) {
                        ForEach(WordbookFilter.allCases) { filter in
                            Text(filter.rawValue).tag(filter)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("wordbookFilterPicker")
                    Picker("排序", selection: $wordbookSort) {
                        ForEach(WordbookSort.allCases) { sort in
                            Text(sort.rawValue).tag(sort)
                        }
                    }
                    .pickerStyle(.menu)
                    .accessibilityIdentifier("wordbookSortPicker")
                    Text("\(wordbookFiltered.count) / 共 \(wordbook.count) 条")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("wordbookFilterSummary")
                    if wordbookFiltered.isEmpty {
                        Text("这个分类下还没有生词")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("wordbookFilterEmpty")
                    }
                    ForEach(wordbookFiltered) { entry in
                        NavigationLink {
                            WordbookEntryDetailView(entry: entry)
                        } label: {
                            HStack {
                                Text(entry.chinese)
                                if entry.mastered {
                                    Text("已掌握")
                                        .font(.footnote)
                                        .foregroundStyle(.green)
                                        .accessibilityIdentifier("wordbookMasteredBadge_\(entry.chinese)")
                                } else if entry.isDue() {
                                    Text("到期")
                                        .font(.footnote)
                                        .foregroundStyle(.orange)
                                }
                                Spacer()
                                VStack(alignment: .trailing) {
                                    Text(entry.english)
                                    if !entry.ipa.isEmpty {
                                        Text(entry.ipa)
                                            .font(.footnote)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                        .accessibilityIdentifier("wordbookEntry_\(entry.chinese)_\(entry.english)")
                        .contextMenu {
                            Button(entry.mastered ? "取消掌握（重新排队复习）" : "标记已掌握") {
                                _ = QingjianEngine.shared.wordbookSetMastered(
                                    chinese: entry.chinese, english: entry.english,
                                    mastered: !entry.mastered)
                                refreshWordbook()
                            }
                            .accessibilityIdentifier("wordbookMasteredToggle_\(entry.chinese)")
                        }
                    }
                    .onDelete { offsets in
                        for i in offsets {
                            let e = wordbookFiltered[i]
                            QingjianEngine.shared.wordbookRemove(
                                chinese: e.chinese, english: e.english)
                        }
                        refreshWordbook()
                    }
                    if !wordbook.isEmpty {
                        Menu("导出生词本（.tsv 文件）") {
                            Button("TSV（带表头）") { prepareExport(.tsv) }
                                .accessibilityIdentifier("wordbookExportTSVButton")
                            Button("Anki 导入格式") { prepareExport(.anki) }
                                .accessibilityIdentifier("wordbookExportAnkiButton")
                        }
                        .accessibilityIdentifier("wordbookExportButton")
                    }
                    Button("从文件导入生词本") { showWordbookFileImport = true }
                        .accessibilityIdentifier("wordbookImportFileButton")
                    Button("粘贴导入生词本") { showWordbookPasteImport = true }
                        .accessibilityIdentifier("wordbookImportPasteButton")
                    Text("除青简 TSV / Anki 外，也支持带明确表头的通用 TSV / CSV 词表：中文和英文必填，音标、词性可选，列顺序任意；没表头整份拒绝。青简格式会保留收藏与复习信息；已有词只计数不覆盖，本机复习进度不会被冲掉。")
                        .font(.footnote)
                    if !wordbookImportMessage.isEmpty {
                        Text(wordbookImportMessage)
                            .font(.footnote)
                            .accessibilityIdentifier("wordbookImportMessage")
                    }
                }
                Section("数据来源") {
                    Text("译词例句来自 Tatoeba（tatoeba.org）中英句对，许可 CC BY 2.0 FR，经 ManyThings Anki 句对包取得后繁转简、与译词表匹配生成。例句为社区贡献，可能有错译。")
                        .font(.footnote)
                }
                Section("启用键盘") {
                    Text("设置 → 通用 → 键盘 → 键盘 → 添加新键盘 → 青简；再回到这里点输入框，点地球仪键可切换回其他键盘。剪贴板历史还要在同一页打开「允许完全访问」，不开也能正常打字。")
                        .font(.footnote)
                }
            }
            .navigationTitle("青简")
            .sheet(isPresented: Binding(
                get: { exportFileURL != nil },
                set: { if !$0 { exportFileURL = nil } }
            )) {
                if let exportFileURL {
                    ActivityShareView(items: [exportFileURL])
                        .presentationDetents([.medium, .large])
                }
            }
            .sheet(isPresented: $showWordbookPasteImport) {
                wordbookPasteImportSheet
            }
            .fileImporter(
                isPresented: $showWordbookFileImport,
                allowedContentTypes: [.plainText, .text]
            ) { result in
                switch result {
                case .success(let url):
                    let scoped = url.startAccessingSecurityScopedResource()
                    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    if let text = try? String(contentsOf: url, encoding: .utf8) {
                        importWordbookText(text)
                    } else {
                        wordbookImportMessage = "没读上这个文件（要 UTF-8 文本）。"
                    }
                case .failure:
                    wordbookImportMessage = "没选上文件。"
                }
            }
            .onAppear {
                let settings = KeyboardAppearance.load(
                    from: UserDefaults(suiteName: KeyboardAppearance.appGroup))
                keyboardTheme = settings.theme
                keyboardHeight = settings.height
                keyboardSpacing = settings.spacing
                keyboardLayout = settings.layout
                #if DEBUG
                // UI 测试种子：清空模拟器生词本并写入三条隔离记录（Release 不带）
                if ProcessInfo.processInfo.environment["QINGJIAN_SEED_REVIEW"] == "1",
                   !Self.didSeedReview {
                    Self.didSeedReview = true
                    QingjianEngine.shared.wordbookSeedReviewDemo()
                }
                if ProcessInfo.processInfo.environment["QINGJIAN_SEED_FORECAST"] == "1",
                   !Self.didSeedReview {
                    Self.didSeedReview = true
                    QingjianEngine.shared.wordbookSeedDueForecastDemo()
                }
                // UI 测试种子：从 App 进程内写系统剪贴板，验键盘扩展收录
                // （测试进程写 UIPasteboard 同步不进模拟器，Release 不带）
                if ProcessInfo.processInfo.environment["QINGJIAN_SEED_CLIPBOARD"] == "1" {
                    UIPasteboard.general.string = "剪贴板测试文本abc"
                }
                #endif
                #if DEBUG
                // UI 测试种子：往学习目录写几行学习记录，验条数统计与清零
                // （Release 不带；只写学习表文件，不动个人词库/生词本）
                if ProcessInfo.processInfo.environment["QINGJIAN_SEED_LEARNING"] == "1",
                   let dir = QingjianEngine.shared.learnDir {
                    let seed: [(String, String)] = [
                        ("user.tsv", "# 青简用户词频：词\t选择次数\n你好\t3\n开发\t5\n"),
                        ("user-choices.tsv", "nihao\t你好\t2\n"),
                        ("user-ngram.tsv", "<s>\t你好\t2\n"),
                        ("user-words.tsv", "青简\tqing jian\t100\n"),
                        // 其余表写空，条数对账不被模拟器里既存记录干扰
                        ("user-demoted.tsv", ""), ("user-typos.tsv", ""),
                        ("user-english.tsv", ""), ("user-code-words.tsv", ""),
                    ]
                    for (name, content) in seed {
                        try? content.write(
                            toFile: (dir as NSString).appendingPathComponent(name),
                            atomically: true, encoding: .utf8)
                    }
                }
                #endif
                learningEnabled = CandidateLearning.isEnabled
                learningStats = QingjianEngine.shared.candidateLearningStats()
                clipboardEnabled = ClipboardHistory.isEnabled
                clipboardCount = ClipboardHistory.count()
                phrases = PhraseLibrary.phrases()
                refreshPersonal()
                refreshWordbook()
                diagInfo = QingjianEngine.shared.diagnosticsText()
            }
            .onChange(of: keyboardTheme) { _, _ in saveKeyboardAppearance() }
            .onChange(of: keyboardHeight) { _, _ in saveKeyboardAppearance() }
            .onChange(of: keyboardSpacing) { _, _ in saveKeyboardAppearance() }
            .onChange(of: keyboardLayout) { _, _ in saveKeyboardAppearance() }
        }
    }

    private func saveKeyboardAppearance() {
        let settings = KeyboardAppearance.Settings(
            theme: keyboardTheme, height: keyboardHeight,
            spacing: keyboardSpacing, layout: keyboardLayout)
        keyboardAppearanceMessage = KeyboardAppearance.save(settings)
            ? "已保存，键盘下次出现时生效。"
            : "保存失败：App Group 共享容器不可用，键盘将使用默认外观。"
    }

    private func addPhrase() {
        if let reason = PhraseLibrary.add(newPhrase) {
            phraseMessage = reason
        } else {
            phraseMessage = "已添加：\(newPhrase.trimmingCharacters(in: .whitespacesAndNewlines))"
            newPhrase = ""
            phrases = PhraseLibrary.phrases()
        }
    }

    private func refreshPersonal() {
        personal = QingjianEngine.shared.personalEntries()
    }

    private func refreshWordbook() {
        wordbook = QingjianEngine.shared.wordbookEntries()
        dailyWord = QingjianEngine.shared.dailyWord()
    }

    private func prepareExport(_ format: QingjianEngine.WordbookExportFormat) {
        let name = format == .tsv ? "青简生词本.tsv" : "青简生词本-anki.tsv"
        if let url = QingjianEngine.shared.exportFileURL(
            fileName: name,
            text: QingjianEngine.shared.wordbookExportText(format: format)) {
            exportFileURL = url
        } else {
            wordbookImportMessage = "导出文件生成失败（临时目录不可写）。"
        }
    }

    private var wordbookPasteImportSheet: some View {
        NavigationStack {
            Form {
                Section("粘贴生词本 TSV") {
                    TextEditor(text: $wordbookPasteText)
                        .frame(minHeight: 160)
                        .accessibilityIdentifier("wordbookPasteImportField")
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Text("粘贴青简 TSV / Anki，或带明确表头的通用 TSV / CSV 全文。中文和英文必填，音标、词性可选，顺序任意；已有词只计数不覆盖，本机复习进度不会被冲掉。")
                        .font(.footnote)
                }
                Section {
                    Button("导入") {
                        importWordbookText(wordbookPasteText)
                        wordbookPasteText = ""
                        showWordbookPasteImport = false
                    }
                    .accessibilityIdentifier("wordbookPasteImportButton")
                }
            }
            .navigationTitle("粘贴导入生词本")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // 键盘盖住表单里的导入按钮时，工具栏这个始终可点
                ToolbarItem(placement: .confirmationAction) {
                    Button("导入") {
                        importWordbookText(wordbookPasteText)
                        wordbookPasteText = ""
                        showWordbookPasteImport = false
                    }
                    .accessibilityIdentifier("wordbookPasteImportToolbarButton")
                }
            }
        }
    }

    private func importWordbookText(_ text: String) {
        let r = QingjianEngine.shared.wordbookImport(text: text)
        wordbookImportMessage = "导入完成：新增 \(r.added) 条，已有/重复跳过 \(r.duplicates) 条，坏行 \(r.skipped) 行（共 \(r.totalLines) 行，表头/注释/空行 \(r.ignoredLines) 行）"
            + (r.rejectedReason.map { "。\($0)" } ?? "")
        refreshWordbook()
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

private struct WordbookEntryDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var entry: QingjianEngine.WordbookEntry

    init(entry: QingjianEngine.WordbookEntry) {
        _entry = State(initialValue: entry)
    }

    private var example: (english: String, chinese: String) {
        QingjianEngine.shared.wordbookExample(
            chinese: entry.chinese, english: entry.english)
    }

    private var stage: Int {
        min(max(entry.reviewStage, 0), QingjianEngine.reviewIntervalsDays.count - 1)
    }

    private var dueDescription: String {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let dueDay = calendar.startOfDay(for: entry.dueAt)
        let days = calendar.dateComponents([.day], from: today, to: dueDay).day ?? 0
        if days < 0 { return "已到期，逾期 \(-days) 天" }
        if days == 0 { return "今天到期" }
        if days == 1 { return "明天到期（1 天后）" }
        return "\(days) 天后到期"
    }

    var body: some View {
        Form {
            Section("词条") {
                Text(entry.chinese)
                    .font(.largeTitle.weight(.semibold))
                    .accessibilityIdentifier("wordbookDetailChinese")
                Text(entry.english)
                    .accessibilityIdentifier("wordbookDetailEnglish")
                if !entry.ipa.isEmpty {
                    Text(entry.ipa)
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("wordbookDetailIPA")
                }
                if !entry.pos.isEmpty {
                    Text(entry.pos)
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("wordbookDetailPOS")
                }
            }
            if !example.english.isEmpty || !example.chinese.isEmpty {
                Section("例句") {
                    if !example.english.isEmpty {
                        Text(example.english)
                            .accessibilityIdentifier("wordbookDetailExampleEnglish")
                    }
                    if !example.chinese.isEmpty {
                        Text(example.chinese)
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("wordbookDetailExampleChinese")
                    }
                }
            }
            Section("学习进度") {
                LabeledContent(
                    "收藏日期",
                    value: entry.savedAt.formatted(date: .abbreviated, time: .omitted))
                    .accessibilityIdentifier("wordbookDetailSavedAt")
                if entry.mastered {
                    Text("已掌握")
                        .accessibilityIdentifier("wordbookDetailStage")
                } else {
                    Text("第 \(stage + 1) 档，间隔 \(QingjianEngine.reviewIntervalsDays[stage]) 天")
                        .accessibilityIdentifier("wordbookDetailStage")
                    Text(
                        "\(entry.dueAt.formatted(date: .abbreviated, time: .omitted)) · " +
                        dueDescription)
                        .accessibilityIdentifier("wordbookDetailDue")
                }
            }
            Section("操作") {
                Button(entry.mastered ? "取消掌握" : "标记已掌握") {
                    guard let updated = QingjianEngine.shared.wordbookSetMastered(
                        chinese: entry.chinese, english: entry.english,
                        mastered: !entry.mastered) else { return }
                    entry = updated
                }
                .accessibilityIdentifier("wordbookDetailMasteredToggle")
                Button("重置复习进度") {
                    guard QingjianEngine.shared.wordbookResetReview(
                        chinese: entry.chinese, english: entry.english) else { return }
                    if let updated = QingjianEngine.shared.wordbookEntries().first(where: {
                        $0.chinese == entry.chinese
                            && $0.english.lowercased() == entry.english.lowercased()
                    }) {
                        entry = updated
                    }
                }
                .accessibilityIdentifier("wordbookDetailResetReview")
                Button("删除生词", role: .destructive) {
                    guard QingjianEngine.shared.wordbookRemove(
                        chinese: entry.chinese, english: entry.english) else { return }
                    dismiss()
                }
                .accessibilityIdentifier("wordbookDetailDelete")
            }
        }
        .navigationTitle("生词详情")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct KeyboardAppearancePreview: View {
    let settings: KeyboardAppearance.Settings
    @Environment(\.colorScheme) private var colorScheme

    private var palette: KeyboardAppearance.Palette {
        settings.theme.palette(systemStyle: colorScheme == .dark ? .dark : .light)
    }

    var body: some View {
        VStack(spacing: settings.spacing.points) {
            // 候选栏预览与键盘一致：双行常显（中文 + 蓝色英文，首选带音标）。
            HStack(spacing: 2) {
                previewCandidate("你好", "hello /həˈloʊ/", highlighted: true)
                previewCandidate("您好", "hello", highlighted: false)
                previewCandidate("你号", "", highlighted: false)
            }
            .padding(2)
            .frame(height: settings.candidateBarHeight)
            .background(Color(uiColor: palette.candidateBar))
            .clipShape(RoundedRectangle(cornerRadius: 8))

            ForEach(["qwertyuiop", "asdfghjkl", "zxcvbnm"], id: \.self) { row in
                HStack(spacing: settings.spacing.points) {
                    ForEach(Array(row), id: \.self) { character in
                        Text(String(character))
                            .font(.system(size: 16))
                            .frame(maxWidth: .infinity)
                            .frame(height: settings.height.points)
                            .background(Color(uiColor: palette.key))
                            .foregroundStyle(Color(uiColor: palette.text))
                            .clipShape(RoundedRectangle(cornerRadius: 5))
                            .shadow(color: Color(uiColor: palette.keyShadow), radius: 0, y: 1)
                    }
                }
                .padding(.horizontal,
                         row == "asdfghjkl" && settings.layout == .secondRowInset ? 18 : 0)
            }
            HStack(spacing: settings.spacing.points) {
                previewBottomKey("123", width: settings.layout.functionWidth)
                previewBottomKey("英", width: settings.layout.functionWidth)
                previewBottomKey("剪贴", width: settings.layout.functionWidth)
                previewBottomKey("短语", width: settings.layout.functionWidth)
                Text("空格")
                    .font(.caption)
                    .frame(maxWidth: .infinity)
                    .frame(height: settings.height.points)
                    .background(Color(uiColor: palette.key))
                    .foregroundStyle(Color(uiColor: palette.text))
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                            .shadow(color: Color(uiColor: palette.keyShadow), radius: 0, y: 1)
                previewBottomKey("换行", width: settings.layout.returnWidth)
            }
            Text("布局示意：系统是否提供地球仪切换键由设备决定；键盘会按系统状态显示或省略。")
                .font(.caption2)
                .foregroundStyle(Color(uiColor: palette.secondaryText))
        }
        .padding(6)
        .background(Color(uiColor: palette.background))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func previewCandidate(_ chinese: String, _ english: String, highlighted: Bool) -> some View {
        VStack(spacing: 0) {
            Text(chinese)
                .font(.system(size: 18))
                .foregroundStyle(Color(uiColor: palette.text))
            if !english.isEmpty {
                Text(english)
                    .font(.system(size: 12, weight: highlighted ? .semibold : .medium))
                    .foregroundStyle(Color(uiColor: palette.gloss))
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(highlighted ? Color(uiColor: palette.key) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    /// 底部功能键预览：宽度按布局取值等比缩放（列表比键盘窄，比例一致）。
    private func previewBottomKey(_ title: String, width: CGFloat) -> some View {
        Text(title)
            .font(.caption)
            .lineLimit(1)
            .frame(width: width * 0.85, height: settings.height.points)
            .background(Color(uiColor: palette.functionKey))
            .foregroundStyle(Color(uiColor: palette.text))
            .clipShape(RoundedRectangle(cornerRadius: 5))
                            .shadow(color: Color(uiColor: palette.keyShadow), radius: 0, y: 1)
    }
}

struct WordbookStatisticsView: View {
    @State private var entries: [QingjianEngine.WordbookEntry] = []
    @State private var now = Date()
    @State private var footprint = QingjianEngine.LearningFootprint()

    private var stats: QingjianEngine.WordbookStatistics {
        QingjianEngine.wordbookStatistics(entries, now: now)
    }

    private var forecast: [Int] {
        QingjianEngine.wordbookDueForecast(entries, now: now)
    }

    private var weeklyReport: ReviewWeeklyReport {
        ReviewWeeklyReport.make(entries: entries, footprint: footprint, now: now)
    }

    private var posDistribution: WordbookPOSDistribution {
        WordbookPOSDistribution(entries: entries)
    }

    private var collectMonthDistribution: WordbookCollectMonthDistribution {
        WordbookCollectMonthDistribution(entries: entries, now: now)
    }

    private var collectWeekdayDistribution: WordbookCollectWeekdayDistribution {
        WordbookCollectWeekdayDistribution(entries: entries, now: now)
    }

    private var collectTimeOfDayDistribution: WordbookCollectTimeOfDayDistribution {
        WordbookCollectTimeOfDayDistribution(entries: entries, now: now)
    }

    private var wordLengthDistribution: WordbookWordLengthDistribution {
        WordbookWordLengthDistribution(entries: entries)
    }

    private var initialLetterDistribution: WordbookInitialLetterDistribution {
        WordbookInitialLetterDistribution(entries: entries)
    }

    private var chineseGlossLengthDistribution: WordbookChineseGlossLengthDistribution {
        WordbookChineseGlossLengthDistribution(entries: entries)
    }

    private var englishPhraseCompositionDistribution: WordbookEnglishPhraseCompositionDistribution {
        WordbookEnglishPhraseCompositionDistribution(entries: entries)
    }

    private var englishVowelDistribution: WordbookEnglishVowelDistribution {
        WordbookEnglishVowelDistribution(entries: entries)
    }

    private var englishPunctuationDistribution: WordbookEnglishPunctuationDistribution {
        WordbookEnglishPunctuationDistribution(entries: entries)
    }

    private var englishCaseDistribution: WordbookEnglishCaseDistribution {
        WordbookEnglishCaseDistribution(entries: entries)
    }

    private var englishSyllableDistribution: WordbookEnglishSyllableDistribution {
        WordbookEnglishSyllableDistribution(entries: entries)
    }

    private var englishRepeatedLetterDistribution: WordbookEnglishRepeatedLetterDistribution {
        WordbookEnglishRepeatedLetterDistribution(entries: entries)
    }

    private var englishConsonantClusterDistribution: WordbookEnglishConsonantClusterDistribution {
        WordbookEnglishConsonantClusterDistribution(entries: entries)
    }

    private var englishDistinctLetterDistribution: WordbookEnglishDistinctLetterDistribution {
        WordbookEnglishDistinctLetterDistribution(entries: entries)
    }

    private var englishVowelRunDistribution: WordbookEnglishVowelRunDistribution {
        WordbookEnglishVowelRunDistribution(entries: entries)
    }

    private var englishDoubleLetterDistribution: WordbookEnglishDoubleLetterDistribution {
        WordbookEnglishDoubleLetterDistribution(entries: entries)
    }

    private var englishEndingDistribution: WordbookEnglishEndingDistribution {
        WordbookEnglishEndingDistribution(entries: entries)
    }

    private var englishBeginningDistribution: WordbookEnglishBeginningDistribution {
        WordbookEnglishBeginningDistribution(entries: entries)
    }

    private var englishFirstLastDistribution: WordbookEnglishFirstLastDistribution {
        WordbookEnglishFirstLastDistribution(entries: entries)
    }

    private var englishVowelCountDistribution: WordbookEnglishVowelCountDistribution {
        WordbookEnglishVowelCountDistribution(entries: entries)
    }

    private var englishConsonantCountDistribution: WordbookEnglishConsonantCountDistribution {
        WordbookEnglishConsonantCountDistribution(entries: entries)
    }

    private var englishAlternationDistribution: WordbookEnglishAlternationDistribution {
        WordbookEnglishAlternationDistribution(entries: entries)
    }

    private var englishLongestWordDistribution: WordbookEnglishLongestWordDistribution {
        WordbookEnglishLongestWordDistribution(entries: entries)
    }

    private var englishShortestWordDistribution: WordbookEnglishShortestWordDistribution {
        WordbookEnglishShortestWordDistribution(entries: entries)
    }

    private var englishAverageWordLengthDistribution: WordbookEnglishAverageWordLengthDistribution {
        WordbookEnglishAverageWordLengthDistribution(entries: entries)
    }

    private var englishWordLengthRangeDistribution: WordbookEnglishWordLengthRangeDistribution {
        WordbookEnglishWordLengthRangeDistribution(entries: entries)
    }

    private var englishMedianWordLengthDistribution: WordbookEnglishMedianWordLengthDistribution {
        WordbookEnglishMedianWordLengthDistribution(entries: entries)
    }

    private var englishModeWordLengthDistribution: WordbookEnglishModeWordLengthDistribution {
        WordbookEnglishModeWordLengthDistribution(entries: entries)
    }

    private var englishStdDevWordLengthDistribution: WordbookEnglishStdDevWordLengthDistribution {
        WordbookEnglishStdDevWordLengthDistribution(entries: entries)
    }

    private var englishIQRWordLengthDistribution: WordbookEnglishIQRWordLengthDistribution {
        WordbookEnglishIQRWordLengthDistribution(entries: entries)
    }

    private var englishSkewnessWordLengthDistribution: WordbookEnglishSkewnessWordLengthDistribution {
        WordbookEnglishSkewnessWordLengthDistribution(entries: entries)
    }

    private var englishKurtosisWordLengthDistribution: WordbookEnglishKurtosisWordLengthDistribution {
        WordbookEnglishKurtosisWordLengthDistribution(entries: entries)
    }

    private var englishInitialLetterDistribution: WordbookEnglishInitialLetterDistribution {
        WordbookEnglishInitialLetterDistribution(words: entries.map(\.english))
    }

    private var englishFinalLetterDistribution: WordbookEnglishFinalLetterDistribution {
        WordbookEnglishFinalLetterDistribution(words: entries.map(\.english))
    }

    private var englishVowelRatioDistribution: WordbookEnglishVowelRatioDistribution {
        WordbookEnglishVowelRatioDistribution(words: entries.map(\.english))
    }

    private var englishDistinctVowelDistribution: WordbookEnglishDistinctVowelDistribution {
        WordbookEnglishDistinctVowelDistribution(words: entries.map(\.english))
    }

    private var englishDistinctConsonantDistribution: WordbookEnglishDistinctConsonantDistribution {
        WordbookEnglishDistinctConsonantDistribution(words: entries.map(\.english))
    }

    private var englishLetterSpanDistribution: WordbookEnglishLetterSpanDistribution {
        WordbookEnglishLetterSpanDistribution(words: entries.map(\.english))
    }

    private var englishLetterRepeatPeakDistribution: WordbookEnglishLetterRepeatPeakDistribution {
        WordbookEnglishLetterRepeatPeakDistribution(words: entries.map(\.english))
    }

    private var englishAlphabeticalRunDistribution: WordbookEnglishAlphabeticalRunDistribution {
        WordbookEnglishAlphabeticalRunDistribution(words: entries.map(\.english))
    }

    private var englishAlphabeticalDescendingRunDistribution: WordbookEnglishAlphabeticalDescendingRunDistribution {
        WordbookEnglishAlphabeticalDescendingRunDistribution(words: entries.map(\.english))
    }

    private var englishFirstVowelPositionDistribution: WordbookEnglishFirstVowelPositionDistribution {
        WordbookEnglishFirstVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstConsonantPositionDistribution: WordbookEnglishFirstConsonantPositionDistribution {
        WordbookEnglishFirstConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastVowelPositionDistribution: WordbookEnglishLastVowelPositionDistribution {
        WordbookEnglishLastVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastConsonantPositionDistribution: WordbookEnglishLastConsonantPositionDistribution {
        WordbookEnglishLastConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstRepeatedLetterPositionDistribution: WordbookEnglishFirstRepeatedLetterPositionDistribution {
        WordbookEnglishFirstRepeatedLetterPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastRepeatedLetterPositionDistribution: WordbookEnglishLastRepeatedLetterPositionDistribution {
        WordbookEnglishLastRepeatedLetterPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstUniqueLetterPositionDistribution: WordbookEnglishFirstUniqueLetterPositionDistribution {
        WordbookEnglishFirstUniqueLetterPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastUniqueLetterPositionDistribution: WordbookEnglishLastUniqueLetterPositionDistribution {
        WordbookEnglishLastUniqueLetterPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstDoubleLetterPositionDistribution: WordbookEnglishFirstDoubleLetterPositionDistribution {
        WordbookEnglishFirstDoubleLetterPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastDoubleLetterPositionDistribution: WordbookEnglishLastDoubleLetterPositionDistribution {
        WordbookEnglishLastDoubleLetterPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstVowelRunPositionDistribution: WordbookEnglishFirstVowelRunPositionDistribution {
        WordbookEnglishFirstVowelRunPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastVowelRunPositionDistribution: WordbookEnglishLastVowelRunPositionDistribution {
        WordbookEnglishLastVowelRunPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstConsonantRunPositionDistribution: WordbookEnglishFirstConsonantRunPositionDistribution {
        WordbookEnglishFirstConsonantRunPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastConsonantRunPositionDistribution: WordbookEnglishLastConsonantRunPositionDistribution {
        WordbookEnglishLastConsonantRunPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstTripleConsonantPositionDistribution: WordbookEnglishFirstTripleConsonantPositionDistribution {
        WordbookEnglishFirstTripleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastTripleConsonantPositionDistribution: WordbookEnglishLastTripleConsonantPositionDistribution {
        WordbookEnglishLastTripleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstTripleVowelPositionDistribution: WordbookEnglishFirstTripleVowelPositionDistribution {
        WordbookEnglishFirstTripleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastTripleVowelPositionDistribution: WordbookEnglishLastTripleVowelPositionDistribution {
        WordbookEnglishLastTripleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuadrupleConsonantPositionDistribution: WordbookEnglishFirstQuadrupleConsonantPositionDistribution {
        WordbookEnglishFirstQuadrupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuadrupleConsonantPositionDistribution: WordbookEnglishLastQuadrupleConsonantPositionDistribution {
        WordbookEnglishLastQuadrupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuadrupleVowelPositionDistribution: WordbookEnglishFirstQuadrupleVowelPositionDistribution {
        WordbookEnglishFirstQuadrupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuadrupleVowelPositionDistribution: WordbookEnglishLastQuadrupleVowelPositionDistribution {
        WordbookEnglishLastQuadrupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuintupleConsonantPositionDistribution: WordbookEnglishFirstQuintupleConsonantPositionDistribution {
        WordbookEnglishFirstQuintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuintupleConsonantPositionDistribution: WordbookEnglishLastQuintupleConsonantPositionDistribution {
        WordbookEnglishLastQuintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuintupleVowelPositionDistribution: WordbookEnglishFirstQuintupleVowelPositionDistribution {
        WordbookEnglishFirstQuintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuintupleVowelPositionDistribution: WordbookEnglishLastQuintupleVowelPositionDistribution {
        WordbookEnglishLastQuintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSextupleConsonantPositionDistribution: WordbookEnglishFirstSextupleConsonantPositionDistribution {
        WordbookEnglishFirstSextupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSextupleConsonantPositionDistribution: WordbookEnglishLastSextupleConsonantPositionDistribution {
        WordbookEnglishLastSextupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSextupleVowelPositionDistribution: WordbookEnglishFirstSextupleVowelPositionDistribution {
        WordbookEnglishFirstSextupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSextupleVowelPositionDistribution: WordbookEnglishLastSextupleVowelPositionDistribution {
        WordbookEnglishLastSextupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSeptupleConsonantPositionDistribution: WordbookEnglishFirstSeptupleConsonantPositionDistribution {
        WordbookEnglishFirstSeptupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSeptupleConsonantPositionDistribution: WordbookEnglishLastSeptupleConsonantPositionDistribution {
        WordbookEnglishLastSeptupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSeptupleVowelPositionDistribution: WordbookEnglishFirstSeptupleVowelPositionDistribution {
        WordbookEnglishFirstSeptupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSeptupleVowelPositionDistribution: WordbookEnglishLastSeptupleVowelPositionDistribution {
        WordbookEnglishLastSeptupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstOctupleConsonantPositionDistribution: WordbookEnglishFirstOctupleConsonantPositionDistribution {
        WordbookEnglishFirstOctupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastOctupleConsonantPositionDistribution: WordbookEnglishLastOctupleConsonantPositionDistribution {
        WordbookEnglishLastOctupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstOctupleVowelPositionDistribution: WordbookEnglishFirstOctupleVowelPositionDistribution {
        WordbookEnglishFirstOctupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastOctupleVowelPositionDistribution: WordbookEnglishLastOctupleVowelPositionDistribution {
        WordbookEnglishLastOctupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstNonupleConsonantPositionDistribution: WordbookEnglishFirstNonupleConsonantPositionDistribution {
        WordbookEnglishFirstNonupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastNonupleConsonantPositionDistribution: WordbookEnglishLastNonupleConsonantPositionDistribution {
        WordbookEnglishLastNonupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstNonupleVowelPositionDistribution: WordbookEnglishFirstNonupleVowelPositionDistribution {
        WordbookEnglishFirstNonupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastNonupleVowelPositionDistribution: WordbookEnglishLastNonupleVowelPositionDistribution {
        WordbookEnglishLastNonupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstDecupleConsonantPositionDistribution: WordbookEnglishFirstDecupleConsonantPositionDistribution {
        WordbookEnglishFirstDecupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastDecupleConsonantPositionDistribution: WordbookEnglishLastDecupleConsonantPositionDistribution {
        WordbookEnglishLastDecupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstDecupleVowelPositionDistribution: WordbookEnglishFirstDecupleVowelPositionDistribution {
        WordbookEnglishFirstDecupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastDecupleVowelPositionDistribution: WordbookEnglishLastDecupleVowelPositionDistribution {
        WordbookEnglishLastDecupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstUndecupleConsonantPositionDistribution: WordbookEnglishFirstUndecupleConsonantPositionDistribution {
        WordbookEnglishFirstUndecupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastUndecupleConsonantPositionDistribution: WordbookEnglishLastUndecupleConsonantPositionDistribution {
        WordbookEnglishLastUndecupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstUndecupleVowelPositionDistribution: WordbookEnglishFirstUndecupleVowelPositionDistribution {
        WordbookEnglishFirstUndecupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastUndecupleVowelPositionDistribution: WordbookEnglishLastUndecupleVowelPositionDistribution {
        WordbookEnglishLastUndecupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstDuodecupleConsonantPositionDistribution: WordbookEnglishFirstDuodecupleConsonantPositionDistribution {
        WordbookEnglishFirstDuodecupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastDuodecupleConsonantPositionDistribution: WordbookEnglishLastDuodecupleConsonantPositionDistribution {
        WordbookEnglishLastDuodecupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstDuodecupleVowelPositionDistribution: WordbookEnglishFirstDuodecupleVowelPositionDistribution {
        WordbookEnglishFirstDuodecupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastDuodecupleVowelPositionDistribution: WordbookEnglishLastDuodecupleVowelPositionDistribution {
        WordbookEnglishLastDuodecupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstTredecupleConsonantPositionDistribution: WordbookEnglishFirstTredecupleConsonantPositionDistribution {
        WordbookEnglishFirstTredecupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastTredecupleConsonantPositionDistribution: WordbookEnglishLastTredecupleConsonantPositionDistribution {
        WordbookEnglishLastTredecupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstTredecupleVowelPositionDistribution: WordbookEnglishFirstTredecupleVowelPositionDistribution {
        WordbookEnglishFirstTredecupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastTredecupleVowelPositionDistribution: WordbookEnglishLastTredecupleVowelPositionDistribution {
        WordbookEnglishLastTredecupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuattuordecupleConsonantPositionDistribution: WordbookEnglishFirstQuattuordecupleConsonantPositionDistribution {
        WordbookEnglishFirstQuattuordecupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuattuordecupleConsonantPositionDistribution: WordbookEnglishLastQuattuordecupleConsonantPositionDistribution {
        WordbookEnglishLastQuattuordecupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuattuordecupleVowelPositionDistribution: WordbookEnglishFirstQuattuordecupleVowelPositionDistribution {
        WordbookEnglishFirstQuattuordecupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuattuordecupleVowelPositionDistribution: WordbookEnglishLastQuattuordecupleVowelPositionDistribution {
        WordbookEnglishLastQuattuordecupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuindecupleConsonantPositionDistribution: WordbookEnglishFirstQuindecupleConsonantPositionDistribution {
        WordbookEnglishFirstQuindecupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuindecupleConsonantPositionDistribution: WordbookEnglishLastQuindecupleConsonantPositionDistribution {
        WordbookEnglishLastQuindecupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuindecupleVowelPositionDistribution: WordbookEnglishFirstQuindecupleVowelPositionDistribution {
        WordbookEnglishFirstQuindecupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuindecupleVowelPositionDistribution: WordbookEnglishLastQuindecupleVowelPositionDistribution {
        WordbookEnglishLastQuindecupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSexdecupleConsonantPositionDistribution: WordbookEnglishFirstSexdecupleConsonantPositionDistribution {
        WordbookEnglishFirstSexdecupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSexdecupleConsonantPositionDistribution: WordbookEnglishLastSexdecupleConsonantPositionDistribution {
        WordbookEnglishLastSexdecupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSexdecupleVowelPositionDistribution: WordbookEnglishFirstSexdecupleVowelPositionDistribution {
        WordbookEnglishFirstSexdecupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSexdecupleVowelPositionDistribution: WordbookEnglishLastSexdecupleVowelPositionDistribution {
        WordbookEnglishLastSexdecupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSeptendecupleConsonantPositionDistribution: WordbookEnglishFirstSeptendecupleConsonantPositionDistribution {
        WordbookEnglishFirstSeptendecupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSeptendecupleConsonantPositionDistribution: WordbookEnglishLastSeptendecupleConsonantPositionDistribution {
        WordbookEnglishLastSeptendecupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSeptendecupleVowelPositionDistribution: WordbookEnglishFirstSeptendecupleVowelPositionDistribution {
        WordbookEnglishFirstSeptendecupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSeptendecupleVowelPositionDistribution: WordbookEnglishLastSeptendecupleVowelPositionDistribution {
        WordbookEnglishLastSeptendecupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstOctodecupleConsonantPositionDistribution: WordbookEnglishFirstOctodecupleConsonantPositionDistribution {
        WordbookEnglishFirstOctodecupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastOctodecupleConsonantPositionDistribution: WordbookEnglishLastOctodecupleConsonantPositionDistribution {
        WordbookEnglishLastOctodecupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstOctodecupleVowelPositionDistribution: WordbookEnglishFirstOctodecupleVowelPositionDistribution {
        WordbookEnglishFirstOctodecupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastOctodecupleVowelPositionDistribution: WordbookEnglishLastOctodecupleVowelPositionDistribution {
        WordbookEnglishLastOctodecupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstNovemdecupleConsonantPositionDistribution: WordbookEnglishFirstNovemdecupleConsonantPositionDistribution {
        WordbookEnglishFirstNovemdecupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastNovemdecupleConsonantPositionDistribution: WordbookEnglishLastNovemdecupleConsonantPositionDistribution {
        WordbookEnglishLastNovemdecupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstNovemdecupleVowelPositionDistribution: WordbookEnglishFirstNovemdecupleVowelPositionDistribution {
        WordbookEnglishFirstNovemdecupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastNovemdecupleVowelPositionDistribution: WordbookEnglishLastNovemdecupleVowelPositionDistribution {
        WordbookEnglishLastNovemdecupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstVigintupleConsonantPositionDistribution: WordbookEnglishFirstVigintupleConsonantPositionDistribution {
        WordbookEnglishFirstVigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastVigintupleConsonantPositionDistribution: WordbookEnglishLastVigintupleConsonantPositionDistribution {
        WordbookEnglishLastVigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstVigintupleVowelPositionDistribution: WordbookEnglishFirstVigintupleVowelPositionDistribution {
        WordbookEnglishFirstVigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastVigintupleVowelPositionDistribution: WordbookEnglishLastVigintupleVowelPositionDistribution {
        WordbookEnglishLastVigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstUnvigintupleConsonantPositionDistribution: WordbookEnglishFirstUnvigintupleConsonantPositionDistribution {
        WordbookEnglishFirstUnvigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastUnvigintupleConsonantPositionDistribution: WordbookEnglishLastUnvigintupleConsonantPositionDistribution {
        WordbookEnglishLastUnvigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstUnvigintupleVowelPositionDistribution: WordbookEnglishFirstUnvigintupleVowelPositionDistribution {
        WordbookEnglishFirstUnvigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastUnvigintupleVowelPositionDistribution: WordbookEnglishLastUnvigintupleVowelPositionDistribution {
        WordbookEnglishLastUnvigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstDuovigintupleConsonantPositionDistribution: WordbookEnglishFirstDuovigintupleConsonantPositionDistribution {
        WordbookEnglishFirstDuovigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastDuovigintupleConsonantPositionDistribution: WordbookEnglishLastDuovigintupleConsonantPositionDistribution {
        WordbookEnglishLastDuovigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstDuovigintupleVowelPositionDistribution: WordbookEnglishFirstDuovigintupleVowelPositionDistribution {
        WordbookEnglishFirstDuovigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastDuovigintupleVowelPositionDistribution: WordbookEnglishLastDuovigintupleVowelPositionDistribution {
        WordbookEnglishLastDuovigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstTrevigintupleConsonantPositionDistribution: WordbookEnglishFirstTrevigintupleConsonantPositionDistribution {
        WordbookEnglishFirstTrevigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastTrevigintupleConsonantPositionDistribution: WordbookEnglishLastTrevigintupleConsonantPositionDistribution {
        WordbookEnglishLastTrevigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstTrevigintupleVowelPositionDistribution: WordbookEnglishFirstTrevigintupleVowelPositionDistribution {
        WordbookEnglishFirstTrevigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastTrevigintupleVowelPositionDistribution: WordbookEnglishLastTrevigintupleVowelPositionDistribution {
        WordbookEnglishLastTrevigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuattuorvigintupleConsonantPositionDistribution: WordbookEnglishFirstQuattuorvigintupleConsonantPositionDistribution {
        WordbookEnglishFirstQuattuorvigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuattuorvigintupleConsonantPositionDistribution: WordbookEnglishLastQuattuorvigintupleConsonantPositionDistribution {
        WordbookEnglishLastQuattuorvigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuattuorvigintupleVowelPositionDistribution: WordbookEnglishFirstQuattuorvigintupleVowelPositionDistribution {
        WordbookEnglishFirstQuattuorvigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuattuorvigintupleVowelPositionDistribution: WordbookEnglishLastQuattuorvigintupleVowelPositionDistribution {
        WordbookEnglishLastQuattuorvigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuinvigintupleConsonantPositionDistribution: WordbookEnglishFirstQuinvigintupleConsonantPositionDistribution {
        WordbookEnglishFirstQuinvigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuinvigintupleConsonantPositionDistribution: WordbookEnglishLastQuinvigintupleConsonantPositionDistribution {
        WordbookEnglishLastQuinvigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuinvigintupleVowelPositionDistribution: WordbookEnglishFirstQuinvigintupleVowelPositionDistribution {
        WordbookEnglishFirstQuinvigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuinvigintupleVowelPositionDistribution: WordbookEnglishLastQuinvigintupleVowelPositionDistribution {
        WordbookEnglishLastQuinvigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSexvigintupleConsonantPositionDistribution: WordbookEnglishFirstSexvigintupleConsonantPositionDistribution {
        WordbookEnglishFirstSexvigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSexvigintupleConsonantPositionDistribution: WordbookEnglishLastSexvigintupleConsonantPositionDistribution {
        WordbookEnglishLastSexvigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSexvigintupleVowelPositionDistribution: WordbookEnglishFirstSexvigintupleVowelPositionDistribution {
        WordbookEnglishFirstSexvigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSexvigintupleVowelPositionDistribution: WordbookEnglishLastSexvigintupleVowelPositionDistribution {
        WordbookEnglishLastSexvigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSeptemvigintupleConsonantPositionDistribution: WordbookEnglishFirstSeptemvigintupleConsonantPositionDistribution {
        WordbookEnglishFirstSeptemvigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSeptemvigintupleConsonantPositionDistribution: WordbookEnglishLastSeptemvigintupleConsonantPositionDistribution {
        WordbookEnglishLastSeptemvigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSeptemvigintupleVowelPositionDistribution: WordbookEnglishFirstSeptemvigintupleVowelPositionDistribution {
        WordbookEnglishFirstSeptemvigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSeptemvigintupleVowelPositionDistribution: WordbookEnglishLastSeptemvigintupleVowelPositionDistribution {
        WordbookEnglishLastSeptemvigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstOctovigintupleConsonantPositionDistribution: WordbookEnglishFirstOctovigintupleConsonantPositionDistribution {
        WordbookEnglishFirstOctovigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastOctovigintupleConsonantPositionDistribution: WordbookEnglishLastOctovigintupleConsonantPositionDistribution {
        WordbookEnglishLastOctovigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstOctovigintupleVowelPositionDistribution: WordbookEnglishFirstOctovigintupleVowelPositionDistribution {
        WordbookEnglishFirstOctovigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastOctovigintupleVowelPositionDistribution: WordbookEnglishLastOctovigintupleVowelPositionDistribution {
        WordbookEnglishLastOctovigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstNovemvigintupleConsonantPositionDistribution: WordbookEnglishFirstNovemvigintupleConsonantPositionDistribution {
        WordbookEnglishFirstNovemvigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastNovemvigintupleConsonantPositionDistribution: WordbookEnglishLastNovemvigintupleConsonantPositionDistribution {
        WordbookEnglishLastNovemvigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstNovemvigintupleVowelPositionDistribution: WordbookEnglishFirstNovemvigintupleVowelPositionDistribution {
        WordbookEnglishFirstNovemvigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastNovemvigintupleVowelPositionDistribution: WordbookEnglishLastNovemvigintupleVowelPositionDistribution {
        WordbookEnglishLastNovemvigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstTrigintupleConsonantPositionDistribution: WordbookEnglishFirstTrigintupleConsonantPositionDistribution {
        WordbookEnglishFirstTrigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastTrigintupleConsonantPositionDistribution: WordbookEnglishLastTrigintupleConsonantPositionDistribution {
        WordbookEnglishLastTrigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstTrigintupleVowelPositionDistribution: WordbookEnglishFirstTrigintupleVowelPositionDistribution {
        WordbookEnglishFirstTrigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastTrigintupleVowelPositionDistribution: WordbookEnglishLastTrigintupleVowelPositionDistribution {
        WordbookEnglishLastTrigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstUntrigintupleConsonantPositionDistribution: WordbookEnglishFirstUntrigintupleConsonantPositionDistribution {
        WordbookEnglishFirstUntrigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastUntrigintupleConsonantPositionDistribution: WordbookEnglishLastUntrigintupleConsonantPositionDistribution {
        WordbookEnglishLastUntrigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstUntrigintupleVowelPositionDistribution: WordbookEnglishFirstUntrigintupleVowelPositionDistribution {
        WordbookEnglishFirstUntrigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastUntrigintupleVowelPositionDistribution: WordbookEnglishLastUntrigintupleVowelPositionDistribution {
        WordbookEnglishLastUntrigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstDuotrigintupleConsonantPositionDistribution: WordbookEnglishFirstDuotrigintupleConsonantPositionDistribution {
        WordbookEnglishFirstDuotrigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastDuotrigintupleConsonantPositionDistribution: WordbookEnglishLastDuotrigintupleConsonantPositionDistribution {
        WordbookEnglishLastDuotrigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstDuotrigintupleVowelPositionDistribution: WordbookEnglishFirstDuotrigintupleVowelPositionDistribution {
        WordbookEnglishFirstDuotrigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastDuotrigintupleVowelPositionDistribution: WordbookEnglishLastDuotrigintupleVowelPositionDistribution {
        WordbookEnglishLastDuotrigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstTritrigintupleConsonantPositionDistribution: WordbookEnglishFirstTritrigintupleConsonantPositionDistribution {
        WordbookEnglishFirstTritrigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastTritrigintupleConsonantPositionDistribution: WordbookEnglishLastTritrigintupleConsonantPositionDistribution {
        WordbookEnglishLastTritrigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstTritrigintupleVowelPositionDistribution: WordbookEnglishFirstTritrigintupleVowelPositionDistribution {
        WordbookEnglishFirstTritrigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastTritrigintupleVowelPositionDistribution: WordbookEnglishLastTritrigintupleVowelPositionDistribution {
        WordbookEnglishLastTritrigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuattuortrigintupleConsonantPositionDistribution: WordbookEnglishFirstQuattuortrigintupleConsonantPositionDistribution {
        WordbookEnglishFirstQuattuortrigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuattuortrigintupleConsonantPositionDistribution: WordbookEnglishLastQuattuortrigintupleConsonantPositionDistribution {
        WordbookEnglishLastQuattuortrigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuattuortrigintupleVowelPositionDistribution: WordbookEnglishFirstQuattuortrigintupleVowelPositionDistribution {
        WordbookEnglishFirstQuattuortrigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuattuortrigintupleVowelPositionDistribution: WordbookEnglishLastQuattuortrigintupleVowelPositionDistribution {
        WordbookEnglishLastQuattuortrigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuinquatrigintupleConsonantPositionDistribution: WordbookEnglishFirstQuinquatrigintupleConsonantPositionDistribution {
        WordbookEnglishFirstQuinquatrigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuinquatrigintupleConsonantPositionDistribution: WordbookEnglishLastQuinquatrigintupleConsonantPositionDistribution {
        WordbookEnglishLastQuinquatrigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuinquatrigintupleVowelPositionDistribution: WordbookEnglishFirstQuinquatrigintupleVowelPositionDistribution {
        WordbookEnglishFirstQuinquatrigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuinquatrigintupleVowelPositionDistribution: WordbookEnglishLastQuinquatrigintupleVowelPositionDistribution {
        WordbookEnglishLastQuinquatrigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSextrigintupleConsonantPositionDistribution: WordbookEnglishFirstSextrigintupleConsonantPositionDistribution {
        WordbookEnglishFirstSextrigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSextrigintupleConsonantPositionDistribution: WordbookEnglishLastSextrigintupleConsonantPositionDistribution {
        WordbookEnglishLastSextrigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSextrigintupleVowelPositionDistribution: WordbookEnglishFirstSextrigintupleVowelPositionDistribution {
        WordbookEnglishFirstSextrigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSextrigintupleVowelPositionDistribution: WordbookEnglishLastSextrigintupleVowelPositionDistribution {
        WordbookEnglishLastSextrigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSeptentrigintupleConsonantPositionDistribution: WordbookEnglishFirstSeptentrigintupleConsonantPositionDistribution {
        WordbookEnglishFirstSeptentrigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSeptentrigintupleConsonantPositionDistribution: WordbookEnglishLastSeptentrigintupleConsonantPositionDistribution {
        WordbookEnglishLastSeptentrigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSeptentrigintupleVowelPositionDistribution: WordbookEnglishFirstSeptentrigintupleVowelPositionDistribution {
        WordbookEnglishFirstSeptentrigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSeptentrigintupleVowelPositionDistribution: WordbookEnglishLastSeptentrigintupleVowelPositionDistribution {
        WordbookEnglishLastSeptentrigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstOctotrigintupleConsonantPositionDistribution: WordbookEnglishFirstOctotrigintupleConsonantPositionDistribution {
        WordbookEnglishFirstOctotrigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastOctotrigintupleConsonantPositionDistribution: WordbookEnglishLastOctotrigintupleConsonantPositionDistribution {
        WordbookEnglishLastOctotrigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstOctotrigintupleVowelPositionDistribution: WordbookEnglishFirstOctotrigintupleVowelPositionDistribution {
        WordbookEnglishFirstOctotrigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastOctotrigintupleVowelPositionDistribution: WordbookEnglishLastOctotrigintupleVowelPositionDistribution {
        WordbookEnglishLastOctotrigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstNovemtrigintupleConsonantPositionDistribution: WordbookEnglishFirstNovemtrigintupleConsonantPositionDistribution {
        WordbookEnglishFirstNovemtrigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastNovemtrigintupleConsonantPositionDistribution: WordbookEnglishLastNovemtrigintupleConsonantPositionDistribution {
        WordbookEnglishLastNovemtrigintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstNovemtrigintupleVowelPositionDistribution: WordbookEnglishFirstNovemtrigintupleVowelPositionDistribution {
        WordbookEnglishFirstNovemtrigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastNovemtrigintupleVowelPositionDistribution: WordbookEnglishLastNovemtrigintupleVowelPositionDistribution {
        WordbookEnglishLastNovemtrigintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuadragintupleConsonantPositionDistribution: WordbookEnglishFirstQuadragintupleConsonantPositionDistribution {
        WordbookEnglishFirstQuadragintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuadragintupleConsonantPositionDistribution: WordbookEnglishLastQuadragintupleConsonantPositionDistribution {
        WordbookEnglishLastQuadragintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuadragintupleVowelPositionDistribution: WordbookEnglishFirstQuadragintupleVowelPositionDistribution {
        WordbookEnglishFirstQuadragintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuadragintupleVowelPositionDistribution: WordbookEnglishLastQuadragintupleVowelPositionDistribution {
        WordbookEnglishLastQuadragintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstUnquadragintupleConsonantPositionDistribution: WordbookEnglishFirstUnquadragintupleConsonantPositionDistribution {
        WordbookEnglishFirstUnquadragintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastUnquadragintupleConsonantPositionDistribution: WordbookEnglishLastUnquadragintupleConsonantPositionDistribution {
        WordbookEnglishLastUnquadragintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstUnquadragintupleVowelPositionDistribution: WordbookEnglishFirstUnquadragintupleVowelPositionDistribution {
        WordbookEnglishFirstUnquadragintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastUnquadragintupleVowelPositionDistribution: WordbookEnglishLastUnquadragintupleVowelPositionDistribution {
        WordbookEnglishLastUnquadragintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstDuoquadragintupleConsonantPositionDistribution: WordbookEnglishFirstDuoquadragintupleConsonantPositionDistribution {
        WordbookEnglishFirstDuoquadragintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastDuoquadragintupleConsonantPositionDistribution: WordbookEnglishLastDuoquadragintupleConsonantPositionDistribution {
        WordbookEnglishLastDuoquadragintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstDuoquadragintupleVowelPositionDistribution: WordbookEnglishFirstDuoquadragintupleVowelPositionDistribution {
        WordbookEnglishFirstDuoquadragintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastDuoquadragintupleVowelPositionDistribution: WordbookEnglishLastDuoquadragintupleVowelPositionDistribution {
        WordbookEnglishLastDuoquadragintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstTriquadragintupleConsonantPositionDistribution: WordbookEnglishFirstTriquadragintupleConsonantPositionDistribution {
        WordbookEnglishFirstTriquadragintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastTriquadragintupleConsonantPositionDistribution: WordbookEnglishLastTriquadragintupleConsonantPositionDistribution {
        WordbookEnglishLastTriquadragintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstTriquadragintupleVowelPositionDistribution: WordbookEnglishFirstTriquadragintupleVowelPositionDistribution {
        WordbookEnglishFirstTriquadragintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastTriquadragintupleVowelPositionDistribution: WordbookEnglishLastTriquadragintupleVowelPositionDistribution {
        WordbookEnglishLastTriquadragintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuattuorquadragintupleConsonantPositionDistribution: WordbookEnglishFirstQuattuorquadragintupleConsonantPositionDistribution {
        WordbookEnglishFirstQuattuorquadragintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuattuorquadragintupleConsonantPositionDistribution: WordbookEnglishLastQuattuorquadragintupleConsonantPositionDistribution {
        WordbookEnglishLastQuattuorquadragintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuattuorquadragintupleVowelPositionDistribution: WordbookEnglishFirstQuattuorquadragintupleVowelPositionDistribution {
        WordbookEnglishFirstQuattuorquadragintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuattuorquadragintupleVowelPositionDistribution: WordbookEnglishLastQuattuorquadragintupleVowelPositionDistribution {
        WordbookEnglishLastQuattuorquadragintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuinquadragintupleConsonantPositionDistribution: WordbookEnglishFirstQuinquadragintupleConsonantPositionDistribution {
        WordbookEnglishFirstQuinquadragintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuinquadragintupleConsonantPositionDistribution: WordbookEnglishLastQuinquadragintupleConsonantPositionDistribution {
        WordbookEnglishLastQuinquadragintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuinquadragintupleVowelPositionDistribution: WordbookEnglishFirstQuinquadragintupleVowelPositionDistribution {
        WordbookEnglishFirstQuinquadragintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuinquadragintupleVowelPositionDistribution: WordbookEnglishLastQuinquadragintupleVowelPositionDistribution {
        WordbookEnglishLastQuinquadragintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSexquadragintupleConsonantPositionDistribution: WordbookEnglishFirstSexquadragintupleConsonantPositionDistribution {
        WordbookEnglishFirstSexquadragintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSexquadragintupleConsonantPositionDistribution: WordbookEnglishLastSexquadragintupleConsonantPositionDistribution {
        WordbookEnglishLastSexquadragintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSexquadragintupleVowelPositionDistribution: WordbookEnglishFirstSexquadragintupleVowelPositionDistribution {
        WordbookEnglishFirstSexquadragintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSexquadragintupleVowelPositionDistribution: WordbookEnglishLastSexquadragintupleVowelPositionDistribution {
        WordbookEnglishLastSexquadragintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSeptenquadragintupleConsonantPositionDistribution: WordbookEnglishFirstSeptenquadragintupleConsonantPositionDistribution {
        WordbookEnglishFirstSeptenquadragintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSeptenquadragintupleConsonantPositionDistribution: WordbookEnglishLastSeptenquadragintupleConsonantPositionDistribution {
        WordbookEnglishLastSeptenquadragintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSeptenquadragintupleVowelPositionDistribution: WordbookEnglishFirstSeptenquadragintupleVowelPositionDistribution {
        WordbookEnglishFirstSeptenquadragintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSeptenquadragintupleVowelPositionDistribution: WordbookEnglishLastSeptenquadragintupleVowelPositionDistribution {
        WordbookEnglishLastSeptenquadragintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstOctoquadragintupleConsonantPositionDistribution: WordbookEnglishFirstOctoquadragintupleConsonantPositionDistribution {
        WordbookEnglishFirstOctoquadragintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastOctoquadragintupleConsonantPositionDistribution: WordbookEnglishLastOctoquadragintupleConsonantPositionDistribution {
        WordbookEnglishLastOctoquadragintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstOctoquadragintupleVowelPositionDistribution: WordbookEnglishFirstOctoquadragintupleVowelPositionDistribution {
        WordbookEnglishFirstOctoquadragintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastOctoquadragintupleVowelPositionDistribution: WordbookEnglishLastOctoquadragintupleVowelPositionDistribution {
        WordbookEnglishLastOctoquadragintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstNovemquadragintupleConsonantPositionDistribution: WordbookEnglishFirstNovemquadragintupleConsonantPositionDistribution {
        WordbookEnglishFirstNovemquadragintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastNovemquadragintupleConsonantPositionDistribution: WordbookEnglishLastNovemquadragintupleConsonantPositionDistribution {
        WordbookEnglishLastNovemquadragintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstNovemquadragintupleVowelPositionDistribution: WordbookEnglishFirstNovemquadragintupleVowelPositionDistribution {
        WordbookEnglishFirstNovemquadragintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastNovemquadragintupleVowelPositionDistribution: WordbookEnglishLastNovemquadragintupleVowelPositionDistribution {
        WordbookEnglishLastNovemquadragintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuinquagintupleConsonantPositionDistribution: WordbookEnglishFirstQuinquagintupleConsonantPositionDistribution {
        WordbookEnglishFirstQuinquagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuinquagintupleConsonantPositionDistribution: WordbookEnglishLastQuinquagintupleConsonantPositionDistribution {
        WordbookEnglishLastQuinquagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuinquagintupleVowelPositionDistribution: WordbookEnglishFirstQuinquagintupleVowelPositionDistribution {
        WordbookEnglishFirstQuinquagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuinquagintupleVowelPositionDistribution: WordbookEnglishLastQuinquagintupleVowelPositionDistribution {
        WordbookEnglishLastQuinquagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstUnquinquagintupleConsonantPositionDistribution: WordbookEnglishFirstUnquinquagintupleConsonantPositionDistribution {
        WordbookEnglishFirstUnquinquagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstDuquinquagintupleConsonantPositionDistribution: WordbookEnglishFirstDuquinquagintupleConsonantPositionDistribution {
        WordbookEnglishFirstDuquinquagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstTriquinquagintupleConsonantPositionDistribution: WordbookEnglishFirstTriquinquagintupleConsonantPositionDistribution {
        WordbookEnglishFirstTriquinquagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuattuorquinquagintupleConsonantPositionDistribution: WordbookEnglishFirstQuattuorquinquagintupleConsonantPositionDistribution {
        WordbookEnglishFirstQuattuorquinquagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuinquinquagintupleConsonantPositionDistribution: WordbookEnglishFirstQuinquinquagintupleConsonantPositionDistribution {
        WordbookEnglishFirstQuinquinquagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSexquinquagintupleConsonantPositionDistribution: WordbookEnglishFirstSexquinquagintupleConsonantPositionDistribution {
        WordbookEnglishFirstSexquinquagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSeptenquinquagintupleConsonantPositionDistribution: WordbookEnglishFirstSeptenquinquagintupleConsonantPositionDistribution {
        WordbookEnglishFirstSeptenquinquagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstOctoquinquagintupleConsonantPositionDistribution: WordbookEnglishFirstOctoquinquagintupleConsonantPositionDistribution {
        WordbookEnglishFirstOctoquinquagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstNovemquinquagintupleConsonantPositionDistribution: WordbookEnglishFirstNovemquinquagintupleConsonantPositionDistribution {
        WordbookEnglishFirstNovemquinquagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSexagintupleConsonantPositionDistribution: WordbookEnglishFirstSexagintupleConsonantPositionDistribution {
        WordbookEnglishFirstSexagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstUnsexagintupleConsonantPositionDistribution: WordbookEnglishFirstUnsexagintupleConsonantPositionDistribution {
        WordbookEnglishFirstUnsexagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstDuosexagintupleConsonantPositionDistribution: WordbookEnglishFirstDuosexagintupleConsonantPositionDistribution {
        WordbookEnglishFirstDuosexagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstTresexagintupleConsonantPositionDistribution: WordbookEnglishFirstTresexagintupleConsonantPositionDistribution {
        WordbookEnglishFirstTresexagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuinsexagintupleConsonantPositionDistribution: WordbookEnglishFirstQuinsexagintupleConsonantPositionDistribution {
        WordbookEnglishFirstQuinsexagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSexsexagintupleConsonantPositionDistribution: WordbookEnglishFirstSexsexagintupleConsonantPositionDistribution {
        WordbookEnglishFirstSexsexagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstNovemsexagintupleConsonantPositionDistribution: WordbookEnglishFirstNovemsexagintupleConsonantPositionDistribution {
        WordbookEnglishFirstNovemsexagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSeptuagintupleConsonantPositionDistribution: WordbookEnglishFirstSeptuagintupleConsonantPositionDistribution {
        WordbookEnglishFirstSeptuagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstUnseptuagintupleConsonantPositionDistribution: WordbookEnglishFirstUnseptuagintupleConsonantPositionDistribution {
        WordbookEnglishFirstUnseptuagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstDuoseptuagintupleConsonantPositionDistribution: WordbookEnglishFirstDuoseptuagintupleConsonantPositionDistribution {
        WordbookEnglishFirstDuoseptuagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstTreseptuagintupleConsonantPositionDistribution: WordbookEnglishFirstTreseptuagintupleConsonantPositionDistribution {
        WordbookEnglishFirstTreseptuagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuattuorseptuagintupleConsonantPositionDistribution: WordbookEnglishFirstQuattuorseptuagintupleConsonantPositionDistribution {
        WordbookEnglishFirstQuattuorseptuagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuinquaseptuagintupleConsonantPositionDistribution: WordbookEnglishFirstQuinquaseptuagintupleConsonantPositionDistribution {
        WordbookEnglishFirstQuinquaseptuagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSexaseptuagintupleConsonantPositionDistribution: WordbookEnglishFirstSexaseptuagintupleConsonantPositionDistribution {
        WordbookEnglishFirstSexaseptuagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSeptenseptuagintupleConsonantPositionDistribution: WordbookEnglishFirstSeptenseptuagintupleConsonantPositionDistribution {
        WordbookEnglishFirstSeptenseptuagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstOctoseptuagintupleConsonantPositionDistribution: WordbookEnglishFirstOctoseptuagintupleConsonantPositionDistribution {
        WordbookEnglishFirstOctoseptuagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstNovemseptuagintupleConsonantPositionDistribution: WordbookEnglishFirstNovemseptuagintupleConsonantPositionDistribution {
        WordbookEnglishFirstNovemseptuagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstOctogintupleConsonantPositionDistribution: WordbookEnglishFirstOctogintupleConsonantPositionDistribution {
        WordbookEnglishFirstOctogintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstUnoctogintupleConsonantPositionDistribution: WordbookEnglishFirstUnoctogintupleConsonantPositionDistribution {
        WordbookEnglishFirstUnoctogintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstDuoctogintupleConsonantPositionDistribution: WordbookEnglishFirstDuoctogintupleConsonantPositionDistribution {
        WordbookEnglishFirstDuoctogintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstOctosexagintupleConsonantPositionDistribution: WordbookEnglishFirstOctosexagintupleConsonantPositionDistribution {
        WordbookEnglishFirstOctosexagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSeptensexagintupleConsonantPositionDistribution: WordbookEnglishFirstSeptensexagintupleConsonantPositionDistribution {
        WordbookEnglishFirstSeptensexagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSexsexagintupleVowelPositionDistribution: WordbookEnglishFirstSexsexagintupleVowelPositionDistribution {
        WordbookEnglishFirstSexsexagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSeptensexagintupleVowelPositionDistribution: WordbookEnglishFirstSeptensexagintupleVowelPositionDistribution {
        WordbookEnglishFirstSeptensexagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstOctosexagintupleVowelPositionDistribution: WordbookEnglishFirstOctosexagintupleVowelPositionDistribution {
        WordbookEnglishFirstOctosexagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstNovemsexagintupleVowelPositionDistribution: WordbookEnglishFirstNovemsexagintupleVowelPositionDistribution {
        WordbookEnglishFirstNovemsexagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSeptuagintupleVowelPositionDistribution: WordbookEnglishFirstSeptuagintupleVowelPositionDistribution {
        WordbookEnglishFirstSeptuagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstUnseptuagintupleVowelPositionDistribution: WordbookEnglishFirstUnseptuagintupleVowelPositionDistribution {
        WordbookEnglishFirstUnseptuagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstDuoseptuagintupleVowelPositionDistribution: WordbookEnglishFirstDuoseptuagintupleVowelPositionDistribution {
        WordbookEnglishFirstDuoseptuagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstTreseptuagintupleVowelPositionDistribution: WordbookEnglishFirstTreseptuagintupleVowelPositionDistribution {
        WordbookEnglishFirstTreseptuagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuattuorseptuagintupleVowelPositionDistribution: WordbookEnglishFirstQuattuorseptuagintupleVowelPositionDistribution {
        WordbookEnglishFirstQuattuorseptuagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuinquaseptuagintupleVowelPositionDistribution: WordbookEnglishFirstQuinquaseptuagintupleVowelPositionDistribution {
        WordbookEnglishFirstQuinquaseptuagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSexaseptuagintupleVowelPositionDistribution: WordbookEnglishFirstSexaseptuagintupleVowelPositionDistribution {
        WordbookEnglishFirstSexaseptuagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSeptenseptuagintupleVowelPositionDistribution: WordbookEnglishFirstSeptenseptuagintupleVowelPositionDistribution {
        WordbookEnglishFirstSeptenseptuagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstOctoseptuagintupleVowelPositionDistribution: WordbookEnglishFirstOctoseptuagintupleVowelPositionDistribution {
        WordbookEnglishFirstOctoseptuagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstNovemseptuagintupleVowelPositionDistribution: WordbookEnglishFirstNovemseptuagintupleVowelPositionDistribution {
        WordbookEnglishFirstNovemseptuagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstOctogintupleVowelPositionDistribution: WordbookEnglishFirstOctogintupleVowelPositionDistribution {
        WordbookEnglishFirstOctogintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstUnoctogintupleVowelPositionDistribution: WordbookEnglishFirstUnoctogintupleVowelPositionDistribution {
        WordbookEnglishFirstUnoctogintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstDuoctogintupleVowelPositionDistribution: WordbookEnglishFirstDuoctogintupleVowelPositionDistribution {
        WordbookEnglishFirstDuoctogintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuattuorsexagintupleConsonantPositionDistribution: WordbookEnglishFirstQuattuorsexagintupleConsonantPositionDistribution {
        WordbookEnglishFirstQuattuorsexagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSexagintupleVowelPositionDistribution: WordbookEnglishFirstSexagintupleVowelPositionDistribution {
        WordbookEnglishFirstSexagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstUnsexagintupleVowelPositionDistribution: WordbookEnglishFirstUnsexagintupleVowelPositionDistribution {
        WordbookEnglishFirstUnsexagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstDuosexagintupleVowelPositionDistribution: WordbookEnglishFirstDuosexagintupleVowelPositionDistribution {
        WordbookEnglishFirstDuosexagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstTresexagintupleVowelPositionDistribution: WordbookEnglishFirstTresexagintupleVowelPositionDistribution {
        WordbookEnglishFirstTresexagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuattuorsexagintupleVowelPositionDistribution: WordbookEnglishFirstQuattuorsexagintupleVowelPositionDistribution {
        WordbookEnglishFirstQuattuorsexagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuinsexagintupleVowelPositionDistribution: WordbookEnglishFirstQuinsexagintupleVowelPositionDistribution {
        WordbookEnglishFirstQuinsexagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSexagintupleConsonantPositionDistribution: WordbookEnglishLastSexagintupleConsonantPositionDistribution {
        WordbookEnglishLastSexagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastUnsexagintupleConsonantPositionDistribution: WordbookEnglishLastUnsexagintupleConsonantPositionDistribution {
        WordbookEnglishLastUnsexagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastDuosexagintupleConsonantPositionDistribution: WordbookEnglishLastDuosexagintupleConsonantPositionDistribution {
        WordbookEnglishLastDuosexagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastTresexagintupleConsonantPositionDistribution: WordbookEnglishLastTresexagintupleConsonantPositionDistribution {
        WordbookEnglishLastTresexagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuattuorsexagintupleConsonantPositionDistribution: WordbookEnglishLastQuattuorsexagintupleConsonantPositionDistribution {
        WordbookEnglishLastQuattuorsexagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuinsexagintupleConsonantPositionDistribution: WordbookEnglishLastQuinsexagintupleConsonantPositionDistribution {
        WordbookEnglishLastQuinsexagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSeptensexagintupleConsonantPositionDistribution: WordbookEnglishLastSeptensexagintupleConsonantPositionDistribution {
        WordbookEnglishLastSeptensexagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastOctosexagintupleConsonantPositionDistribution: WordbookEnglishLastOctosexagintupleConsonantPositionDistribution {
        WordbookEnglishLastOctosexagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastNovemsexagintupleConsonantPositionDistribution: WordbookEnglishLastNovemsexagintupleConsonantPositionDistribution {
        WordbookEnglishLastNovemsexagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSeptuagintupleConsonantPositionDistribution: WordbookEnglishLastSeptuagintupleConsonantPositionDistribution {
        WordbookEnglishLastSeptuagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastUnseptuagintupleConsonantPositionDistribution: WordbookEnglishLastUnseptuagintupleConsonantPositionDistribution {
        WordbookEnglishLastUnseptuagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastDuoseptuagintupleConsonantPositionDistribution: WordbookEnglishLastDuoseptuagintupleConsonantPositionDistribution {
        WordbookEnglishLastDuoseptuagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastTreseptuagintupleConsonantPositionDistribution: WordbookEnglishLastTreseptuagintupleConsonantPositionDistribution {
        WordbookEnglishLastTreseptuagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuattuorseptuagintupleConsonantPositionDistribution: WordbookEnglishLastQuattuorseptuagintupleConsonantPositionDistribution {
        WordbookEnglishLastQuattuorseptuagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuinquaseptuagintupleConsonantPositionDistribution: WordbookEnglishLastQuinquaseptuagintupleConsonantPositionDistribution {
        WordbookEnglishLastQuinquaseptuagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSexaseptuagintupleConsonantPositionDistribution: WordbookEnglishLastSexaseptuagintupleConsonantPositionDistribution {
        WordbookEnglishLastSexaseptuagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSeptenseptuagintupleConsonantPositionDistribution: WordbookEnglishLastSeptenseptuagintupleConsonantPositionDistribution {
        WordbookEnglishLastSeptenseptuagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastOctoseptuagintupleConsonantPositionDistribution: WordbookEnglishLastOctoseptuagintupleConsonantPositionDistribution {
        WordbookEnglishLastOctoseptuagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastNovemseptuagintupleConsonantPositionDistribution: WordbookEnglishLastNovemseptuagintupleConsonantPositionDistribution {
        WordbookEnglishLastNovemseptuagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastOctogintupleConsonantPositionDistribution: WordbookEnglishLastOctogintupleConsonantPositionDistribution {
        WordbookEnglishLastOctogintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastUnoctogintupleConsonantPositionDistribution: WordbookEnglishLastUnoctogintupleConsonantPositionDistribution {
        WordbookEnglishLastUnoctogintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastDuoctogintupleConsonantPositionDistribution: WordbookEnglishLastDuoctogintupleConsonantPositionDistribution {
        WordbookEnglishLastDuoctogintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSexsexagintupleConsonantPositionDistribution: WordbookEnglishLastSexsexagintupleConsonantPositionDistribution {
        WordbookEnglishLastSexsexagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastUnquinquagintupleConsonantPositionDistribution: WordbookEnglishLastUnquinquagintupleConsonantPositionDistribution {
        WordbookEnglishLastUnquinquagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastDuquinquagintupleConsonantPositionDistribution: WordbookEnglishLastDuquinquagintupleConsonantPositionDistribution {
        WordbookEnglishLastDuquinquagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastTriquinquagintupleConsonantPositionDistribution: WordbookEnglishLastTriquinquagintupleConsonantPositionDistribution {
        WordbookEnglishLastTriquinquagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }
    private var englishLastQuattuorquinquagintupleConsonantPositionDistribution: WordbookEnglishLastQuattuorquinquagintupleConsonantPositionDistribution {
        WordbookEnglishLastQuattuorquinquagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuinquinquagintupleConsonantPositionDistribution: WordbookEnglishLastQuinquinquagintupleConsonantPositionDistribution {
        WordbookEnglishLastQuinquinquagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSexquinquagintupleConsonantPositionDistribution: WordbookEnglishLastSexquinquagintupleConsonantPositionDistribution {
        WordbookEnglishLastSexquinquagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSeptenquinquagintupleConsonantPositionDistribution: WordbookEnglishLastSeptenquinquagintupleConsonantPositionDistribution {
        WordbookEnglishLastSeptenquinquagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastOctoquinquagintupleConsonantPositionDistribution: WordbookEnglishLastOctoquinquagintupleConsonantPositionDistribution {
        WordbookEnglishLastOctoquinquagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastNovemquinquagintupleConsonantPositionDistribution: WordbookEnglishLastNovemquinquagintupleConsonantPositionDistribution {
        WordbookEnglishLastNovemquinquagintupleConsonantPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstUnquinquagintupleVowelPositionDistribution: WordbookEnglishFirstUnquinquagintupleVowelPositionDistribution {
        WordbookEnglishFirstUnquinquagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstDuquinquagintupleVowelPositionDistribution: WordbookEnglishFirstDuquinquagintupleVowelPositionDistribution {
        WordbookEnglishFirstDuquinquagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstTriquinquagintupleVowelPositionDistribution: WordbookEnglishFirstTriquinquagintupleVowelPositionDistribution {
        WordbookEnglishFirstTriquinquagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuattuorquinquagintupleVowelPositionDistribution: WordbookEnglishFirstQuattuorquinquagintupleVowelPositionDistribution {
        WordbookEnglishFirstQuattuorquinquagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstQuinquinquagintupleVowelPositionDistribution: WordbookEnglishFirstQuinquinquagintupleVowelPositionDistribution {
        WordbookEnglishFirstQuinquinquagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSexquinquagintupleVowelPositionDistribution: WordbookEnglishFirstSexquinquagintupleVowelPositionDistribution {
        WordbookEnglishFirstSexquinquagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstSeptenquinquagintupleVowelPositionDistribution: WordbookEnglishFirstSeptenquinquagintupleVowelPositionDistribution {
        WordbookEnglishFirstSeptenquinquagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstOctoquinquagintupleVowelPositionDistribution: WordbookEnglishFirstOctoquinquagintupleVowelPositionDistribution {
        WordbookEnglishFirstOctoquinquagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishFirstNovemquinquagintupleVowelPositionDistribution: WordbookEnglishFirstNovemquinquagintupleVowelPositionDistribution {
        WordbookEnglishFirstNovemquinquagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastUnquinquagintupleVowelPositionDistribution: WordbookEnglishLastUnquinquagintupleVowelPositionDistribution {
        WordbookEnglishLastUnquinquagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastDuquinquagintupleVowelPositionDistribution: WordbookEnglishLastDuquinquagintupleVowelPositionDistribution {
        WordbookEnglishLastDuquinquagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastTriquinquagintupleVowelPositionDistribution: WordbookEnglishLastTriquinquagintupleVowelPositionDistribution {
        WordbookEnglishLastTriquinquagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuattuorquinquagintupleVowelPositionDistribution: WordbookEnglishLastQuattuorquinquagintupleVowelPositionDistribution {
        WordbookEnglishLastQuattuorquinquagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuinquinquagintupleVowelPositionDistribution: WordbookEnglishLastQuinquinquagintupleVowelPositionDistribution {
        WordbookEnglishLastQuinquinquagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSexquinquagintupleVowelPositionDistribution: WordbookEnglishLastSexquinquagintupleVowelPositionDistribution {
        WordbookEnglishLastSexquinquagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSeptenquinquagintupleVowelPositionDistribution: WordbookEnglishLastSeptenquinquagintupleVowelPositionDistribution {
        WordbookEnglishLastSeptenquinquagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastOctoquinquagintupleVowelPositionDistribution: WordbookEnglishLastOctoquinquagintupleVowelPositionDistribution {
        WordbookEnglishLastOctoquinquagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastNovemquinquagintupleVowelPositionDistribution: WordbookEnglishLastNovemquinquagintupleVowelPositionDistribution {
        WordbookEnglishLastNovemquinquagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSexagintupleVowelPositionDistribution: WordbookEnglishLastSexagintupleVowelPositionDistribution {
        WordbookEnglishLastSexagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastUnsexagintupleVowelPositionDistribution: WordbookEnglishLastUnsexagintupleVowelPositionDistribution {
        WordbookEnglishLastUnsexagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastDuosexagintupleVowelPositionDistribution: WordbookEnglishLastDuosexagintupleVowelPositionDistribution {
        WordbookEnglishLastDuosexagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastTresexagintupleVowelPositionDistribution: WordbookEnglishLastTresexagintupleVowelPositionDistribution {
        WordbookEnglishLastTresexagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuattuorsexagintupleVowelPositionDistribution: WordbookEnglishLastQuattuorsexagintupleVowelPositionDistribution {
        WordbookEnglishLastQuattuorsexagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuinsexagintupleVowelPositionDistribution: WordbookEnglishLastQuinsexagintupleVowelPositionDistribution {
        WordbookEnglishLastQuinsexagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSexsexagintupleVowelPositionDistribution: WordbookEnglishLastSexsexagintupleVowelPositionDistribution {
        WordbookEnglishLastSexsexagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSeptensexagintupleVowelPositionDistribution: WordbookEnglishLastSeptensexagintupleVowelPositionDistribution {
        WordbookEnglishLastSeptensexagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastOctosexagintupleVowelPositionDistribution: WordbookEnglishLastOctosexagintupleVowelPositionDistribution {
        WordbookEnglishLastOctosexagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastNovemsexagintupleVowelPositionDistribution: WordbookEnglishLastNovemsexagintupleVowelPositionDistribution {
        WordbookEnglishLastNovemsexagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSeptuagintupleVowelPositionDistribution: WordbookEnglishLastSeptuagintupleVowelPositionDistribution {
        WordbookEnglishLastSeptuagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastUnseptuagintupleVowelPositionDistribution: WordbookEnglishLastUnseptuagintupleVowelPositionDistribution {
        WordbookEnglishLastUnseptuagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastDuoseptuagintupleVowelPositionDistribution: WordbookEnglishLastDuoseptuagintupleVowelPositionDistribution {
        WordbookEnglishLastDuoseptuagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastTreseptuagintupleVowelPositionDistribution: WordbookEnglishLastTreseptuagintupleVowelPositionDistribution {
        WordbookEnglishLastTreseptuagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuattuorseptuagintupleVowelPositionDistribution: WordbookEnglishLastQuattuorseptuagintupleVowelPositionDistribution {
        WordbookEnglishLastQuattuorseptuagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastQuinquaseptuagintupleVowelPositionDistribution: WordbookEnglishLastQuinquaseptuagintupleVowelPositionDistribution {
        WordbookEnglishLastQuinquaseptuagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSexaseptuagintupleVowelPositionDistribution: WordbookEnglishLastSexaseptuagintupleVowelPositionDistribution {
        WordbookEnglishLastSexaseptuagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastSeptenseptuagintupleVowelPositionDistribution: WordbookEnglishLastSeptenseptuagintupleVowelPositionDistribution {
        WordbookEnglishLastSeptenseptuagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastOctoseptuagintupleVowelPositionDistribution: WordbookEnglishLastOctoseptuagintupleVowelPositionDistribution {
        WordbookEnglishLastOctoseptuagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastNovemseptuagintupleVowelPositionDistribution: WordbookEnglishLastNovemseptuagintupleVowelPositionDistribution {
        WordbookEnglishLastNovemseptuagintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastOctogintupleVowelPositionDistribution: WordbookEnglishLastOctogintupleVowelPositionDistribution {
        WordbookEnglishLastOctogintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var englishLastUnoctogintupleVowelPositionDistribution: WordbookEnglishLastUnoctogintupleVowelPositionDistribution {
        WordbookEnglishLastUnoctogintupleVowelPositionDistribution(words: entries.map(\.english))
    }

    private var stageDistribution: WordbookStageDistribution {
        WordbookStageDistribution(entries: entries)
    }

    @ViewBuilder
    private var englishLastUnvigintupleConsonantPositionSection: some View {
            Section("英文末个二十一连辅音位置分布") {
                ForEach(englishLastUnvigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastUnvigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastUnvigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastUnvigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastUnvigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻二十一辅音的起始字母位置分为倒数第 21 至第 24 位起二十一连辅音、倒数第 25 位及更靠前起二十一连辅音、无二十一连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstUnvigintupleVowelPositionSection: some View {
            Section("英文首个二十一连元音位置分布") {
                ForEach(englishFirstUnvigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstUnvigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstUnvigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstUnvigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstUnvigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻二十一元音的起始字母位置分为第 1 至第 4 位起二十一连元音、第 5 位及更靠后起二十一连元音、无二十一连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastUnvigintupleVowelPositionSection: some View {
            Section("英文末个二十一连元音位置分布") {
                ForEach(englishLastUnvigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastUnvigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastUnvigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastUnvigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastUnvigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻二十一元音的起始字母位置分为倒数第 21 至第 24 位起二十一连元音、倒数第 25 位及更靠前起二十一连元音、无二十一连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstDuovigintupleConsonantPositionSection: some View {
            Section("英文首个二十二连辅音位置分布") {
                ForEach(englishFirstDuovigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstDuovigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstDuovigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstDuovigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstDuovigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻二十二辅音的起始字母位置分为第 1 至第 4 位起二十二连辅音、第 5 位及更靠后起二十二连辅音、无二十二连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastDuovigintupleConsonantPositionSection: some View {
            Section("英文末个二十二连辅音位置分布") {
                ForEach(englishLastDuovigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastDuovigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastDuovigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastDuovigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastDuovigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻二十二辅音的起始字母位置分为倒数第 22 至第 25 位起二十二连辅音、倒数第 26 位及更靠前起二十二连辅音、无二十二连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstDuovigintupleVowelPositionSection: some View {
            Section("英文首个二十二连元音位置分布") {
                ForEach(englishFirstDuovigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstDuovigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstDuovigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstDuovigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstDuovigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻二十二元音的起始字母位置分为第 1 至第 4 位起二十二连元音、第 5 位及更靠后起二十二连元音、无二十二连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastDuovigintupleVowelPositionSection: some View {
            Section("英文末个二十二连元音位置分布") {
                ForEach(englishLastDuovigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastDuovigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastDuovigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastDuovigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastDuovigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻二十二元音的起始字母位置分为倒数第 22 至第 25 位起二十二连元音、倒数第 26 位及更靠前起二十二连元音、无二十二连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstTrevigintupleConsonantPositionSection: some View {
            Section("英文首个二十三连辅音位置分布") {
                ForEach(englishFirstTrevigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstTrevigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstTrevigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstTrevigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstTrevigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻二十三辅音的起始字母位置分为第 1 至第 4 位起二十三连辅音、第 5 位及更靠后起二十三连辅音、无二十三连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastTrevigintupleConsonantPositionSection: some View {
            Section("英文末个二十三连辅音位置分布") {
                ForEach(englishLastTrevigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastTrevigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastTrevigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastTrevigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastTrevigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻二十三辅音的起始字母位置分为倒数第 23 至第 26 位起二十三连辅音、倒数第 27 位及更靠前起二十三连辅音、无二十三连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstTrevigintupleVowelPositionSection: some View {
            Section("英文首个二十三连元音位置分布") {
                ForEach(englishFirstTrevigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstTrevigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstTrevigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstTrevigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstTrevigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻二十三元音的起始字母位置分为第 1 至第 4 位起二十三连元音、第 5 位及更靠后起二十三连元音、无二十三连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastTrevigintupleVowelPositionSection: some View {
            Section("英文末个二十三连元音位置分布") {
                ForEach(englishLastTrevigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastTrevigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastTrevigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastTrevigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastTrevigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻二十三元音的起始字母位置分为倒数第 23 至第 26 位起二十三连元音、倒数第 27 位及更靠前起二十三连元音、无二十三连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstQuattuorvigintupleConsonantPositionSection: some View {
            Section("英文首个二十四连辅音位置分布") {
                ForEach(englishFirstQuattuorvigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuattuorvigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuattuorvigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuattuorvigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuattuorvigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻二十四辅音的起始字母位置分为第 1 至第 4 位起二十四连辅音、第 5 位及更靠后起二十四连辅音、无二十四连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastQuattuorvigintupleConsonantPositionSection: some View {
            Section("英文末个二十四连辅音位置分布") {
                ForEach(englishLastQuattuorvigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuattuorvigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuattuorvigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuattuorvigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuattuorvigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻二十四辅音的起始字母位置分为倒数第 24 至第 27 位起二十四连辅音、倒数第 28 位及更靠前起二十四连辅音、无二十四连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstQuattuorvigintupleVowelPositionSection: some View {
            Section("英文首个二十四连元音位置分布") {
                ForEach(englishFirstQuattuorvigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuattuorvigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuattuorvigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuattuorvigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuattuorvigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻二十四元音的起始字母位置分为第 1 至第 4 位起二十四连元音、第 5 位及更靠后起二十四连元音、无二十四连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastQuattuorvigintupleVowelPositionSection: some View {
            Section("英文末个二十四连元音位置分布") {
                ForEach(englishLastQuattuorvigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuattuorvigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuattuorvigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuattuorvigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuattuorvigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻二十四元音的起始字母位置分为倒数第 24 至第 26 位起二十四连元音、倒数第 28 位及更靠前起二十四连元音、无二十四连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstQuinvigintupleConsonantPositionSection: some View {
            Section("英文首个二十五连辅音位置分布") {
                ForEach(englishFirstQuinvigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuinvigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuinvigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuinvigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuinvigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻二十五辅音的起始字母位置分为第 1 至第 4 位起二十五连辅音、第 5 位及更靠后起二十五连辅音、无二十五连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastQuinvigintupleConsonantPositionSection: some View {
            Section("英文末个二十五连辅音位置分布") {
                ForEach(englishLastQuinvigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuinvigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuinvigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuinvigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuinvigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻二十五辅音的起始字母位置分为倒数第 25 至第 28 位起二十五连辅音、倒数第 29 位及更靠前起二十五连辅音、无二十五连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstQuinvigintupleVowelPositionSection: some View {
            Section("英文首个二十五连元音位置分布") {
                ForEach(englishFirstQuinvigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuinvigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuinvigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuinvigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuinvigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻二十五元音的起始字母位置分为第 1 至第 4 位起二十五连元音、第 5 位及更靠后起二十五连元音、无二十五连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastQuinvigintupleVowelPositionSection: some View {
            Section("英文末个二十五连元音位置分布") {
                ForEach(englishLastQuinvigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuinvigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuinvigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuinvigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuinvigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻二十五元音的起始字母位置分为倒数第 25 至第 28 位起二十五连元音、倒数第 29 位及更靠前起二十五连元音、无二十五连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstSexvigintupleConsonantPositionSection: some View {
            Section("英文首个二十六连辅音位置分布") {
                ForEach(englishFirstSexvigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSexvigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSexvigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSexvigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSexvigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻二十六辅音的起始字母位置分为第 1 至第 4 位起二十六连辅音、第 5 位及更靠后起二十六连辅音、无二十六连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastSexvigintupleConsonantPositionSection: some View {
            Section("英文末个二十六连辅音位置分布") {
                ForEach(englishLastSexvigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastSexvigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastSexvigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastSexvigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastSexvigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻二十六辅音的起始字母位置分为倒数第 26 至倒数第 29 位起二十六连辅音、倒数第 30 位及更靠前起二十六连辅音、无二十六连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstSexvigintupleVowelPositionSection: some View {
            Section("英文首个二十六连元音位置分布") {
                ForEach(englishFirstSexvigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSexvigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSexvigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSexvigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSexvigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻二十六元音的起始字母位置分为第 1 至第 4 位起二十六连元音、第 5 位及更靠后起二十六连元音、无二十六连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastSexvigintupleVowelPositionSection: some View {
            Section("英文末个二十六连元音位置分布") {
                ForEach(englishLastSexvigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastSexvigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastSexvigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastSexvigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastSexvigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻二十六元音的起始字母位置分为倒数第 26 至第 29 位起二十六连元音、倒数第 30 位及更靠前起二十六连元音、无二十六连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstSeptemvigintupleConsonantPositionSection: some View {
            Section("英文首个二十七连辅音位置分布") {
                ForEach(englishFirstSeptemvigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSeptemvigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSeptemvigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSeptemvigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSeptemvigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻二十七辅音的起始字母位置分为第 1 至第 4 位起二十七连辅音、第 5 位及更靠后起二十七连辅音、无二十七连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastSeptemvigintupleConsonantPositionSection: some View {
            Section("英文末个二十七连辅音位置分布") {
                ForEach(englishLastSeptemvigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastSeptemvigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastSeptemvigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastSeptemvigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastSeptemvigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻二十七辅音的起始字母位置分为倒数第 27 至倒数第 30 位起二十七连辅音、倒数第 31 位及更靠前起二十七连辅音、无二十七连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstSeptemvigintupleVowelPositionSection: some View {
            Section("英文首个二十七连元音位置分布") {
                ForEach(englishFirstSeptemvigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSeptemvigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSeptemvigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSeptemvigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSeptemvigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻二十六元音的起始字母位置分为第 1 至第 4 位起二十七连元音、第 5 位及更靠后起二十七连元音、无二十七连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastSeptemvigintupleVowelPositionSection: some View {
            Section("英文末个二十七连元音位置分布") {
                ForEach(englishLastSeptemvigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastSeptemvigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastSeptemvigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastSeptemvigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastSeptemvigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻二十七元音的起始字母位置分为倒数第 27 至第 30 位起二十七连元音、倒数第 31 位及更靠前起二十七连元音、无二十七连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstOctovigintupleConsonantPositionSection: some View {
            Section("英文首个二十八连辅音位置分布") {
                ForEach(englishFirstOctovigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstOctovigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstOctovigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstOctovigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstOctovigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻二十八辅音的起始字母位置分为第 1 至第 4 位起二十八连辅音、第 5 位及更靠后起二十八连辅音、无二十八连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastOctovigintupleConsonantPositionSection: some View {
            Section("英文末个二十八连辅音位置分布") {
                ForEach(englishLastOctovigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastOctovigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastOctovigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastOctovigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastOctovigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻二十八辅音的起始字母位置分为倒数第 28 至倒数第 31 位起二十八连辅音、倒数第 32 位及更靠前起二十八连辅音、无二十八连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstOctovigintupleVowelPositionSection: some View {
            Section("英文首个二十八连元音位置分布") {
                ForEach(englishFirstOctovigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstOctovigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstOctovigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstOctovigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstOctovigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻二十八元音的起始字母位置分为第 1 至第 4 位起二十八连元音、第 5 位及更靠后起二十八连元音、无二十八连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastOctovigintupleVowelPositionSection: some View {
            Section("英文末个二十八连元音位置分布") {
                ForEach(englishLastOctovigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastOctovigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastOctovigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastOctovigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastOctovigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻二十八元音的起始字母位置分为倒数第 28 至第 31 位起二十八连元音、倒数第 32 位及更靠前起二十八连元音、无二十八连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishFirstNovemvigintupleConsonantPositionSection: some View {
            Section("英文首个二十九连辅音位置分布") {
                ForEach(englishFirstNovemvigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstNovemvigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstNovemvigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstNovemvigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstNovemvigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻二十九辅音的起始字母位置分为第 1 至第 4 位起二十九连辅音、第 5 位及更靠后起二十九连辅音、无二十九连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastNovemvigintupleConsonantPositionSection: some View {
            Section("英文末个二十九连辅音位置分布") {
                ForEach(englishLastNovemvigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastNovemvigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastNovemvigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastNovemvigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastNovemvigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻二十九辅音的起始字母位置分为倒数第 29 至倒数第 32 位起二十九连辅音、倒数第 33 位及更靠前起二十九连辅音、无二十九连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishFirstNovemvigintupleVowelPositionSection: some View {
            Section("英文首个二十九连元音位置分布") {
                ForEach(englishFirstNovemvigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstNovemvigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstNovemvigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstNovemvigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstNovemvigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻二十九元音的起始字母位置分为第 1 至第 4 位起二十九连元音、第 5 位及更靠后起二十九连元音、无二十九连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastNovemvigintupleVowelPositionSection: some View {
            Section("英文末个二十九连元音位置分布") {
                ForEach(englishLastNovemvigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastNovemvigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastNovemvigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastNovemvigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastNovemvigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻二十九元音的起始字母位置分为倒数第 29 至倒数第 32 位起二十九连元音、倒数第 33 位及更靠前起二十九连元音、无二十九连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }



    @ViewBuilder
    private var englishFirstTrigintupleConsonantPositionSection: some View {
            Section("英文首个三十连辅音位置分布") {
                ForEach(englishFirstTrigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstTrigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstTrigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstTrigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstTrigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻三十辅音的起始字母位置分为第 1 至第 4 位起三十连辅音、第 5 位及更靠后起三十连辅音、无三十连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastTrigintupleConsonantPositionSection: some View {
            Section("英文末个三十连辅音位置分布") {
                ForEach(englishLastTrigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastTrigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastTrigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastTrigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastTrigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻二十九辅音的起始字母位置分为倒数第 30 至倒数第 33 位起三十连辅音、倒数第 34 位及更靠前起三十连辅音、无三十连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }



    @ViewBuilder
    private var englishFirstTrigintupleVowelPositionSection: some View {
            Section("英文首个三十连元音位置分布") {
                ForEach(englishFirstTrigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstTrigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstTrigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstTrigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstTrigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻三十元音的起始字母位置分为第 1 至第 4 位起三十连元音、第 5 位及更靠后起三十连元音、无三十连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastTrigintupleVowelPositionSection: some View {
            Section("英文末个三十连元音位置分布") {
                ForEach(englishLastTrigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastTrigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastTrigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastTrigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastTrigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻三十元音的起始字母位置分为倒数第 30 至倒数第 33 位起三十连元音、倒数第 34 位及更靠前起三十连元音、无三十连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishFirstUntrigintupleConsonantPositionSection: some View {
            Section("英文首个三十一连辅音位置分布") {
                ForEach(englishFirstUntrigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstUntrigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstUntrigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstUntrigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstUntrigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻三十一辅音的起始字母位置分为第 1 至第 4 位起三十一连辅音、第 5 位及更靠后起三十一连辅音、无三十一连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastUntrigintupleConsonantPositionSection: some View {
            Section("英文末个三十一连辅音位置分布") {
                ForEach(englishLastUntrigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastUntrigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastUntrigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastUntrigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastUntrigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻三十一辅音的起始字母位置分为倒数第 31 至倒数第 34 位起三十一连辅音、倒数第 35 位及更靠前起三十一连辅音、无三十一连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstUntrigintupleVowelPositionSection: some View {
            Section("英文首个三十一连元音位置分布") {
                ForEach(englishFirstUntrigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstUntrigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstUntrigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstUntrigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstUntrigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻三十一元音的起始字母位置分为第 1 至第 4 位起三十一连元音、第 5 位及更靠后起三十一连元音、无三十一连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastUntrigintupleVowelPositionSection: some View {
            Section("英文末个三十一连元音位置分布") {
                ForEach(englishLastUntrigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastUntrigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastUntrigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastUntrigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastUntrigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻三十一元音的起始字母位置分为倒数第 31 至倒数第 34 位起三十一连元音、倒数第 35 位及更靠前起三十一连元音、无三十一连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishFirstDuotrigintupleConsonantPositionSection: some View {
            Section("英文首个三十二连辅音位置分布") {
                ForEach(englishFirstDuotrigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstDuotrigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstDuotrigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstDuotrigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstDuotrigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻三十二辅音的起始字母位置分为第 1 至第 4 位起三十二连辅音、第 5 位及更靠后起三十二连辅音、无三十二连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastDuotrigintupleConsonantPositionSection: some View {
            Section("英文末个三十二连辅音位置分布") {
                ForEach(englishLastDuotrigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastDuotrigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastDuotrigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastDuotrigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastDuotrigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻三十二辅音的起始字母位置分为倒数第 32 至倒数第 35 位起三十二连辅音、倒数第 36 位及更靠前起三十二连辅音、无三十二连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishFirstDuotrigintupleVowelPositionSection: some View {
            Section("英文首个三十二连元音位置分布") {
                ForEach(englishFirstDuotrigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstDuotrigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstDuotrigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstDuotrigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstDuotrigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻三十一元音的起始字母位置分为第 1 至第 4 位起三十二连元音、第 5 位及更靠后起三十二连元音、无三十二连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastDuotrigintupleVowelPositionSection: some View {
            Section("英文末个三十二连元音位置分布") {
                ForEach(englishLastDuotrigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastDuotrigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastDuotrigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastDuotrigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastDuotrigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻三十二元音的起始字母位置分为倒数第 32 至倒数第 35 位起三十二连元音、倒数第 36 位及更靠前起三十二连元音、无三十二连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }




    @ViewBuilder
    private var englishFirstTritrigintupleConsonantPositionSection: some View {
            Section("英文首个三十三连辅音位置分布") {
                ForEach(englishFirstTritrigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstTritrigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstTritrigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstTritrigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstTritrigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻三十三辅音的起始字母位置分为第 1 至第 4 位起三十三连辅音、第 5 位及更靠后起三十三连辅音、无三十三连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastTritrigintupleConsonantPositionSection: some View {
            Section("英文末个三十三连辅音位置分布") {
                ForEach(englishLastTritrigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastTritrigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastTritrigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastTritrigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastTritrigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻三十三辅音的起始字母位置分为倒数第 33 至倒数第 36 位起三十三连辅音、倒数第 37 位及更靠前起三十三连辅音、无三十三连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishFirstTritrigintupleVowelPositionSection: some View {
            Section("英文首个三十三连元音位置分布") {
                ForEach(englishFirstTritrigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstTritrigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstTritrigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstTritrigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstTritrigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻三十三元音的起始字母位置分为第 1 至第 4 位起三十三连元音、第 5 位及更靠后起三十三连元音、无三十三连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastTritrigintupleVowelPositionSection: some View {
            Section("英文末个三十三连元音位置分布") {
                ForEach(englishLastTritrigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastTritrigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastTritrigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastTritrigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastTritrigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻三十三元音的起始字母位置分为倒数第 33 至倒数第 36 位起三十三连元音、倒数第 37 位及更靠前起三十三连元音、无三十三连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstQuattuortrigintupleConsonantPositionSection: some View {
            Section("英文首个三十四连辅音位置分布") {
                ForEach(englishFirstQuattuortrigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuattuortrigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuattuortrigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuattuortrigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuattuortrigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻三十四辅音的起始字母位置分为第 1 至第 4 位起三十四连辅音、第 5 位及更靠后起三十四连辅音、无三十四连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastQuattuortrigintupleConsonantPositionSection: some View {
            Section("英文末个三十四连辅音位置分布") {
                ForEach(englishLastQuattuortrigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuattuortrigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuattuortrigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuattuortrigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuattuortrigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻三十四辅音的起始字母位置分为倒数第 34 至倒数第 37 位起三十四连辅音、倒数第 38 位及更靠前起三十四连辅音、无三十四连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstQuattuortrigintupleVowelPositionSection: some View {
            Section("英文首个三十四连元音位置分布") {
                ForEach(englishFirstQuattuortrigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuattuortrigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuattuortrigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuattuortrigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuattuortrigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻三十四元音的起始字母位置分为第 1 至第 4 位起三十四连元音、第 5 位及更靠后起三十四连元音、无三十四连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastQuattuortrigintupleVowelPositionSection: some View {
            Section("英文末个三十四连元音位置分布") {
                ForEach(englishLastQuattuortrigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuattuortrigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuattuortrigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuattuortrigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuattuortrigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻三十四元音的起始字母位置分为倒数第 34 至倒数第 37 位起三十四连元音、倒数第 38 位及更靠前起三十四连元音、无三十四连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstQuinquatrigintupleConsonantPositionSection: some View {
            Section("英文首个三十五连辅音位置分布") {
                ForEach(englishFirstQuinquatrigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuinquatrigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuinquatrigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuinquatrigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuinquatrigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻三十五辅音的起始字母位置分为第 1 至第 4 位起三十五连辅音、第 5 位及更靠后起三十五连辅音、无三十五连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastQuinquatrigintupleConsonantPositionSection: some View {
            Section("英文末个三十五连辅音位置分布") {
                ForEach(englishLastQuinquatrigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuinquatrigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuinquatrigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuinquatrigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuinquatrigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻三十五辅音的起始字母位置分为倒数第 35 至倒数第 38 位起三十五连辅音、倒数第 39 位及更靠前起三十五连辅音、无三十五连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstQuinquatrigintupleVowelPositionSection: some View {
            Section("英文首个三十五连元音位置分布") {
                ForEach(englishFirstQuinquatrigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuinquatrigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuinquatrigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuinquatrigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuinquatrigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻三十五元音的起始字母位置分为第 1 至第 4 位起三十五连元音、第 5 位及更靠后起三十五连元音、无三十五连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastQuinquatrigintupleVowelPositionSection: some View {
            Section("英文末个三十五连元音位置分布") {
                ForEach(englishLastQuinquatrigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuinquatrigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuinquatrigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuinquatrigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuinquatrigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻三十四元音的起始字母位置分为倒数第 35 至倒数第 38 位起三十五连元音、倒数第 39 位及更靠前起三十五连元音、无三十五连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstSextrigintupleConsonantPositionSection: some View {
            Section("英文首个三十六连辅音位置分布") {
                ForEach(englishFirstSextrigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSextrigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSextrigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSextrigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSextrigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻三十六辅音的起始字母位置分为第 1 至第 4 位起三十六连辅音、第 5 位及更靠后起三十六连辅音、无三十六连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastSextrigintupleConsonantPositionSection: some View {
            Section("英文末个三十六连辅音位置分布") {
                ForEach(englishLastSextrigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastSextrigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastSextrigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastSextrigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastSextrigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻三十六辅音的起始字母位置分为倒数第 36 至第 39 位起三十六连辅音、倒数第 40 位及更靠前起三十六连辅音、无三十六连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstSextrigintupleVowelPositionSection: some View {
            Section("英文首个三十六连元音位置分布") {
                ForEach(englishFirstSextrigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSextrigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSextrigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSextrigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSextrigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻三十六元音的起始字母位置分为第 1 至第 4 位起三十六连元音、第 5 位及更靠后起三十六连元音、无三十六连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastSextrigintupleVowelPositionSection: some View {
            Section("英文末个三十六连元音位置分布") {
                ForEach(englishLastSextrigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastSextrigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastSextrigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastSextrigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastSextrigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻三十六元音的起始字母位置分为倒数第 36 至第 39 位起三十六连元音、倒数第 40 位及更靠前起三十六连元音、无三十六连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstSeptentrigintupleConsonantPositionSection: some View {
            Section("英文首个三十七连辅音位置分布") {
                ForEach(englishFirstSeptentrigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSeptentrigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSeptentrigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSeptentrigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSeptentrigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻三十七辅音的起始字母位置分为第 1 至第 4 位起三十七连辅音、第 5 位及更靠后起三十七连辅音、无三十七连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastSeptentrigintupleConsonantPositionSection: some View {
            Section("英文末个三十七连辅音位置分布") {
                ForEach(englishLastSeptentrigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastSeptentrigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastSeptentrigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastSeptentrigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastSeptentrigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻三十七辅音的起始字母位置分为倒数第 36 至第 39 位起三十七连辅音、倒数第 41 位及更靠前起三十七连辅音、无三十七连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstSeptentrigintupleVowelPositionSection: some View {
            Section("英文首个三十七连元音位置分布") {
                ForEach(englishFirstSeptentrigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSeptentrigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSeptentrigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSeptentrigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSeptentrigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻三十七元音的起始字母位置分为第 1 至第 4 位起三十七连元音、第 5 位及更靠后起三十七连元音、无三十七连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastSeptentrigintupleVowelPositionSection: some View {
            Section("英文末个三十七连元音位置分布") {
                ForEach(englishLastSeptentrigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastSeptentrigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastSeptentrigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastSeptentrigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastSeptentrigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻三十七元音的起始字母位置分为倒数第 37 至第 40 位起三十七连元音、倒数第 41 位及更靠前起三十七连元音、无三十七连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishFirstOctotrigintupleConsonantPositionSection: some View {
            Section("英文首个三十八连辅音位置分布") {
                ForEach(englishFirstOctotrigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstOctotrigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstOctotrigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstOctotrigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstOctotrigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻三十八辅音的起始字母位置分为第 1 至第 4 位起三十八连辅音、第 5 位及更靠后起三十八连辅音、无三十八连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastOctotrigintupleConsonantPositionSection: some View {
            Section("英文末个三十八连辅音位置分布") {
                ForEach(englishLastOctotrigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastOctotrigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastOctotrigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastOctotrigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastOctotrigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻三十八辅音的起始字母位置分为倒数第 38 至第 41 位起三十八连辅音、倒数第 42 位及更靠前起三十八连辅音、无三十八连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishFirstOctotrigintupleVowelPositionSection: some View {
            Section("英文首个三十八连元音位置分布") {
                ForEach(englishFirstOctotrigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstOctotrigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstOctotrigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstOctotrigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstOctotrigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻三十八元音的起始字母位置分为第 1 至第 4 位起三十八连元音、第 5 位及更靠后起三十八连元音、无三十八连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastOctotrigintupleVowelPositionSection: some View {
            Section("英文末个三十八连元音位置分布") {
                ForEach(englishLastOctotrigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastOctotrigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastOctotrigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastOctotrigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastOctotrigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻三十八元音的起始字母位置分为倒数第 38 至第 41 位起三十八连元音、倒数第 42 位及更靠前起三十八连元音、无三十八连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishFirstNovemtrigintupleConsonantPositionSection: some View {
            Section("英文首个三十九连辅音位置分布") {
                ForEach(englishFirstNovemtrigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstNovemtrigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstNovemtrigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstNovemtrigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstNovemtrigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻三十九辅音的起始字母位置分为第 1 至第 4 位起三十九连辅音、第 5 位及更靠后起三十九连辅音、无三十九连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastNovemtrigintupleConsonantPositionSection: some View {
            Section("英文末个三十九连辅音位置分布") {
                ForEach(englishLastNovemtrigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastNovemtrigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastNovemtrigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastNovemtrigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastNovemtrigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻三十九辅音的起始字母位置分为倒数第 39 至第 42 位起三十九连辅音、倒数第 43 位及更靠前起三十九连辅音、无三十九连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishFirstNovemtrigintupleVowelPositionSection: some View {
            Section("英文首个三十九连元音位置分布") {
                ForEach(englishFirstNovemtrigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstNovemtrigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstNovemtrigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstNovemtrigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstNovemtrigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻三十九元音的起始字母位置分为第 1 至第 4 位起三十九连元音、第 5 位及更靠后起三十九连元音、无三十九连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastNovemtrigintupleVowelPositionSection: some View {
            Section("英文末个三十九连元音位置分布") {
                ForEach(englishLastNovemtrigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastNovemtrigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastNovemtrigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastNovemtrigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastNovemtrigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻三十九元音的起始字母位置分为倒数第 39 至第 42 位起三十九连元音、倒数第 43 位及更靠前起三十九连元音、无三十九连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishFirstQuadragintupleConsonantPositionSection: some View {
            Section("英文首个四十连辅音位置分布") {
                ForEach(englishFirstQuadragintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuadragintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuadragintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuadragintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuadragintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻四十辅音的起始字母位置分为第 1 至第 4 位起四十连辅音、第 5 位及更靠后起四十连辅音、无四十连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastQuadragintupleConsonantPositionSection: some View {
            Section("英文末个四十连辅音位置分布") {
                ForEach(englishLastQuadragintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuadragintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuadragintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuadragintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuadragintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻四十辅音的起始字母位置分为倒数第 40 至第 43 位起四十连辅音、倒数第 44 位及更靠前起四十连辅音、无四十连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishFirstQuadragintupleVowelPositionSection: some View {
            Section("英文首个四十连元音位置分布") {
                ForEach(englishFirstQuadragintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuadragintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuadragintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuadragintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuadragintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻四十元音的起始字母位置分为第 1 至第 4 位起四十连元音、第 5 位及更靠后起四十连元音、无四十连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastQuadragintupleVowelPositionSection: some View {
            Section("英文末个四十连元音位置分布") {
                ForEach(englishLastQuadragintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuadragintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuadragintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuadragintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuadragintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻四十元音的起始字母位置分为倒数第 40 至第 43 位起四十连元音、倒数第 44 位及更靠前起四十连元音、无四十连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishFirstUnquadragintupleConsonantPositionSection: some View {
            Section("英文首个四十一连辅音位置分布") {
                ForEach(englishFirstUnquadragintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstUnquadragintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstUnquadragintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstUnquadragintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstUnquadragintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻四十一辅音的起始字母位置分为第 1 至第 4 位起四十一连辅音、第 5 位及更靠后起四十一连辅音、无四十一连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastUnquadragintupleConsonantPositionSection: some View {
            Section("英文末个四十一连辅音位置分布") {
                ForEach(englishLastUnquadragintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastUnquadragintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastUnquadragintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastUnquadragintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastUnquadragintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻四十一辅音的起始字母位置分为倒数第 41 至第 44 位起四十一连辅音、倒数第 45 位及更靠前起四十一连辅音、无四十一连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishFirstUnquadragintupleVowelPositionSection: some View {
            Section("英文首个四十一连元音位置分布") {
                ForEach(englishFirstUnquadragintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstUnquadragintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstUnquadragintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstUnquadragintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstUnquadragintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻四十一元音的起始字母位置分为第 1 至第 4 位起四十一连元音、第 5 位及更靠后起四十一连元音、无四十一连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastUnquadragintupleVowelPositionSection: some View {
            Section("英文末个四十一连元音位置分布") {
                ForEach(englishLastUnquadragintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastUnquadragintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastUnquadragintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastUnquadragintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastUnquadragintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻四十一元音的起始字母位置分为倒数第 41 至第 44 位起四十一连元音、倒数第 45 位及更靠前起四十一连元音、无四十一连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishFirstDuoquadragintupleConsonantPositionSection: some View {
            Section("英文首个四十二连辅音位置分布") {
                ForEach(englishFirstDuoquadragintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstDuoquadragintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstDuoquadragintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstDuoquadragintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstDuoquadragintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻四十二辅音的起始字母位置分为第 1 至第 4 位起四十二连辅音、第 5 位及更靠后起四十二连辅音、无四十二连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastDuoquadragintupleConsonantPositionSection: some View {
            Section("英文末个四十二连辅音位置分布") {
                ForEach(englishLastDuoquadragintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastDuoquadragintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastDuoquadragintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastDuoquadragintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastDuoquadragintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻四十二辅音的起始字母位置分为倒数第 42 至第 45 位起四十二连辅音、倒数第 46 位及更靠前起四十二连辅音、无四十二连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishFirstDuoquadragintupleVowelPositionSection: some View {
            Section("英文首个四十二连元音位置分布") {
                ForEach(englishFirstDuoquadragintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstDuoquadragintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstDuoquadragintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstDuoquadragintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstDuoquadragintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻四十二元音的起始字母位置分为第 1 至第 4 位起四十二连元音、第 5 位及更靠后起四十二连元音、无四十二连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastDuoquadragintupleVowelPositionSection: some View {
            Section("英文末个四十二连元音位置分布") {
                ForEach(englishLastDuoquadragintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastDuoquadragintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastDuoquadragintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastDuoquadragintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastDuoquadragintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻四十二元音的起始字母位置分为倒数第 42 至第 45 位起四十二连元音、倒数第 46 位及更靠前起四十二连元音、无四十二连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishFirstTriquadragintupleConsonantPositionSection: some View {
            Section("英文首个四十三连辅音位置分布") {
                ForEach(englishFirstTriquadragintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstTriquadragintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstTriquadragintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstTriquadragintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstTriquadragintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻四十三辅音的起始字母位置分为第 1 至第 4 位起四十三连辅音、第 5 位及更靠后起四十三连辅音、无四十三连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastTriquadragintupleConsonantPositionSection: some View {
            Section("英文末个四十三连辅音位置分布") {
                ForEach(englishLastTriquadragintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastTriquadragintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastTriquadragintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastTriquadragintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastTriquadragintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻四十三辅音的起始字母位置分为倒数第 43 至第 46 位起四十三连辅音、倒数第 47 位及更靠前起四十三连辅音、无四十三连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishFirstTriquadragintupleVowelPositionSection: some View {
            Section("英文首个四十三连元音位置分布") {
                ForEach(englishFirstTriquadragintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstTriquadragintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstTriquadragintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstTriquadragintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstTriquadragintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻四十三元音的起始字母位置分为第 1 至第 4 位起四十三连元音、第 5 位及更靠后起四十三连元音、无四十三连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastTriquadragintupleVowelPositionDistributionSection: some View {
            Section("英文末个四十三连元音位置分布") {
                ForEach(englishLastTriquadragintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastTriquadragintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastTriquadragintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastTriquadragintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastTriquadragintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻四十三元音的起始字母位置分为倒数第 43 至第 46 位起四十三连元音、倒数第 47 位及更靠前起四十三连元音、无四十三连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishFirstQuattuorquadragintupleConsonantPositionDistributionSection: some View {
            Section("英文首个四十四连辅音位置分布") {
                ForEach(englishFirstQuattuorquadragintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuattuorquadragintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuattuorquadragintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuattuorquadragintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuattuorquadragintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻四十四辅音的起始字母位置分为第 1 至第 4 位起四十四连辅音、第 5 位及更靠后起四十四连辅音、无四十四连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastQuattuorquadragintupleConsonantPositionDistributionSection: some View {
            Section("英文末个四十四连辅音位置分布") {
                ForEach(englishLastQuattuorquadragintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuattuorquadragintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuattuorquadragintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuattuorquadragintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuattuorquadragintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻四十四辅音的起始字母位置分为倒数第 44 至第 47 位起四十四连辅音、倒数第 48 位及更靠前起四十四连辅音、无四十四连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishFirstQuattuorquadragintupleVowelPositionDistributionSection: some View {
            Section("英文首个四十四连元音位置分布") {
                ForEach(englishFirstQuattuorquadragintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuattuorquadragintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuattuorquadragintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuattuorquadragintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuattuorquadragintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻四十四元音的起始字母位置分为第 1 至第 4 位起四十四连元音、第 5 位及更靠后起四十四连元音、无四十四连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishLastQuattuorquadragintupleVowelPositionDistributionSection: some View {
            Section("英文末个四十四连元音位置分布") {
                ForEach(englishLastQuattuorquadragintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuattuorquadragintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuattuorquadragintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuattuorquadragintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuattuorquadragintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻四十四元音的起始字母位置分为倒数第 44 至第 47 位起四十四连元音、倒数第 48 位及更靠前起四十四连元音、无四十四连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }


    @ViewBuilder
    private var englishFirstQuinquadragintupleConsonantPositionDistributionSection: some View {
            Section("英文首个四十五连辅音位置分布") {
                ForEach(englishFirstQuinquadragintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuinquadragintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuinquadragintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuinquadragintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuinquadragintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻四十五辅音的起始字母位置分为第 1 至第 4 位起四十五连辅音、第 5 位及更靠后起四十五连辅音、无四十五连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastQuinquadragintupleConsonantPositionDistributionSection: some View {
            Section("英文末个四十五连辅音位置分布") {
                ForEach(englishLastQuinquadragintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuinquadragintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuinquadragintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuinquadragintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuinquadragintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻四十五辅音的起始字母位置分为倒数第 45 至第 48 位起四十五连辅音、倒数第 49 位及更靠前起四十五连辅音、无四十五连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstQuinquadragintupleVowelPositionDistributionSection: some View {
            Section("英文首个四十五连元音位置分布") {
                ForEach(englishFirstQuinquadragintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuinquadragintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuinquadragintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuinquadragintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuinquadragintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻四十五元音的起始字母位置分为第 1 至第 4 位起四十五连元音、第 5 位及更靠后起四十五连元音、无四十五连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastQuinquadragintupleVowelPositionDistributionSection: some View {
            Section("英文末个四十五连元音位置分布") {
                ForEach(englishLastQuinquadragintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuinquadragintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuinquadragintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuinquadragintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuinquadragintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻四十五元音的起始字母位置分为倒数第 45 至第 48 位起四十五连元音、倒数第 49 位及更靠前起四十五连元音、无四十五连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstSexquadragintupleConsonantPositionDistributionSection: some View {
            Section("英文首个四十六连辅音位置分布") {
                ForEach(englishFirstSexquadragintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSexquadragintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSexquadragintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSexquadragintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSexquadragintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻四十六辅音的起始字母位置分为第 1 至第 4 位起四十六连辅音、第 5 位及更靠后起四十六连辅音、无四十六连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastSexquadragintupleConsonantPositionDistributionSection: some View {
            Section("英文末个四十六连辅音位置分布") {
                ForEach(englishLastSexquadragintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastSexquadragintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastSexquadragintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastSexquadragintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastSexquadragintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻四十六辅音的起始字母位置分为倒数第 46 至第 48 位起四十六连辅音、倒数第 50 位及更靠前起四十六连辅音、无四十六连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstSexquadragintupleVowelPositionDistributionSection: some View {
            Section("英文首个四十六连元音位置分布") {
                ForEach(englishFirstSexquadragintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSexquadragintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSexquadragintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSexquadragintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSexquadragintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻四十六元音的起始字母位置分为第 1 至第 4 位起四十六连元音、第 5 位及更靠后起四十六连元音、无四十六连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastSexquadragintupleVowelPositionDistributionSection: some View {
            Section("英文末个四十六连元音位置分布") {
                ForEach(englishLastSexquadragintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastSexquadragintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastSexquadragintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastSexquadragintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastSexquadragintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻四十六元音的起始字母位置分为倒数第 46 至第 48 位起四十六连元音、倒数第 50 位及更靠前起四十六连元音、无四十六连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstSeptenquadragintupleConsonantPositionDistributionSection: some View {
            Section("英文首个四十七连辅音位置分布") {
                ForEach(englishFirstSeptenquadragintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSeptenquadragintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSeptenquadragintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSeptenquadragintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSeptenquadragintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻四十七辅音的起始字母位置分为第 1 至第 4 位起四十七连辅音、第 5 位及更靠后起四十七连辅音、无四十七连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastSeptenquadragintupleConsonantPositionDistributionSection: some View {
            Section("英文末个四十七连辅音位置分布") {
                ForEach(englishLastSeptenquadragintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastSeptenquadragintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastSeptenquadragintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastSeptenquadragintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastSeptenquadragintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻四十七辅音的起始字母位置分为倒数第 47 至第 49 位起四十七连辅音、倒数第 51 位及更靠前起四十七连辅音、无四十七连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstSeptenquadragintupleVowelPositionDistributionSection: some View {
            Section("英文首个四十七连元音位置分布") {
                ForEach(englishFirstSeptenquadragintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSeptenquadragintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSeptenquadragintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSeptenquadragintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSeptenquadragintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻四十七元音的起始字母位置分为第 1 至第 4 位起四十七连元音、第 5 位及更靠后起四十七连元音、无四十七连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastSeptenquadragintupleVowelPositionDistributionSection: some View {
            Section("英文末个四十七连元音位置分布") {
                ForEach(englishLastSeptenquadragintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastSeptenquadragintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastSeptenquadragintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastSeptenquadragintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastSeptenquadragintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻四十七元音的起始字母位置分为倒数第 47 至第 49 位起四十七连元音、倒数第 51 位及更靠前起四十七连元音、无四十七连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstOctoquadragintupleConsonantPositionDistributionSection: some View {
            Section("英文首个四十八连辅音位置分布") {
                ForEach(englishFirstOctoquadragintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstOctoquadragintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstOctoquadragintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstOctoquadragintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstOctoquadragintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻四十八辅音的起始字母位置分为第 1 至第 4 位起四十八连辅音、第 5 位及更靠后起四十八连辅音、无四十八连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastOctoquadragintupleConsonantPositionDistributionSection: some View {
            Section("英文末个四十八连辅音位置分布") {
                ForEach(englishLastOctoquadragintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastOctoquadragintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastOctoquadragintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastOctoquadragintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastOctoquadragintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻四十八辅音的起始字母位置分为倒数第 48 至第 50 位起四十八连辅音、倒数第 52 位及更靠前起四十八连辅音、无四十八连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstOctoquadragintupleVowelPositionDistributionSection: some View {
            Section("英文首个四十八连元音位置分布") {
                ForEach(englishFirstOctoquadragintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstOctoquadragintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstOctoquadragintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstOctoquadragintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstOctoquadragintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻四十八元音的起始字母位置分为第 1 至第 4 位起四十八连元音、第 5 位及更靠后起四十八连元音、无四十八连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastOctoquadragintupleVowelPositionDistributionSection: some View {
            Section("英文末个四十八连元音位置分布") {
                ForEach(englishLastOctoquadragintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastOctoquadragintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastOctoquadragintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastOctoquadragintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastOctoquadragintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻四十八元音的起始字母位置分为倒数第 48 至第 50 位起四十八连元音、倒数第 52 位及更靠前起四十八连元音、无四十八连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstNovemquadragintupleConsonantPositionDistributionSection: some View {
            Section("英文首个四十九连辅音位置分布") {
                ForEach(englishFirstNovemquadragintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstNovemquadragintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstNovemquadragintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstNovemquadragintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstNovemquadragintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻四十九辅音的起始字母位置分为第 1 至第 4 位起四十九连辅音、第 5 位及更靠后起四十九连辅音、无四十九连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastNovemquadragintupleConsonantPositionDistributionSection: some View {
            Section("英文末个四十九连辅音位置分布") {
                ForEach(englishLastNovemquadragintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastNovemquadragintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastNovemquadragintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastNovemquadragintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastNovemquadragintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻四十九辅音的起始字母位置分为倒数第 48 至第 50 位起四十九连辅音、倒数第 53 位及更靠前起四十九连辅音、无四十九连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstNovemquadragintupleVowelPositionDistributionSection: some View {
            Section("英文首个四十九连元音位置分布") {
                ForEach(englishFirstNovemquadragintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstNovemquadragintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstNovemquadragintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstNovemquadragintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstNovemquadragintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻四十九元音的起始字母位置分为第 1 至第 4 位起四十九连元音、第 5 位及更靠后起四十九连元音、无四十九连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastNovemquadragintupleVowelPositionDistributionSection: some View {
            Section("英文末个四十九连元音位置分布") {
                ForEach(englishLastNovemquadragintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastNovemquadragintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastNovemquadragintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastNovemquadragintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastNovemquadragintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻四十九元音的起始字母位置分为倒数第 49 至第 52 位起四十九连元音、倒数第 53 位及更靠前起四十九连元音、无四十九连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstQuinquagintupleConsonantPositionDistributionSection: some View {
            Section("英文首个五十连辅音位置分布") {
                ForEach(englishFirstQuinquagintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuinquagintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuinquagintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuinquagintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuinquagintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻五十辅音的起始字母位置分为第 1 至第 4 位起五十连辅音、第 5 位及更靠后起五十连辅音、无五十连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastQuinquagintupleConsonantPositionDistributionSection: some View {
            Section("英文末个五十连辅音位置分布") {
                ForEach(englishLastQuinquagintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuinquagintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuinquagintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuinquagintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuinquagintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻五十辅音的起始字母位置分为倒数第 50 至第 53 位起五十连辅音、倒数第 54 位及更靠前起五十连辅音、无五十连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstQuinquagintupleVowelPositionDistributionSection: some View {
            Section("英文首个五十连元音位置分布") {
                ForEach(englishFirstQuinquagintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuinquagintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuinquagintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuinquagintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuinquagintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻五十元音的起始字母位置分为第 1 至第 4 位起五十连元音、第 5 位及更靠后起五十连元音、无五十连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastQuinquagintupleVowelPositionDistributionSection: some View {
            Section("英文末个五十连元音位置分布") {
                ForEach(englishLastQuinquagintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuinquagintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuinquagintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuinquagintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuinquagintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻五十元音的起始字母位置分为倒数第 50 至第 53 位起五十连元音、倒数第 54 位及更靠前起五十连元音、无五十连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstUnquinquagintupleConsonantPositionDistributionSection: some View {
            Section("英文首个五十一连辅音位置分布") {
                ForEach(englishFirstUnquinquagintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstUnquinquagintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstUnquinquagintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstUnquinquagintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstUnquinquagintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻五十一辅音的起始字母位置分为第 1 至第 4 位起五十一连辅音、第 5 位及更靠后起五十一连辅音、无五十一连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstDuquinquagintupleConsonantPositionDistributionSection: some View {
            Section("英文首个五十二连辅音位置分布") {
                ForEach(englishFirstDuquinquagintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstDuquinquagintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstDuquinquagintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstDuquinquagintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstDuquinquagintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻五十二辅音的起始字母位置分为第 1 至第 4 位起五十二连辅音、第 5 位及更靠后起五十二连辅音、无五十二连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstTriquinquagintupleConsonantPositionDistributionSection: some View {
            Section("英文首个五十三连辅音位置分布") {
                ForEach(englishFirstTriquinquagintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstTriquinquagintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstTriquinquagintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstTriquinquagintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstTriquinquagintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻五十三辅音的起始字母位置分为第 1 至第 4 位起五十三连辅音、第 5 位及更靠后起五十三连辅音、无五十三连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstQuattuorquinquagintupleConsonantPositionDistributionSection: some View {
            Section("英文首个五十四连辅音位置分布") {
                ForEach(englishFirstQuattuorquinquagintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuattuorquinquagintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuattuorquinquagintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuattuorquinquagintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuattuorquinquagintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻五十四辅音的起始字母位置分为第 1 至第 4 位起五十四连辅音、第 5 位及更靠后起五十四连辅音、无五十四连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstQuinquinquagintupleConsonantPositionDistributionSection: some View {
            Section("英文首个五十五连辅音位置分布") {
                ForEach(englishFirstQuinquinquagintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuinquinquagintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuinquinquagintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuinquinquagintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuinquinquagintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻五十五辅音的起始字母位置分为第 1 至第 4 位起五十五连辅音、第 5 位及更靠后起五十五连辅音、无五十五连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstSexquinquagintupleConsonantPositionDistributionSection: some View {
            Section("英文首个五十六连辅音位置分布") {
                ForEach(englishFirstSexquinquagintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSexquinquagintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSexquinquagintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSexquinquagintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSexquinquagintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻五十六辅音的起始字母位置分为第 1 至第 4 位起五十六连辅音、第 5 位及更靠后起五十六连辅音、无五十六连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstSeptenquinquagintupleConsonantPositionDistributionSection: some View {
            Section("英文首个五十七连辅音位置分布") {
                ForEach(englishFirstSeptenquinquagintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSeptenquinquagintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSeptenquinquagintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSeptenquinquagintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSeptenquinquagintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻五十七辅音的起始字母位置分为第 1 至第 4 位起五十七连辅音、第 5 位及更靠后起五十七连辅音、无五十七连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstOctoquinquagintupleConsonantPositionDistributionSection: some View {
            Section("英文首个五十八连辅音位置分布") {
                ForEach(englishFirstOctoquinquagintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstOctoquinquagintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstOctoquinquagintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstOctoquinquagintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstOctoquinquagintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻五十八辅音的起始字母位置分为第 1 至第 4 位起五十八连辅音、第 5 位及更靠后起五十八连辅音、无五十八连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstNovemquinquagintupleConsonantPositionDistributionSection: some View {
            Section("英文首个五十九连辅音位置分布") {
                ForEach(englishFirstNovemquinquagintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstNovemquinquagintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstNovemquinquagintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstNovemquinquagintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstNovemquinquagintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻五十九辅音的起始字母位置分为第 1 至第 4 位起五十九连辅音、第 5 位及更靠后起五十九连辅音、无五十九连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }
    @ViewBuilder
    private var englishFirstSexagintupleConsonantPositionDistributionSection: some View {
            Section("英文首个六十连辅音位置分布") {
                ForEach(englishFirstSexagintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSexagintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSexagintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSexagintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSexagintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻六十辅音的起始字母位置分为第 1 至第 4 位起六十连辅音、第 5 位及更靠后起六十连辅音、无六十连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }
    @ViewBuilder
    private var englishFirstUnsexagintupleConsonantPositionDistributionSection: some View {
            Section("英文首个六十一连辅音位置分布") {
                ForEach(englishFirstUnsexagintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstUnsexagintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstUnsexagintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstUnsexagintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstUnsexagintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻六十一辅音的起始字母位置分为第 1 至第 4 位起六十一连辅音、第 5 位及更靠后起六十一连辅音、无六十一连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstDuosexagintupleConsonantPositionDistributionSection: some View {
        Section("英文首个六十二连辅音位置分布") {
            ForEach(englishFirstDuosexagintupleConsonantPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstDuosexagintupleConsonantPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstDuosexagintupleConsonantPositionDistribution.invalidCount)")
                    if let percentage = englishFirstDuosexagintupleConsonantPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstDuosexagintupleConsonantPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻六十二辅音的起始字母位置分为第 1 至第 4 位起六十二连辅音、第 5 位及更靠后起六十二连辅音、无六十二连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }


    @ViewBuilder
    private var englishFirstTresexagintupleConsonantPositionDistributionSection: some View {
        Section("英文首个六十三连辅音位置分布") {
            ForEach(englishFirstTresexagintupleConsonantPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstTresexagintupleConsonantPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstTresexagintupleConsonantPositionDistribution.invalidCount)")
                    if let percentage = englishFirstTresexagintupleConsonantPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstTresexagintupleConsonantPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻六十三辅音的起始字母位置分为第 1 至第 4 位起六十三连辅音、第 5 位及更靠后起六十三连辅音、无六十三连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }


    @ViewBuilder
    private var englishFirstQuinsexagintupleConsonantPositionDistributionSection: some View {
        Section("英文首个六十五连辅音位置分布") {
            ForEach(englishFirstQuinsexagintupleConsonantPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstQuinsexagintupleConsonantPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstQuinsexagintupleConsonantPositionDistribution.invalidCount)")
                    if let percentage = englishFirstQuinsexagintupleConsonantPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstQuinsexagintupleConsonantPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻六十五辅音的起始字母位置分为第 1 至第 4 位起六十五连辅音、第 5 位及更靠后起六十五连辅音、无六十五连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }


    @ViewBuilder
    private var englishFirstSexsexagintupleConsonantPositionDistributionSection: some View {
        Section("英文首个六十六连辅音位置分布") {
            ForEach(englishFirstSexsexagintupleConsonantPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstSexsexagintupleConsonantPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstSexsexagintupleConsonantPositionDistribution.invalidCount)")
                    if let percentage = englishFirstSexsexagintupleConsonantPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstSexsexagintupleConsonantPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻六十六辅音的起始字母位置分为第 1 至第 4 位起六十六连辅音、第 5 位及更靠后起六十六连辅音、无六十六连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }


    @ViewBuilder
    private var englishFirstNovemsexagintupleConsonantPositionDistributionSection: some View {
        Section("英文首个六十九连辅音位置分布") {
            ForEach(englishFirstNovemsexagintupleConsonantPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstNovemsexagintupleConsonantPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstNovemsexagintupleConsonantPositionDistribution.invalidCount)")
                    if let percentage = englishFirstNovemsexagintupleConsonantPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstNovemsexagintupleConsonantPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻六十九辅音的起始字母位置分为第 1 至第 4 位起六十九连辅音、第 5 位及更靠后起六十九连辅音、无六十九连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstUnseptuagintupleConsonantPositionDistributionSection: some View {
        Section("英文首个七十一连辅音位置分布") {
            ForEach(englishFirstUnseptuagintupleConsonantPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstUnseptuagintupleConsonantPositionDistribution_\(row.id)")
            }
            if englishFirstUnseptuagintupleConsonantPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstUnseptuagintupleConsonantPositionDistribution.invalidCount)")
                    if let percentage = englishFirstUnseptuagintupleConsonantPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstUnseptuagintupleConsonantPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻七十一辅音的起始字母位置分为第 1 至第 4 位起七十一连辅音、第 5 位及更靠后起七十一连辅音、无七十一连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstDuoseptuagintupleConsonantPositionDistributionSection: some View {
        let distribution = englishFirstDuoseptuagintupleConsonantPositionDistribution
        Section("英文首个七十二连辅音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstDuoseptuagintupleConsonantPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。从词首查找首次连续出现的 72 个辅音，按起始字母的位置分档。第 1 至第 4 位各为一档，第 5 位及以后合为一档。未找到的词归入“无七十二连辅音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstTreseptuagintupleConsonantPositionDistributionSection: some View {
        let distribution = englishFirstTreseptuagintupleConsonantPositionDistribution
        Section("英文首个七十三连辅音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstTreseptuagintupleConsonantPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。从词首查找首次连续出现的 73 个辅音，按起始字母的位置分档。第 1 至第 4 位各为一档，第 5 位及以后合为一档。未找到的词归入“无七十三连辅音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstQuattuorseptuagintupleConsonantPositionDistributionSection: some View {
        let distribution = englishFirstQuattuorseptuagintupleConsonantPositionDistribution
        Section("英文首个七十四连辅音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstQuattuorseptuagintupleConsonantPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。从词首查找首次连续出现的 74 个辅音，按起始字母的位置分档。第 1 至第 4 位各为一档，第 5 位及以后合为一档。未找到的词归入“无七十四连辅音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstQuinquaseptuagintupleConsonantPositionDistributionSection: some View {
        let distribution = englishFirstQuinquaseptuagintupleConsonantPositionDistribution
        Section("英文首个七十五连辅音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstQuinquaseptuagintupleConsonantPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。从词首查找首次连续出现的 75 个辅音，按起始字母的位置分档。第 1 至第 4 位各为一档，第 5 位及以后合为一档。未找到的词归入“无七十五连辅音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstSexaseptuagintupleConsonantPositionDistributionSection: some View {
        let distribution = englishFirstSexaseptuagintupleConsonantPositionDistribution
        Section("英文首个七十六连辅音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstSexaseptuagintupleConsonantPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。从词首查找首次连续出现的 76 个辅音，按起始字母的位置分档。第 1 至第 4 位各为一档，第 5 位及以后合为一档。未找到的词归入“无七十六连辅音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstSeptenseptuagintupleConsonantPositionDistributionSection: some View {
        let distribution = englishFirstSeptenseptuagintupleConsonantPositionDistribution
        Section("英文首个七十七连辅音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstSeptenseptuagintupleConsonantPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。从词首查找首次连续出现的 77 个辅音，按起始字母的位置分档。第 1 至第 4 位各为一档，第 5 位及以后合为一档。未找到的词归入“无七十七连辅音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstOctoseptuagintupleConsonantPositionDistributionSection: some View {
        let distribution = englishFirstOctoseptuagintupleConsonantPositionDistribution
        Section("英文首个七十八连辅音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstOctoseptuagintupleConsonantPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。从词首查找首次连续出现的 78 个辅音，按起始字母的位置分档。第 1 至第 4 位各为一档，第 5 位及以后合为一档。未找到的词归入“无七十八连辅音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstNovemseptuagintupleConsonantPositionDistributionSection: some View {
        let distribution = englishFirstNovemseptuagintupleConsonantPositionDistribution
        Section("英文首个七十九连辅音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstNovemseptuagintupleConsonantPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。从词首查找首次连续出现的 79 个辅音，按起始字母的位置分档。第 1 至第 4 位各为一档，第 5 位及以后合为一档。未找到的词归入“无七十九连辅音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstOctogintupleConsonantPositionDistributionSection: some View {
        let distribution = englishFirstOctogintupleConsonantPositionDistribution
        Section("英文首个八十连辅音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstOctogintupleConsonantPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。从词首查找首次连续出现的 80 个辅音，按起始字母的位置分档。第 1 至第 4 位各为一档，第 5 位及以后合为一档。未找到的词归入“无八十连辅音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstUnoctogintupleConsonantPositionDistributionSection: some View {
        let distribution = englishFirstUnoctogintupleConsonantPositionDistribution
        Section("英文首个八十一连辅音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstUnoctogintupleConsonantPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。从词首查找首次连续出现的 81 个辅音，按起始字母的位置分档。第 1 至第 4 位各为一档，第 5 位及以后合为一档。未找到的词归入“无八十一连辅音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstDuoctogintupleConsonantPositionDistributionSection: some View {
        let distribution = englishFirstDuoctogintupleConsonantPositionDistribution
        Section("英文首个八十二连辅音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstDuoctogintupleConsonantPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。从词首查找首次连续出现的 82 个辅音，按起始字母的位置分档。第 1 至第 4 位各为一档，第 5 位及以后合为一档。未找到的词归入“无八十二连辅音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstUnseptuagintupleVowelPositionDistributionSection: some View {
        Section("英文首个七十一连元音位置分布") {
            ForEach(englishFirstUnseptuagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstUnseptuagintupleVowelPositionDistribution_\(row.id)")
            }
            if englishFirstUnseptuagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstUnseptuagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishFirstUnseptuagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstUnseptuagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻七十一元音的起始字母位置分为第 1 至第 4 位起七十一连元音、第 5 位及更靠后起七十一连元音、无七十一连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstDuoseptuagintupleVowelPositionDistributionSection: some View {
        let distribution = englishFirstDuoseptuagintupleVowelPositionDistribution
        Section("英文首个七十二连元音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstDuoseptuagintupleVowelPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。从词首查找首次连续出现的 72 个元音，按起始字母的位置分档。第 1 至第 4 位各为一档，第 5 位及以后合为一档。未找到的词归入“无七十二连元音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstTreseptuagintupleVowelPositionDistributionSection: some View {
        let distribution = englishFirstTreseptuagintupleVowelPositionDistribution
        Section("英文首个七十三连元音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstTreseptuagintupleVowelPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。从词首查找首次连续出现的 73 个元音，按起始字母的位置分档。第 1 至第 4 位各为一档，第 5 位及以后合为一档。未找到的词归入“无七十三连元音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstQuattuorseptuagintupleVowelPositionDistributionSection: some View {
        let distribution = englishFirstQuattuorseptuagintupleVowelPositionDistribution
        Section("英文首个七十四连元音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstQuattuorseptuagintupleVowelPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。从词首查找首次连续出现的 74 个元音，按起始字母的位置分档。第 1 至第 4 位各为一档，第 5 位及以后合为一档。未找到的词归入“无七十四连元音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstQuinquaseptuagintupleVowelPositionDistributionSection: some View {
        let distribution = englishFirstQuinquaseptuagintupleVowelPositionDistribution
        Section("英文首个七十五连元音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstQuinquaseptuagintupleVowelPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。从词首查找首次连续出现的 75 个元音，按起始字母的位置分档。第 1 至第 4 位各为一档，第 5 位及以后合为一档。未找到的词归入“无七十五连元音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstSexaseptuagintupleVowelPositionDistributionSection: some View {
        let distribution = englishFirstSexaseptuagintupleVowelPositionDistribution
        Section("英文首个七十六连元音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstSexaseptuagintupleVowelPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。从词首查找首次连续出现的 76 个元音，按起始字母的位置分档。第 1 至第 4 位各为一档，第 5 位及以后合为一档。未找到的词归入“无七十六连元音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstSeptenseptuagintupleVowelPositionDistributionSection: some View {
        let distribution = englishFirstSeptenseptuagintupleVowelPositionDistribution
        Section("英文首个七十七连元音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstSeptenseptuagintupleVowelPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。从词首查找首次连续出现的 77 个元音，按起始字母的位置分档。第 1 至第 4 位各为一档，第 5 位及以后合为一档。未找到的词归入“无七十七连元音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstOctoseptuagintupleVowelPositionDistributionSection: some View {
        let distribution = englishFirstOctoseptuagintupleVowelPositionDistribution
        Section("英文首个七十八连元音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstOctoseptuagintupleVowelPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。从词首查找首次连续出现的 78 个元音，按起始字母的位置分档。第 1 至第 4 位各为一档，第 5 位及以后合为一档。未找到的词归入“无七十八连元音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstNovemseptuagintupleVowelPositionDistributionSection: some View {
        let distribution = englishFirstNovemseptuagintupleVowelPositionDistribution
        Section("英文首个七十九连元音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstNovemseptuagintupleVowelPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。从词首查找首次连续出现的 79 个元音，按起始字母的位置分档。第 1 至第 4 位各为一档，第 5 位及以后合为一档。未找到的词归入“无七十九连元音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstOctogintupleVowelPositionDistributionSection: some View {
        let distribution = englishFirstOctogintupleVowelPositionDistribution
        Section("英文首个八十连元音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstOctogintupleVowelPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。从词首查找首次连续出现的 80 个元音，按起始字母的位置分档。第 1 至第 4 位各为一档，第 5 位及以后合为一档。未找到的词归入“无八十连元音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstUnoctogintupleVowelPositionDistributionSection: some View {
        let distribution = englishFirstUnoctogintupleVowelPositionDistribution
        Section("英文首个八十一连元音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstUnoctogintupleVowelPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。从词首查找首次连续出现的 81 个元音，按起始字母的位置分档。第 1 至第 4 位各为一档，第 5 位及以后合为一档。未找到的词归入“无八十一连元音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstDuoctogintupleVowelPositionDistributionSection: some View {
        let distribution = englishFirstDuoctogintupleVowelPositionDistribution
        Section("英文首个八十二连元音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstDuoctogintupleVowelPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。从词首查找首次连续出现的 82 个元音，按起始字母的位置分档。第 1 至第 4 位各为一档，第 5 位及以后合为一档。未找到的词归入“无八十二连元音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstSeptuagintupleConsonantPositionDistributionSection: some View {
        Section("英文首个七十连辅音位置分布") {
            ForEach(englishFirstSeptuagintupleConsonantPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishFirstSeptuagintupleConsonantPositionDistribution_\(row.id)")
            }
            if englishFirstSeptuagintupleConsonantPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstSeptuagintupleConsonantPositionDistribution.invalidCount)")
                    if let percentage = englishFirstSeptuagintupleConsonantPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstSeptuagintupleConsonantPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻七十辅音的起始字母位置分为第 1 至第 4 位起七十连辅音、第 5 位及更靠后起七十连辅音、无七十连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstOctosexagintupleConsonantPositionDistributionSection: some View {
        Section("英文首个六十八连辅音位置分布") {
            ForEach(englishFirstOctosexagintupleConsonantPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstOctosexagintupleConsonantPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstOctosexagintupleConsonantPositionDistribution.invalidCount)")
                    if let percentage = englishFirstOctosexagintupleConsonantPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstOctosexagintupleConsonantPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻六十八辅音的起始字母位置分为第 1 至第 4 位起六十八连辅音、第 5 位及更靠后起六十八连辅音、无六十八连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstSeptensexagintupleConsonantPositionDistributionSection: some View {
        Section("英文首个六十七连辅音位置分布") {
            ForEach(englishFirstSeptensexagintupleConsonantPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstSeptensexagintupleConsonantPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstSeptensexagintupleConsonantPositionDistribution.invalidCount)")
                    if let percentage = englishFirstSeptensexagintupleConsonantPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstSeptensexagintupleConsonantPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻六十七辅音的起始字母位置分为第 1 至第 4 位起六十七连辅音、第 5 位及更靠后起六十七连辅音、无六十七连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstSexsexagintupleVowelPositionDistributionSection: some View {
        Section("英文首个六十六连元音位置分布") {
            ForEach(englishFirstSexsexagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstSexsexagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstSexsexagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishFirstSexsexagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstSexsexagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 不算元音；忽略空格、连字符及其他非字母字符后，按首个相邻六十六元音的起始字母位置分为第 1 至第 4 位起六十六连元音、第 5 位及更靠后起六十六连元音、无六十六连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstSeptensexagintupleVowelPositionDistributionSection: some View {
        Section("英文首个六十七连元音位置分布") {
            ForEach(englishFirstSeptensexagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstSeptensexagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstSeptensexagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishFirstSeptensexagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstSeptensexagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 不算元音；忽略空格、连字符及其他非字母字符后，按首个相邻六十七元音的起始字母位置分为第 1 至第 4 位起六十七连元音、第 5 位及更靠后起六十七连元音、无六十七连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstOctosexagintupleVowelPositionDistributionSection: some View {
        Section("英文首个六十八连元音位置分布") {
            ForEach(englishFirstOctosexagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstOctosexagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstOctosexagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishFirstOctosexagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstOctosexagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 不算元音；忽略空格、连字符及其他非字母字符后，按首个相邻六十八元音的起始字母位置分为第 1 至第 4 位起六十八连元音、第 5 位及更靠后起六十八连元音、无六十八连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstNovemsexagintupleVowelPositionDistributionSection: some View {
        Section("英文首个六十九连元音位置分布") {
            ForEach(englishFirstNovemsexagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstNovemsexagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstNovemsexagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishFirstNovemsexagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstNovemsexagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 不算元音；忽略空格、连字符及其他非字母字符后，按首个相邻六十九元音的起始字母位置分为第 1 至第 4 位起六十九连元音、第 5 位及更靠后起六十九连元音、无六十九连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstSeptuagintupleVowelPositionDistributionSection: some View {
        Section("英文首个七十连元音位置分布") {
            ForEach(englishFirstSeptuagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstSeptuagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstSeptuagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishFirstSeptuagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstSeptuagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 不算元音；忽略空格、连字符及其他非字母字符后，按首个相邻七十元音的起始字母位置分为第 1 至第 4 位起七十连元音、第 5 位及更靠后起七十连元音、无七十连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstQuattuorsexagintupleConsonantPositionDistributionSection: some View {
        Section("英文首个六十四连辅音位置分布") {
            ForEach(englishFirstQuattuorsexagintupleConsonantPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstQuattuorsexagintupleConsonantPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstQuattuorsexagintupleConsonantPositionDistribution.invalidCount)")
                    if let percentage = englishFirstQuattuorsexagintupleConsonantPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstQuattuorsexagintupleConsonantPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻六十四辅音的起始字母位置分为第 1 至第 4 位起六十四连辅音、第 5 位及更靠后起六十四连辅音、无六十四连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstSexagintupleVowelPositionDistributionSection: some View {
        Section("英文首个六十连元音位置分布") {
            ForEach(englishFirstSexagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstSexagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstSexagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishFirstSexagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstSexagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻六十元音的起始字母位置分为第 1 至第 4 位起六十连元音、第 5 位及更靠后起六十连元音、无六十连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstUnsexagintupleVowelPositionDistributionSection: some View {
        Section("英文首个六十一连元音位置分布") {
            ForEach(englishFirstUnsexagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstUnsexagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstUnsexagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishFirstUnsexagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstUnsexagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻六十一元音的起始字母位置分为第 1 至第 4 位起六十一连元音、第 5 位及更靠后起六十一连元音、无六十一连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstDuosexagintupleVowelPositionDistributionSection: some View {
        Section("英文首个六十二连元音位置分布") {
            ForEach(englishFirstDuosexagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstDuosexagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstDuosexagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishFirstDuosexagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstDuosexagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻六十二元音的起始字母位置分为第 1 至第 4 位起六十二连元音、第 5 位及更靠后起六十二连元音、无六十二连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstTresexagintupleVowelPositionDistributionSection: some View {
        Section("英文首个六十三连元音位置分布") {
            ForEach(englishFirstTresexagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstTresexagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstTresexagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishFirstTresexagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstTresexagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻六十三元音的起始字母位置分为第 1 至第 4 位起六十三连元音、第 5 位及更靠后起六十三连元音、无六十三连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstQuattuorsexagintupleVowelPositionDistributionSection: some View {
        Section("英文首个六十四连元音位置分布") {
            ForEach(englishFirstQuattuorsexagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstQuattuorsexagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstQuattuorsexagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishFirstQuattuorsexagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstQuattuorsexagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻六十四元音的起始字母位置分为第 1 至第 4 位起六十四连元音、第 5 位及更靠后起六十四连元音、无六十四连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstQuinsexagintupleVowelPositionDistributionSection: some View {
        Section("英文首个六十五连元音位置分布") {
            ForEach(englishFirstQuinsexagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstQuinsexagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstQuinsexagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishFirstQuinsexagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstQuinsexagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻六十五元音的起始字母位置分为第 1 至第 4 位起六十五连元音、第 5 位及更靠后起六十五连元音、无六十五连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastSexagintupleConsonantPositionDistributionSection: some View {
        Section("英文末个六十连辅音位置分布") {
            ForEach(englishLastSexagintupleConsonantPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishLastSexagintupleConsonantPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastSexagintupleConsonantPositionDistribution.invalidCount)")
                    if let percentage = englishLastSexagintupleConsonantPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastSexagintupleConsonantPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻六十辅音的起始字母距词尾位置分为倒数第 60 至第 63 位起六十连辅音、倒数第 64 位及更靠前起六十连辅音、无六十连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastUnsexagintupleConsonantPositionDistributionSection: some View {
        Section("英文末个六十一连辅音位置分布") {
            ForEach(englishLastUnsexagintupleConsonantPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishLastUnsexagintupleConsonantPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastUnsexagintupleConsonantPositionDistribution.invalidCount)")
                    if let percentage = englishLastUnsexagintupleConsonantPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastUnsexagintupleConsonantPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻六十一辅音的起始字母距词尾位置分为倒数第 61 至第 64 位起六十一连辅音、倒数第 65 位及更靠前起六十一连辅音、无六十一连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastDuosexagintupleConsonantPositionDistributionSection: some View {
        Section("英文末个六十二连辅音位置分布") {
            ForEach(englishLastDuosexagintupleConsonantPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishLastDuosexagintupleConsonantPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastDuosexagintupleConsonantPositionDistribution.invalidCount)")
                    if let percentage = englishLastDuosexagintupleConsonantPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastDuosexagintupleConsonantPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻六十二辅音的起始字母距词尾位置分为倒数第 62 至第 65 位起六十二连辅音、倒数第 66 位及更靠前起六十二连辅音、无六十二连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastTresexagintupleConsonantPositionDistributionSection: some View {
        Section("英文末个六十三连辅音位置分布") {
            ForEach(englishLastTresexagintupleConsonantPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishLastTresexagintupleConsonantPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastTresexagintupleConsonantPositionDistribution.invalidCount)")
                    if let percentage = englishLastTresexagintupleConsonantPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastTresexagintupleConsonantPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻六十三辅音的起始字母距词尾位置分为倒数第 63 至第 66 位起六十三连辅音、倒数第 67 位及更靠前起六十三连辅音、无六十三连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastQuattuorsexagintupleConsonantPositionDistributionSection: some View {
        Section("英文末个六十四连辅音位置分布") {
            ForEach(englishLastQuattuorsexagintupleConsonantPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishLastQuattuorsexagintupleConsonantPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastQuattuorsexagintupleConsonantPositionDistribution.invalidCount)")
                    if let percentage = englishLastQuattuorsexagintupleConsonantPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastQuattuorsexagintupleConsonantPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻六十四辅音的起始字母距词尾位置分为倒数第 64 至第 67 位起六十四连辅音、倒数第 68 位及更靠前起六十四连辅音、无六十四连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastQuinsexagintupleConsonantPositionDistributionSection: some View {
        Section("英文末个六十五连辅音位置分布") {
            ForEach(englishLastQuinsexagintupleConsonantPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishLastQuinsexagintupleConsonantPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastQuinsexagintupleConsonantPositionDistribution.invalidCount)")
                    if let percentage = englishLastQuinsexagintupleConsonantPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastQuinsexagintupleConsonantPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻六十五辅音的起始字母距词尾位置分为倒数第 65 至第 68 位起六十五连辅音、倒数第 69 位及更靠前起六十五连辅音、无六十五连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastSeptensexagintupleConsonantPositionDistributionSection: some View {
        Section("英文末个六十七连辅音位置分布") {
            ForEach(englishLastSeptensexagintupleConsonantPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishLastSeptensexagintupleConsonantPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastSeptensexagintupleConsonantPositionDistribution.invalidCount)")
                    if let percentage = englishLastSeptensexagintupleConsonantPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastSeptensexagintupleConsonantPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻六十七辅音的起始字母距词尾位置分为倒数第 67 至第 70 位起六十七连辅音、倒数第 71 位及更靠前起六十七连辅音、无六十七连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastOctosexagintupleConsonantPositionDistributionSection: some View {
        Section("英文末个六十八连辅音位置分布") {
            ForEach(englishLastOctosexagintupleConsonantPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishLastOctosexagintupleConsonantPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastOctosexagintupleConsonantPositionDistribution.invalidCount)")
                    if let percentage = englishLastOctosexagintupleConsonantPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastOctosexagintupleConsonantPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻六十八辅音的起始字母距词尾位置分为倒数第 68 至第 71 位起六十八连辅音、倒数第 72 位及更靠前起六十八连辅音、无六十八连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastNovemsexagintupleConsonantPositionDistributionSection: some View {
        Section("英文末个六十九连辅音位置分布") {
            ForEach(englishLastNovemsexagintupleConsonantPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishLastNovemsexagintupleConsonantPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastNovemsexagintupleConsonantPositionDistribution.invalidCount)")
                    if let percentage = englishLastNovemsexagintupleConsonantPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastNovemsexagintupleConsonantPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻六十九辅音的起始字母距词尾位置分为倒数第 69 至第 72 位起六十九连辅音、倒数第 73 位及更靠前起六十九连辅音、无六十九连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastSeptuagintupleConsonantPositionDistributionSection: some View {
        Section("英文末个七十连辅音位置分布") {
            ForEach(englishLastSeptuagintupleConsonantPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastSeptuagintupleConsonantPositionDistribution_\(row.id)")
            }
            if englishLastSeptuagintupleConsonantPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastSeptuagintupleConsonantPositionDistribution.invalidCount)")
                    if let percentage = englishLastSeptuagintupleConsonantPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastSeptuagintupleConsonantPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻七十辅音的起始字母距词尾位置分为倒数第 70 至第 73 位起七十连辅音、倒数第 74 位及更靠前起七十连辅音、无七十连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastUnseptuagintupleConsonantPositionDistributionSection: some View {
        Section("英文末个七十一连辅音位置分布") {
            ForEach(englishLastUnseptuagintupleConsonantPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastUnseptuagintupleConsonantPositionDistribution_\(row.id)")
            }
            if englishLastUnseptuagintupleConsonantPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastUnseptuagintupleConsonantPositionDistribution.invalidCount)")
                    if let percentage = englishLastUnseptuagintupleConsonantPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastUnseptuagintupleConsonantPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻七十一辅音的起始字母距词尾位置分为倒数第 71 至第 74 位起七十一连辅音、倒数第 75 位及更靠前起七十一连辅音、无七十一连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastDuoseptuagintupleConsonantPositionDistributionSection: some View {
        let distribution = englishLastDuoseptuagintupleConsonantPositionDistribution
        Section("英文末个七十二连辅音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastDuoseptuagintupleConsonantPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。取最后一组连续的 72 个辅音，按起始字母距词尾的位置分档。倒数第 72 至第 75 位各为一档，倒数第 76 位及更靠前的位置合为一档。未找到的词归入“无七十二连辅音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastTreseptuagintupleConsonantPositionDistributionSection: some View {
        let distribution = englishLastTreseptuagintupleConsonantPositionDistribution
        Section("英文末个七十三连辅音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastTreseptuagintupleConsonantPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。取最后一组连续的 73 个辅音，按起始字母距词尾的位置分档。倒数第 73 至第 76 位各为一档，倒数第 77 位及更靠前的位置合为一档。未找到的词归入“无七十三连辅音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastQuattuorseptuagintupleConsonantPositionDistributionSection: some View {
        let distribution = englishLastQuattuorseptuagintupleConsonantPositionDistribution
        Section("英文末个七十四连辅音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastQuattuorseptuagintupleConsonantPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。取最后一组连续的 74 个辅音，按起始字母距词尾的位置分档。倒数第 74 至第 77 位各为一档，倒数第 78 位及更靠前的位置合为一档。未找到的词归入“无七十四连辅音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastQuinquaseptuagintupleConsonantPositionDistributionSection: some View {
        let distribution = englishLastQuinquaseptuagintupleConsonantPositionDistribution
        Section("英文末个七十五连辅音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastQuinquaseptuagintupleConsonantPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。取最后一组连续的 75 个辅音，按起始字母距词尾的位置分档。倒数第 75 至第 78 位各为一档，倒数第 79 位及更靠前的位置合为一档。未找到的词归入“无七十五连辅音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastSexaseptuagintupleConsonantPositionDistributionSection: some View {
        let distribution = englishLastSexaseptuagintupleConsonantPositionDistribution
        Section("英文末个七十六连辅音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastSexaseptuagintupleConsonantPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。取最后一组连续的 76 个辅音，按起始字母距词尾的位置分档。倒数第 76 至第 79 位各为一档，倒数第 80 位及更靠前的位置合为一档。未找到的词归入“无七十六连辅音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastSeptenseptuagintupleConsonantPositionDistributionSection: some View {
        let distribution = englishLastSeptenseptuagintupleConsonantPositionDistribution
        Section("英文末个七十七连辅音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastSeptenseptuagintupleConsonantPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。取最后一组连续的 77 个辅音，按起始字母距词尾的位置分档。倒数第 77 至第 80 位各为一档，倒数第 81 位及更靠前的位置合为一档。未找到的词归入“无七十七连辅音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastOctoseptuagintupleConsonantPositionDistributionSection: some View {
        let distribution = englishLastOctoseptuagintupleConsonantPositionDistribution
        Section("英文末个七十八连辅音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastOctoseptuagintupleConsonantPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。取最后一组连续的 78 个辅音，按起始字母距词尾的位置分档。倒数第 78 至第 81 位各为一档，倒数第 82 位及更靠前的位置合为一档。未找到的词归入“无七十八连辅音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastNovemseptuagintupleConsonantPositionDistributionSection: some View {
        let distribution = englishLastNovemseptuagintupleConsonantPositionDistribution
        Section("英文末个七十九连辅音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastNovemseptuagintupleConsonantPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。取最后一组连续的 79 个辅音，按起始字母距词尾的位置分档。倒数第 79 至第 82 位各为一档，倒数第 83 位及更靠前的位置合为一档。未找到的词归入“无七十九连辅音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastOctogintupleConsonantPositionDistributionSection: some View {
        let distribution = englishLastOctogintupleConsonantPositionDistribution
        Section("英文末个八十连辅音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastOctogintupleConsonantPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。取最后一组连续的 80 个辅音，按起始字母距词尾的位置分档。倒数第 80 至第 83 位各为一档，倒数第 84 位及更靠前的位置合为一档。未找到的词归入“无八十连辅音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastUnoctogintupleConsonantPositionDistributionSection: some View {
        let distribution = englishLastUnoctogintupleConsonantPositionDistribution
        Section("英文末个八十一连辅音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastUnoctogintupleConsonantPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。取最后一组连续的 81 个辅音，按起始字母距词尾的位置分档。倒数第 81 至第 84 位各为一档，倒数第 85 位及更靠前的位置合为一档。未找到的词归入“无八十一连辅音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastDuoctogintupleConsonantPositionDistributionSection: some View {
        let distribution = englishLastDuoctogintupleConsonantPositionDistribution
        Section("英文末个八十二连辅音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastDuoctogintupleConsonantPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。取最后一组连续的 82 个辅音，按起始字母距词尾的位置分档。倒数第 82 至第 85 位各为一档，倒数第 86 位及更靠前的位置合为一档。未找到的词归入“无八十二连辅音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastSexsexagintupleConsonantPositionDistributionSection: some View {
        Section("英文末个六十六连辅音位置分布") {
            ForEach(englishLastSexsexagintupleConsonantPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishLastSexsexagintupleConsonantPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastSexsexagintupleConsonantPositionDistribution.invalidCount)")
                    if let percentage = englishLastSexsexagintupleConsonantPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastSexsexagintupleConsonantPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻六十六辅音的起始字母距词尾位置分为倒数第 66 至第 69 位起六十六连辅音、倒数第 70 位及更靠前起六十六连辅音、无六十六连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastUnquinquagintupleConsonantPositionDistributionSection: some View {
            Section("英文末个五十一连辅音位置分布") {
                ForEach(englishLastUnquinquagintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastUnquinquagintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastUnquinquagintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastUnquinquagintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastUnquinquagintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻五十一辅音的起始字母位置分为倒数第 51 至第 54 位起五十一连辅音、倒数第 55 位及更靠前起五十一连辅音、无五十一连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastDuquinquagintupleConsonantPositionDistributionSection: some View {
            Section("英文末个五十二连辅音位置分布") {
                ForEach(englishLastDuquinquagintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastDuquinquagintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastDuquinquagintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastDuquinquagintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastDuquinquagintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻五十二辅音的起始字母位置分为倒数第 51 至第 54 位起五十二连辅音、倒数第 56 位及更靠前起五十二连辅音、无五十二连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastTriquinquagintupleConsonantPositionDistributionSection: some View {
            Section("英文末个五十三连辅音位置分布") {
                ForEach(englishLastTriquinquagintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastTriquinquagintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastTriquinquagintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastTriquinquagintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastTriquinquagintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻五十三辅音的起始字母位置分为倒数第 53 至第 56 位起五十三连辅音、倒数第 57 位及更靠前起五十三连辅音、无五十三连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastQuattuorquinquagintupleConsonantPositionDistributionSection: some View {
            Section("英文末个五十四连辅音位置分布") {
                ForEach(englishLastQuattuorquinquagintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuattuorquinquagintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuattuorquinquagintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuattuorquinquagintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuattuorquinquagintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻五十四辅音的起始字母位置分为倒数第 54 至第 57 位起五十四连辅音、倒数第 58 位及更靠前起五十四连辅音、无五十四连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastQuinquinquagintupleConsonantPositionDistributionSection: some View {
            Section("英文末个五十五连辅音位置分布") {
                ForEach(englishLastQuinquinquagintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuinquinquagintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuinquinquagintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuinquinquagintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuinquinquagintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻五十五辅音的起始字母位置分为倒数第 55 至第 58 位起、倒数第 59 位及更靠前起、无五十五连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastSexquinquagintupleConsonantPositionDistributionSection: some View {
            Section("英文末个五十六连辅音位置分布") {
                ForEach(englishLastSexquinquagintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastSexquinquagintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastSexquinquagintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastSexquinquagintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastSexquinquagintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻五十六辅音的起始字母距词尾位置分为倒数第 56 至第 59 位起五十六连辅音、倒数第 60 位及更靠前起五十六连辅音、无五十六连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastSeptenquinquagintupleConsonantPositionDistributionSection: some View {
            Section("英文末个五十七连辅音位置分布") {
                ForEach(englishLastSeptenquinquagintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastSeptenquinquagintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastSeptenquinquagintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastSeptenquinquagintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastSeptenquinquagintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻五十七辅音的起始字母距词尾位置分为倒数第 57 至第 61 位起五十七连辅音、倒数第 62 位及更靠前起五十七连辅音、无五十七连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastOctoquinquagintupleConsonantPositionDistributionSection: some View {
            Section("英文末个五十八连辅音位置分布") {
                ForEach(englishLastOctoquinquagintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastOctoquinquagintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastOctoquinquagintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastOctoquinquagintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastOctoquinquagintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻五十八辅音的起始字母距词尾位置分为倒数第 58 至第 61 位起五十八连辅音、倒数第 62 位及更靠前起五十八连辅音、无五十八连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastNovemquinquagintupleConsonantPositionDistributionSection: some View {
            Section("英文末个五十九连辅音位置分布") {
                ForEach(englishLastNovemquinquagintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastNovemquinquagintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastNovemquinquagintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastNovemquinquagintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastNovemquinquagintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻五十九辅音的起始字母距词尾位置分为倒数第 59 至第 62 位起五十九连辅音、倒数第 63 位及更靠前起五十九连辅音、无五十九连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstUnquinquagintupleVowelPositionDistributionSection: some View {
            Section("英文首个五十一连元音位置分布") {
                ForEach(englishFirstUnquinquagintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstUnquinquagintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstUnquinquagintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstUnquinquagintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstUnquinquagintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻五十一元音的起始字母位置分为第 1 至第 4 位起五十一连元音、第 5 位及更靠后起五十一连元音、无五十一连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstDuquinquagintupleVowelPositionDistributionSection: some View {
            Section("英文首个五十二连元音位置分布") {
                ForEach(englishFirstDuquinquagintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstDuquinquagintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstDuquinquagintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstDuquinquagintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstDuquinquagintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻五十二元音的起始字母位置分为第 1 至第 4 位起五十二连元音、第 5 位及更靠后起五十二连元音、无五十二连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstTriquinquagintupleVowelPositionDistributionSection: some View {
            Section("英文首个五十三连元音位置分布") {
                ForEach(englishFirstTriquinquagintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstTriquinquagintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstTriquinquagintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstTriquinquagintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstTriquinquagintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻五十三元音的起始字母位置分为第 1 至第 4 位起五十三连元音、第 5 位及更靠后起五十三连元音、无五十三连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstQuattuorquinquagintupleVowelPositionDistributionSection: some View {
            Section("英文首个五十四连元音位置分布") {
                ForEach(englishFirstQuattuorquinquagintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuattuorquinquagintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuattuorquinquagintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuattuorquinquagintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuattuorquinquagintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻五十四元音的起始字母位置分为第 1 至第 4 位起五十四连元音、第 5 位及更靠后起五十四连元音、无五十四连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstQuinquinquagintupleVowelPositionDistributionSection: some View {
            Section("英文首个五十五连元音位置分布") {
                ForEach(englishFirstQuinquinquagintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuinquinquagintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuinquinquagintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuinquinquagintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuinquinquagintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻五十五元音的起始字母位置分为第 1 至第 4 位起五十五连元音、第 5 位及更靠后起五十五连元音、无五十五连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishFirstSexquinquagintupleVowelPositionDistributionSection: some View {
        Section("英文首个五十六连元音位置分布") {
            ForEach(englishFirstSexquinquagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstSexquinquagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstSexquinquagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishFirstSexquinquagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstSexquinquagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻五十六元音的起始字母位置分为第 1 至第 4 位起五十六连元音、第 5 位及更靠后起五十六连元音、无五十六连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstSeptenquinquagintupleVowelPositionDistributionSection: some View {
        Section("英文首个五十七连元音位置分布") {
            ForEach(englishFirstSeptenquinquagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstSeptenquinquagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstSeptenquinquagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishFirstSeptenquinquagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstSeptenquinquagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻五十七元音的起始字母位置分为第 1 至第 4 位起五十七连元音、第 5 位及更靠后起五十七连元音、无五十七连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishFirstOctoquinquagintupleVowelPositionDistributionSection: some View {
        Section("英文首个五十八连元音位置分布") {
            ForEach(englishFirstOctoquinquagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstOctoquinquagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstOctoquinquagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishFirstOctoquinquagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstOctoquinquagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻五十八元音的起始字母位置分为第 1 至第 4 位起五十八连元音、第 5 位及更靠后起五十八连元音、无五十八连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }


    @ViewBuilder
    private var englishFirstNovemquinquagintupleVowelPositionDistributionSection: some View {
        Section("英文首个五十九连元音位置分布") {
            ForEach(englishFirstNovemquinquagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishFirstNovemquinquagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishFirstNovemquinquagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishFirstNovemquinquagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishFirstNovemquinquagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻五十九元音的起始字母位置分为第 1 至第 4 位起五十九连元音、第 5 位及更靠后起五十九连元音、无五十九连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastDuquinquagintupleVowelPositionDistributionSection: some View {
            Section("英文末个五十二连元音位置分布") {
                ForEach(englishLastDuquinquagintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastDuquinquagintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastDuquinquagintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastDuquinquagintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastDuquinquagintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻五十二元音的起始字母位置分为倒数第 52 至第 55 位起五十二连元音、倒数第 56 位及更靠前起五十二连元音、无五十二连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastTriquinquagintupleVowelPositionDistributionSection: some View {
            Section("英文末个五十三连元音位置分布") {
                ForEach(englishLastTriquinquagintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastTriquinquagintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastTriquinquagintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastTriquinquagintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastTriquinquagintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻五十三元音的起始字母位置分为倒数第 53 至第 56 位起五十三连元音、倒数第 57 位及更靠前起五十三连元音、无五十三连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastQuattuorquinquagintupleVowelPositionDistributionSection: some View {
            Section("英文末个五十四连元音位置分布") {
                ForEach(englishLastQuattuorquinquagintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuattuorquinquagintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuattuorquinquagintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuattuorquinquagintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuattuorquinquagintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻五十四元音的起始字母位置分为倒数第 54 至第 57 位起五十四连元音、倒数第 58 位及更靠前起五十四连元音、无五十四连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastQuinquinquagintupleVowelPositionDistributionSection: some View {
            Section("英文末个五十五连元音位置分布") {
                ForEach(englishLastQuinquinquagintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuinquinquagintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuinquinquagintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuinquinquagintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuinquinquagintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻五十五元音的起始字母距词尾位置分为倒数第 55 至第 58 位起五十五连元音、倒数第 59 位及更靠前起五十五连元音、无五十五连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    @ViewBuilder
    private var englishLastSexquinquagintupleVowelPositionDistributionSection: some View {
        Section("英文末个五十六连元音位置分布") {
            ForEach(englishLastSexquinquagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishLastSexquinquagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastSexquinquagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishLastSexquinquagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastSexquinquagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻五十六元音的起始字母距词尾位置分为倒数第 56 至第 59 位起五十六连元音、倒数第 60 位及更靠前起五十六连元音、无五十六连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }


    @ViewBuilder
    private var englishLastSeptenquinquagintupleVowelPositionDistributionSection: some View {
        Section("英文末个五十七连元音位置分布") {
            ForEach(englishLastSeptenquinquagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishLastSeptenquinquagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastSeptenquinquagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishLastSeptenquinquagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastSeptenquinquagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻五十七元音的起始字母距词尾位置分为倒数第 57 至第 60 位起五十七连元音、倒数第 61 位及更靠前起五十七连元音、无五十七连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastOctoquinquagintupleVowelPositionDistributionSection: some View {
        Section("英文末个五十八连元音位置分布") {
            ForEach(englishLastOctoquinquagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishLastOctoquinquagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastOctoquinquagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishLastOctoquinquagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastOctoquinquagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻五十八元音的起始字母距词尾位置分为倒数第 58 至第 61 位起五十八连元音、倒数第 62 位及更靠前起五十八连元音、无五十八连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastNovemquinquagintupleVowelPositionDistributionSection: some View {
        Section("英文末个五十九连元音位置分布") {
            ForEach(englishLastNovemquinquagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishLastNovemquinquagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastNovemquinquagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishLastNovemquinquagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastNovemquinquagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻五十九元音的起始字母距词尾位置分为倒数第 59 至第 62 位起五十九连元音、倒数第 63 位及更靠前起五十九连元音、无五十九连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastSexagintupleVowelPositionDistributionSection: some View {
        Section("英文末个六十连元音位置分布") {
            ForEach(englishLastSexagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishLastSexagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastSexagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishLastSexagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastSexagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻六十元音的起始字母距词尾位置分为倒数第 60 至第 63 位起六十连元音、倒数第 64 位及更靠前起六十连元音、无六十连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastUnsexagintupleVowelPositionDistributionSection: some View {
        Section("英文末个六十一连元音位置分布") {
            ForEach(englishLastUnsexagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishLastUnsexagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastUnsexagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishLastUnsexagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastUnsexagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻六十一元音的起始字母距词尾位置分为倒数第 61 至第 64 位起六十一连元音、倒数第 65 位及更靠前起六十一连元音、无六十一连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastDuosexagintupleVowelPositionDistributionSection: some View {
        Section("英文末个六十二连元音位置分布") {
            ForEach(englishLastDuosexagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishLastDuosexagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastDuosexagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishLastDuosexagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastDuosexagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻六十二元音的起始字母距词尾位置分为倒数第 62 至第 65 位起六十二连元音、倒数第 66 位及更靠前起六十二连元音、无六十二连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastTresexagintupleVowelPositionDistributionSection: some View {
        Section("英文末个六十三连元音位置分布") {
            ForEach(englishLastTresexagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishLastTresexagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastTresexagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishLastTresexagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastTresexagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻六十三元音的起始字母距词尾位置分为倒数第 63 至第 66 位起六十三连元音、倒数第 67 位及更靠前起六十三连元音、无六十三连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastQuattuorsexagintupleVowelPositionDistributionSection: some View {
        Section("英文末个六十四连元音位置分布") {
            ForEach(englishLastQuattuorsexagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishLastQuattuorsexagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastQuattuorsexagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishLastQuattuorsexagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastQuattuorsexagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻六十四元音的起始字母距词尾位置分为倒数第 64 至第 67 位起六十四连元音、倒数第 68 位及更靠前起六十四连元音、无六十四连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastQuinsexagintupleVowelPositionDistributionSection: some View {
        Section("英文末个六十五连元音位置分布") {
            ForEach(englishLastQuinsexagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishLastQuinsexagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastQuinsexagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishLastQuinsexagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastQuinsexagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻六十五元音的起始字母距词尾位置分为倒数第 65 至第 68 位起六十五连元音、倒数第 69 位及更靠前起六十五连元音、无六十五连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastSexsexagintupleVowelPositionDistributionSection: some View {
        Section("英文末个六十六连元音位置分布") {
            ForEach(englishLastSexsexagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishLastSexsexagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastSexsexagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishLastSexsexagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastSexsexagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻六十六元音的起始字母距词尾位置分为倒数第 66 至第 69 位起六十六连元音、倒数第 70 位及更靠前起六十六连元音、无六十六连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastOctosexagintupleVowelPositionDistributionSection: some View {
        Section("英文末个六十八连元音位置分布") {
            ForEach(englishLastOctosexagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastOctosexagintupleVowelPositionDistribution_\(row.id)")
            }
            if englishLastOctosexagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastOctosexagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishLastOctosexagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastOctosexagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻六十八元音的起始字母距词尾位置分为倒数第 68、69、70、71 位起六十八连元音、倒数第 72 位及更靠前起六十八连元音、无六十八连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastUnseptuagintupleVowelPositionDistributionSection: some View {
        Section("英文末个七十一连元音位置分布") {
            ForEach(englishLastUnseptuagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastUnseptuagintupleVowelPositionDistribution_\(row.id)")
            }
            if englishLastUnseptuagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastUnseptuagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishLastUnseptuagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastUnseptuagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻七十一元音的起始字母距词尾位置分为倒数第 71 至第 74 位起七十一连元音、倒数第 75 位及更靠前起七十一连元音、无七十一连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastDuoseptuagintupleVowelPositionDistributionSection: some View {
        let distribution = englishLastDuoseptuagintupleVowelPositionDistribution
        Section("英文末个七十二连元音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastDuoseptuagintupleVowelPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。取最后一组连续的 72 个元音，从词尾倒数其起始字母的位置。倒数第 72 至第 75 位各为一档，倒数第 76 位及更靠前的位置合为一档。未找到的词归入“无七十二连元音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastTreseptuagintupleVowelPositionDistributionSection: some View {
        let distribution = englishLastTreseptuagintupleVowelPositionDistribution
        Section("英文末个七十三连元音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastTreseptuagintupleVowelPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。取最后一组连续的 73 个元音，从词尾倒数其起始字母的位置。倒数第 73 至第 76 位各为一档，倒数第 77 位及更靠前的位置合为一档。未找到的词归入“无七十三连元音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastQuattuorseptuagintupleVowelPositionDistributionSection: some View {
        let distribution = englishLastQuattuorseptuagintupleVowelPositionDistribution
        Section("英文末个七十四连元音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastQuattuorseptuagintupleVowelPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。取最后一组连续的 74 个元音，从词尾倒数其起始字母的位置。倒数第 74 至第 77 位各为一档，倒数第 78 位及更靠前的位置合为一档。未找到的词归入“无七十四连元音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastQuinquaseptuagintupleVowelPositionDistributionSection: some View {
        let distribution = englishLastQuinquaseptuagintupleVowelPositionDistribution
        Section("英文末个七十五连元音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastQuinquaseptuagintupleVowelPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。取最后一组连续的 75 个元音，从词尾倒数其起始字母的位置。倒数第 75 至第 78 位各为一档，倒数第 79 位及更靠前的位置合为一档。未找到的词归入“无七十五连元音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastSexaseptuagintupleVowelPositionDistributionSection: some View {
        let distribution = englishLastSexaseptuagintupleVowelPositionDistribution
        Section("英文末个七十六连元音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastSexaseptuagintupleVowelPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。取最后一组连续的 76 个元音，从词尾倒数其起始字母的位置。倒数第 76 至第 79 位各为一档，倒数第 80 位及更靠前的位置合为一档。未找到的词归入“无七十六连元音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastSeptenseptuagintupleVowelPositionDistributionSection: some View {
        let distribution = englishLastSeptenseptuagintupleVowelPositionDistribution
        Section("英文末个七十七连元音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastSeptenseptuagintupleVowelPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。取最后一组连续的 77 个元音，从词尾倒数其起始字母的位置。倒数第 77 至第 80 位各为一档，倒数第 81 位及更靠前的位置合为一档。未找到的词归入“无七十七连元音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastOctoseptuagintupleVowelPositionDistributionSection: some View {
        let distribution = englishLastOctoseptuagintupleVowelPositionDistribution
        Section("英文末个七十八连元音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastOctoseptuagintupleVowelPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。取最后一组连续的 78 个元音，从词尾倒数其起始字母的位置。倒数第 78 至第 81 位各为一档，倒数第 82 位及更靠前的位置合为一档。未找到的词归入“无七十八连元音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastNovemseptuagintupleVowelPositionDistributionSection: some View {
        let distribution = englishLastNovemseptuagintupleVowelPositionDistribution
        Section("英文末个七十九连元音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastNovemseptuagintupleVowelPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。取最后一组连续的 79 个元音，从词尾倒数其起始字母的位置。倒数第 79 至第 82 位各为一档，倒数第 83 位及更靠前的位置合为一档。未找到的词归入“无七十九连元音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastOctogintupleVowelPositionDistributionSection: some View {
        let distribution = englishLastOctogintupleVowelPositionDistribution
        Section("英文末个八十连元音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastOctogintupleVowelPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。取最后一组连续的 80 个元音，从词尾倒数其起始字母的位置。倒数第 80 至第 83 位各为一档，倒数第 84 位及更靠前的位置合为一档。未找到的词归入“无八十连元音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastUnoctogintupleVowelPositionDistributionSection: some View {
        let distribution = englishLastUnoctogintupleVowelPositionDistribution
        Section("英文末个八十一连元音位置分布") {
            ForEach(distribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastUnoctogintupleVowelPositionDistribution_\(row.id)")
            }
            if distribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(distribution.invalidCount)")
                    if let percentage = distribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = distribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只保留 a-z 和 A-Z，不区分大小写。元音只算 a、e、i、o、u，y 按辅音计。取最后一组连续的 81 个元音，从词尾倒数其起始字母的位置。倒数第 81 至第 84 位各为一档，倒数第 85 位及更靠前的位置合为一档。未找到的词归入“无八十一连元音”，没有英文字母的条目单列为无效/未知。占比按生词总数计算，峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastSeptuagintupleVowelPositionDistributionSection: some View {
        Section("英文末个七十连元音位置分布") {
            ForEach(englishLastSeptuagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastSeptuagintupleVowelPositionDistribution_\(row.id)")
            }
            if englishLastSeptuagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastSeptuagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishLastSeptuagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastSeptuagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻七十元音的起始字母距词尾位置分为倒数第 70、71、72、73 位起七十连元音、倒数第 74 位及更靠前起七十连元音、无七十连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastNovemsexagintupleVowelPositionDistributionSection: some View {
        Section("英文末个六十九连元音位置分布") {
            ForEach(englishLastNovemsexagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("wordbookEnglishLastNovemsexagintupleVowelPositionDistribution_\(row.id)")
            }
            if englishLastNovemsexagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastNovemsexagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishLastNovemsexagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastNovemsexagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻六十九元音的起始字母距词尾位置分为倒数第 69、70、71、72 位起六十九连元音、倒数第 73 位及更靠前起六十九连元音、无六十九连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastSeptensexagintupleVowelPositionDistributionSection: some View {
        Section("英文末个六十七连元音位置分布") {
            ForEach(englishLastSeptensexagintupleVowelPositionDistribution.rows) { row in
                HStack {
                    Text(row.label)
                    Spacer()
                    Text("\(row.count)")
                    if let percentage = row.percentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if englishLastSeptensexagintupleVowelPositionDistribution.invalidCount > 0 {
                HStack {
                    Text("无效/未知（无英文字母）")
                    Spacer()
                    Text("\(englishLastSeptensexagintupleVowelPositionDistribution.invalidCount)")
                    if let percentage = englishLastSeptensexagintupleVowelPositionDistribution.invalidPercentage {
                        Text(String(format: "%.1f%%", percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let peakLabel = englishLastSeptensexagintupleVowelPositionDistribution.peakLabel {
                Text("峰值档：\(peakLabel)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻六十七元音的起始字母距词尾位置分为倒数第 67、68、69、70 位起六十七连元音、倒数第 71 位及更靠前起六十七连元音、无六十七连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var englishLastUnquinquagintupleVowelPositionDistributionSection: some View {
            Section("英文末个五十一连元音位置分布") {
                ForEach(englishLastUnquinquagintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastUnquinquagintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastUnquinquagintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastUnquinquagintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastUnquinquagintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻五十一元音的起始字母位置分为倒数第 51 至第 54 位起五十一连元音、倒数第 55 位及更靠前起五十一连元音、无五十一连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
    }

    var body: some View {
        List {
            if stats.total == 0 {
                Text("生词本还是空的。打字时长按候选，在释义旁点☆收藏，就能开始复习。")
                    .accessibilityIdentifier("wordbookStatsEmpty")
            }
            Section("概况") {
                valueRow("生词总数", value: stats.total, id: "wordbookStatsTotal")
                valueRow("已到期（含逾期）", value: stats.due, id: "wordbookStatsDue")
                valueRow("未到期", value: stats.notDue, id: "wordbookStatsNotDue")
                valueRow("已掌握（退出复习队列）", value: stats.mastered, id: "wordbookStatsMastered")
                valueRow("最近 7 天收藏", value: stats.savedLastSevenDays, id: "wordbookStatsRecent")
                HStack {
                    Text("下一批到期")
                    Spacer()
                    Text(stats.nextDueAt.map(Self.dateText) ?? "目前没有尚未到期的生词")
                        .accessibilityIdentifier("wordbookStatsNextDue")
                }
            }
            Section {
                ForEach(0..<8, id: \.self) { index in
                    valueRow(Self.forecastLabel(index, now: now), value: forecast[index],
                             id: "wordbookForecast\(index)")
                }
                Text("预报按当前到期日统计，复习后到期日会顺延；不推送、不打卡。")
                    .font(.footnote)
            } header: {
                Text("未来 7 天到期")
            }
            Section("学习足迹") {
                Text("查词数只统计主 App 内主动查看词条的次数；键盘扩展中的长按查词不计入。收藏与复习统计主 App 和键盘可达的成功写入动作。无推送、无连续打卡。")
                    .font(.footnote)
                valueRow("查词次数", value: footprint.lookups, id: "footprintLookups")
                valueRow("收藏次数", value: footprint.saves, id: "footprintSaves")
                valueRow("复习次数", value: footprint.reviews, id: "footprintReviews")
            }
            Section("最近 7 天") {
                ForEach(Array(Self.lastSevenDays(now: now).enumerated()), id: \.offset) { item in
                    let day = item.element
                    let counts = footprint.daily[day.key] ?? QingjianEngine.LearningFootprint.Day()
                    HStack {
                        Text(day.label)
                        Spacer()
                        Text("查词 \(counts.lookups) · 收藏 \(counts.saves) · 复习 \(counts.reviews)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            Section("近 7 天复习周报") {
                Group {
                    ForEach(Array(weeklyReport.days.enumerated()), id: \.offset) { item in
                        let day = item.element
                        HStack {
                            Text(Self.weekdayText(day.date))
                            Spacer()
                            Text("复习 \(day.reviewCount) · 认识 暂无数据 · 忘了 暂无数据")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .accessibilityIdentifier("weeklyReviewDay\(item.offset)")
                    }
                    valueRow("本周总复习", value: weeklyReport.totalReviews,
                             id: "weeklyReviewTotal")
                    HStack {
                        Text("正确率")
                        Spacer()
                        Text(weeklyReport.correctRate.map { "\(Int($0 * 100))%" } ?? "暂无数据")
                            .accessibilityIdentifier("weeklyReviewAccuracy")
                    }
                    valueRow("新收藏", value: weeklyReport.newSaves, id: "weeklyReviewSaves")
                    valueRow("到期未复习", value: weeklyReport.dueUnreviewed,
                             id: "weeklyReviewDue")
                    Text("当前足迹只记录复习总数，没有保存每次答案；认识数、忘了数和正确率暂无数据。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            Section("复习档位分布") {
                ForEach(Array(stageDistribution.rows.enumerated()), id: \.offset) { item in
                    HStack {
                        Text(item.element.name)
                        Spacer()
                        Text("\(item.element.count)")
                            .accessibilityIdentifier("wordbookStageDistribution\(item.offset)")
                        Text(String(format: "%.1f%%", item.element.percentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                }
                if stageDistribution.anomalyCount > 0 {
                    HStack {
                        Text("异常档位（不计入正常桶）")
                        Spacer()
                        Text("\(stageDistribution.anomalyCount)")
                        Text(String(format: "%.1f%%", stageDistribution.anomalyPercentage))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 52, alignment: .trailing)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("wordbookStageDistributionAnomaly")
                }
            }
            Section("词性分布") {
                if posDistribution.rows.isEmpty {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(posDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookPOS\(item.offset)")
                    }
                }
            }
            Section("收藏月份分布") {
                if collectMonthDistribution.rows.isEmpty {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(collectMonthDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookCollectMonth\(item.offset)")
                    }
                }
            }
            Section("收藏星期分布") {
                if collectWeekdayDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(collectWeekdayDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookCollectWeekday\(item.offset)")
                    }
                    if collectWeekdayDistribution.unknownCount > 0 {
                        HStack {
                            Text("未知日期")
                            Spacer()
                            Text("\(collectWeekdayDistribution.unknownCount)")
                            Text(String(format: "%.1f%%", collectWeekdayDistribution.unknownPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookCollectWeekdayUnknown")
                    }
                }
            }
            Section("收藏时段分布") {
                if collectTimeOfDayDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(collectTimeOfDayDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookCollectTimeOfDay\(item.offset)")
                    }
                    if collectTimeOfDayDistribution.unknownCount > 0 {
                        HStack {
                            Text("未知时段")
                            Spacer()
                            Text("\(collectTimeOfDayDistribution.unknownCount)")
                            Text(String(format: "%.1f%%", collectTimeOfDayDistribution.unknownPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookCollectTimeOfDayUnknown")
                    }
                }
            }
            Section("英文词长分布") {
                if wordLengthDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(wordLengthDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookWordLength\(item.offset)")
                    }
                    if wordLengthDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（无英文字母）")
                            Spacer()
                            Text("\(wordLengthDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", wordLengthDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookWordLengthAnomaly")
                    }
                }
                Text("只数英文字母，连字符、空格不计；无英文字母的条目单独列为异常。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文首字母分布") {
                if initialLetterDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(initialLetterDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookInitialLetter\(item.offset)")
                    }
                    if initialLetterDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（无英文字母）")
                            Spacer()
                            Text("\(initialLetterDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", initialLetterDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookInitialLetterAnomaly")
                    }
                }
                Text("按英文中首个英文字母归类，大小写不敏感；无英文字母的条目单独列为异常。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("中文释义长度分布") {
                if chineseGlossLengthDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(chineseGlossLengthDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookChineseGlossLength\(item.offset)")
                    }
                    if chineseGlossLengthDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空释义或无汉字）")
                            Spacer()
                            Text("\(chineseGlossLengthDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", chineseGlossLengthDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookChineseGlossLengthAnomaly")
                    }
                }
                Text("只统计 U+4E00–U+9FFF 汉字；标点、空格、英文和数字不计。空释义或无汉字的条目单独列为异常。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文词组构成分布") {
                if englishPhraseCompositionDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishPhraseCompositionDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishPhraseComposition\(item.offset)")
                    }
                    if englishPhraseCompositionDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母词）")
                            Spacer()
                            Text("\(englishPhraseCompositionDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishPhraseCompositionDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishPhraseCompositionAnomaly")
                    }
                }
                Text("按英文词数归类，以空格和连字符分词；只统计含英文字母的词。空英文或无英文字母词的条目单独列为异常。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文元音占比分布") {
                if englishVowelDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishVowelDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishVowel\(item.offset)")
                    }
                    if englishVowelDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishVowelDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishVowelDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishVowelAnomaly")
                    }
                }
                Text("只统计英文字母，元音 aeiou 不区分大小写；占比按四舍五入后的整数百分比归类。空英文或无英文字母的条目单独列为异常。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文标点构成分布") {
                if englishPunctuationDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishPunctuationDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishPunctuation\(item.offset)")
                    }
                    if englishPunctuationDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishPunctuationDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishPunctuationDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishPunctuationAnomaly")
                    }
                }
                Text("按英文字段归类，优先识别撇号、连字符和空格；纯字母单词与其他符号分别统计。空英文或无英文字母的条目单独列为异常。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文大小写构成分布") {
                if englishCaseDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishCaseDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishCase\(item.offset)")
                    }
                    if englishCaseDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishCaseDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishCaseDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishCaseAnomaly")
                    }
                }
                Text("按 english 字段中的英文字母大小写归类，忽略数字、空格和标点；占比按含英文字母的有效条目数计算。空英文或无英文字母的条目单独列为异常。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文音节数分布") {
                if englishSyllableDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishSyllableDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishSyllable\(item.offset)")
                    }
                    if englishSyllableDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文、无英文字母或估算为 0 音节）")
                            Spacer()
                            Text("\(englishSyllableDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishSyllableDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishSyllableAnomaly")
                    }
                }
                Text("按 english 字段估算连续元音字母组数（aeiou 不分大小写）；词组按非字母分隔后累加各词音节数。占比按有效条目数计算，空英文、无英文字母或估算为 0 音节的条目单列异常，占比按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文重复字母分布") {
                if englishRepeatedLetterDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishRepeatedLetterDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishRepeatedLetter\(item.offset)")
                    }
                    if englishRepeatedLetterDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishRepeatedLetterDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishRepeatedLetterDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishRepeatedLetterAnomaly")
                    }
                }
                Text("按整条 english 字段累计统计重复出现至少两次的不同英文字母，忽略大小写、数字、空格和标点；占比按含英文字母的有效条目数计算。空英文或无英文字母的条目单独列为异常，占比按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文连续辅音分布") {
                if englishConsonantClusterDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishConsonantClusterDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishConsonantCluster\(item.offset)")
                    }
                    if englishConsonantClusterDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishConsonantClusterDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishConsonantClusterDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishConsonantClusterAnomaly")
                    }
                }
                Text("按 english 字段统计最长连续辅音串长度，忽略大小写；a、e、i、o、u 为元音，y 按辅音处理，空格、标点、数字及非英文字母会中断连续串。有英文字母但无辅音的条目归入“无辅音”；占比按有效条目数计算。空英文或无英文字母的条目单独列为异常，占比按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文不同字母数分布") {
                if englishDistinctLetterDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishDistinctLetterDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishDistinctLetter\(item.offset)")
                    }
                    if englishDistinctLetterDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishDistinctLetterDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishDistinctLetterDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishDistinctLetterAnomaly")
                    }
                }
                Text("按整条 english 字段累计统计不同英文字母个数，忽略大小写，只计 A–Z 和 a–z；占比按有效条目数计算。空英文或无英文字母的条目单列为异常，占比按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文连续元音分布") {
                if englishVowelRunDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishVowelRunDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishVowelRun\(item.offset)")
                    }
                    if englishVowelRunDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishVowelRunDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishVowelRunDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishVowelRunAnomaly")
                    }
                }
                Text("按整条 english 字段统计最长连续元音串长度，忽略大小写；a、e、i、o、u 为元音，y 按辅音处理，空格、标点、数字及非英文字母会中断连续串。有英文字母但无元音的条目归入“无元音”；占比按有效条目数计算。空英文或无英文字母的条目单独列为异常，占比按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文双写字母分布") {
                if englishDoubleLetterDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishDoubleLetterDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishDoubleLetter\(item.offset)")
                    }
                    if englishDoubleLetterDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishDoubleLetterDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishDoubleLetterDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishDoubleLetterAnomaly")
                    }
                }
                Text("按整条 english 字段统计相邻相同英文字母对的处数，忽略大小写，只计 A–Z 和 a–z；非字母会中断相邻关系，三连相同字母计 2 处。占比按有效条目数计算。空英文或无英文字母的条目单独列为异常，占比按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文词尾构成分布") {
                if englishEndingDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishEndingDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishEnding\(item.offset)")
                    }
                    if englishEndingDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishEndingDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishEndingDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishEndingAnomaly")
                    }
                }
                Text("只看整条 english 字段最后一个英文字母，忽略其后的标点、空格和数字，并忽略大小写。以 e 结尾包含不发音 e 的常见拼写规律；其余结尾分为其他元音、y 和其他辅音。桶占比按有效条目数计算；空英文或无英文字母的条目单独列为异常，占比按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文词首构成分布") {
                if englishBeginningDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishBeginningDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishBeginning\(item.offset)")
                    }
                    if englishBeginningDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishBeginningDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishBeginningDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishBeginningAnomaly")
                    }
                }
                Text("只看整条英文中第一个英文字母，忽略前导标点、数字和空格，并忽略大小写。按元音、y、h 和其他辅音分组；桶占比按有效条目数计算。空英文或无英文字母的条目单独列为异常，占比按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文首尾字母关系分布") {
                if englishFirstLastDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishFirstLastDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishFirstLast\(item.offset)")
                    }
                    if englishFirstLastDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishFirstLastDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishFirstLastDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishFirstLastAnomaly")
                    }
                }
                Text("只看整条英文第一个与最后一个英文字母，忽略大小写、空格、标点和数字；单个字母单列。桶占比按有效条目数计算，异常占比按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文元音个数分布") {
                if englishVowelCountDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishVowelCountDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishVowelCount\(item.offset)")
                    }
                    if englishVowelCountDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishVowelCountDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishVowelCountDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishVowelCountAnomaly")
                    }
                }
                Text("统计整条英文中的 a、e、i、o、u 个数，忽略大小写、空格、标点和数字，y 不计为元音。桶占比按有效条目数计算，异常占比按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文辅音个数分布") {
                if englishConsonantCountDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishConsonantCountDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishConsonantCount\(item.offset)")
                    }
                    if englishConsonantCountDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishConsonantCountDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishConsonantCountDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishConsonantCountAnomaly")
                    }
                }
                Text("统计整条英文中的辅音字母个数，忽略大小写、空格、标点和数字；除 a、e、i、o、u 外的英文字母（包括 y）均计为辅音。桶占比按有效条目数计算，异常占比按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文元音辅音交替次数分布") {
                if englishAlternationDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishAlternationDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishAlternation\(item.offset)")
                    }
                    if englishAlternationDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishAlternationDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishAlternationDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishAlternationAnomaly")
                    }
                }
                Text("统计整条英文中字母元音与辅音相邻切换的次数，忽略大小写、空格、标点和数字；元音只包括 a、e、i、o、u，y 计为辅音。桶占比按有效条目数计算，异常占比按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文最长单词长度分布") {
                if englishLongestWordDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishLongestWordDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishLongestWord\(item.offset)")
                    }
                    if englishLongestWordDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishLongestWordDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishLongestWordDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishLongestWordAnomaly")
                    }
                }
                Text("按非英文字母分隔整条英文，统计每个连续英文字母串的长度并取最长值；数字、标点和空格均作分隔符，忽略大小写。桶占比按有效条目数计算，异常占比按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文最短单词长度分布") {
                if englishShortestWordDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishShortestWordDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishShortestWord\(item.offset)")
                    }
                    if englishShortestWordDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishShortestWordDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishShortestWordDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishShortestWordAnomaly")
                    }
                }
                Text("按非英文字母分隔整条英文，统计每个连续英文字母串的长度并取最短值；数字、标点和空格均作分隔符，忽略大小写。桶占比按有效条目数计算，异常占比按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文平均单词长度分布") {
                if englishAverageWordLengthDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishAverageWordLengthDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishAverageWordLength\(item.offset)")
                    }
                    if englishAverageWordLengthDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishAverageWordLengthDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishAverageWordLengthDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishAverageWordLengthAnomaly")
                    }
                }
                Text("按非英文字母分隔整条英文，忽略大小写；每段连续英文字母作为一个单词，以英文字母总数除以单词数计算平均长度。数字、标点、空格和连字符均作分隔符。桶占比按有效条目数计算，异常占比按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文单词长度极差分布") {
                if englishWordLengthRangeDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishWordLengthRangeDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishWordLengthRange\(item.offset)")
                    }
                    if englishWordLengthRangeDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishWordLengthRangeDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishWordLengthRangeDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishWordLengthRangeAnomaly")
                    }
                }
                Text("按非英文字母分隔整条英文，忽略大小写；每段连续英文字母作为一个单词，极差为最长单词长度减最短单词长度，单个单词的极差为 0。数字、标点、空格和连字符均作分隔符。桶占比按有效条目数计算，异常占比按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文单词长度中位数分布") {
                if englishMedianWordLengthDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishMedianWordLengthDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishMedianWordLength\(item.offset)")
                    }
                    if englishMedianWordLengthDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishMedianWordLengthDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishMedianWordLengthDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishMedianWordLengthAnomaly")
                    }
                }
                Text("按非英文字母分隔整条英文，忽略大小写；每段连续英文字母作为一个单词，排序后取单词长度中位数，偶数个单词时取中间两数的平均值。数字、标点、空格和连字符均作分隔符。桶占比按有效条目数计算，异常占比按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文单词长度众数分布") {
                if englishModeWordLengthDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishModeWordLengthDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishModeWordLength\(item.offset)")
                    }
                    if englishModeWordLengthDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishModeWordLengthDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishModeWordLengthDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishModeWordLengthAnomaly")
                    }
                }
                Text("按非英文字母分隔整条英文，忽略大小写；每段连续英文字母作为一个单词，取出现次数最多的单词长度，众数并列时取较短长度。数字、标点、空格和连字符均作分隔符。桶占比按有效条目数计算，异常占比按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文单词长度标准差分布") {
                if englishStdDevWordLengthDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishStdDevWordLengthDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishStdDevWordLength\(item.offset)")
                    }
                    if englishStdDevWordLengthDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishStdDevWordLengthDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishStdDevWordLengthDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishStdDevWordLengthAnomaly")
                    }
                }
                Text("按非英文字母分隔整条英文，忽略大小写；每段连续英文字母作为一个单词，计算单词长度总体标准差（方差除以单词数）。桶占比按有效条目数计算，异常占比按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文单词长度四分位距分布") {
                if englishIQRWordLengthDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishIQRWordLengthDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishIQRWordLength\(item.offset)")
                    }
                    if englishIQRWordLengthDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishIQRWordLengthDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishIQRWordLengthDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishIQRWordLengthAnomaly")
                    }
                }
                Text("按非英文字母分隔整条英文，忽略大小写；每段连续英文字母作为一个单词，按 Tukey 铰链法计算单词长度四分位距（Q3−Q1），奇数个单词时总体中位数不计入两半。桶占比按有效条目数计算，异常占比按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文单词长度偏度分布") {
                if englishSkewnessWordLengthDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishSkewnessWordLengthDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishSkewnessWordLength\(item.offset)")
                    }
                    if englishSkewnessWordLengthDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（空英文或无英文字母）")
                            Spacer()
                            Text("\(englishSkewnessWordLengthDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishSkewnessWordLengthDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishSkewnessWordLengthAnomaly")
                    }
                }
                Text("按非英文字母分隔整条英文，忽略大小写；每段连续英文字母作为一个单词，计算单词长度总体偏度（m3/m2^1.5，中心矩除以单词数）。单个单词或长度方差为 0 时偏度记为 0。桶占比按有效条目数计算，异常占比按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文单词长度峰度分布") {
                if englishKurtosisWordLengthDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishKurtosisWordLengthDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.name)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishKurtosisWordLength\(item.offset)")
                    }
                    if englishKurtosisWordLengthDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常（英文单词不足两个或长度方差为零）")
                            Spacer()
                            Text("\(englishKurtosisWordLengthDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishKurtosisWordLengthDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishKurtosisWordLengthAnomaly")
                    }
                }
                Text("按非英文字母分隔整条英文，忽略大小写；每段连续英文字母作为一个单词，计算单词长度超额峰度（m4/m2²−3，使用总体中心矩）。英文单词不足两个或长度方差为零时列入异常。桶占比按有效条目数计算，异常占比按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文单词首字母分布") {
                if englishInitialLetterDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishInitialLetterDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.letter)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishInitialLetter\(item.element.letter)")
                    }
                    if englishInitialLetterDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常/未知（首字符非英文字母或为空）")
                            Spacer()
                            Text("\(englishInitialLetterDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishInitialLetterDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishInitialLetterAnomaly")
                    }
                }
                Text("按每条英文的首字符统计，大小写不敏感；首字符不是英文字母或英文为空时计入异常/未知。各字母与异常/未知占比均按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文单词尾字母分布") {
                if englishFinalLetterDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(englishFinalLetterDistribution.rows.enumerated()), id: \.offset) { item in
                        HStack {
                            Text(item.element.letter)
                            Spacer()
                            Text("\(item.element.count)")
                            Text(String(format: "%.1f%%", item.element.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishFinalLetter\(item.element.letter)")
                    }
                    if englishFinalLetterDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常/其他（尾字符非英文字母）")
                            Spacer()
                            Text("\(englishFinalLetterDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishFinalLetterDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishFinalLetterAnomaly")
                    }
                    if englishFinalLetterDistribution.emptyCount > 0 {
                        HStack {
                            Text("空词")
                            Spacer()
                            Text("\(englishFinalLetterDistribution.emptyCount)")
                            Text(String(format: "%.1f%%", englishFinalLetterDistribution.emptyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("wordbookEnglishFinalLetterEmpty")
                    }
                }
                Text("按每条英文的最后一个字符统计，大小写不敏感；尾字符不是英文字母时计入异常/其他，空英文单列。各字母、异常/其他与空词占比均按总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文单词元音比例分布") {
                if englishVowelRatioDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(englishVowelRatioDistribution.rows) { row in
                        HStack {
                            Text(row.label)
                            Spacer()
                            Text("\(row.count)")
                            Text(String(format: "%.1f%%", row.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if englishVowelRatioDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常/无英文字母")
                            Spacer()
                            Text("\(englishVowelRatioDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishVowelRatioDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if englishVowelRatioDistribution.emptyCount > 0 {
                        HStack {
                            Text("空词")
                            Spacer()
                            Text("\(englishVowelRatioDistribution.emptyCount)")
                            Text(String(format: "%.1f%%", englishVowelRatioDistribution.emptyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                Text("按每条英文中英文字母的元音比例分桶；只统计 a-z 与 A-Z，大小写不敏感。非空但无英文字母与空英文分别单列，占比按生词总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-vowel-ratio-distribution")
            Section("英文单词元音种类数分布") {
                if englishDistinctVowelDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(englishDistinctVowelDistribution.rows) { row in
                        HStack {
                            Text(row.label)
                            Spacer()
                            Text("\(row.count)")
                            Text(String(format: "%.1f%%", row.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if englishDistinctVowelDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常/无英文字母")
                            Spacer()
                            Text("\(englishDistinctVowelDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishDistinctVowelDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if englishDistinctVowelDistribution.emptyCount > 0 {
                        HStack {
                            Text("空词")
                            Spacer()
                            Text("\(englishDistinctVowelDistribution.emptyCount)")
                            Text(String(format: "%.1f%%", englishDistinctVowelDistribution.emptyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                Text("只统计 a-z 与 A-Z，元音 aeiou 大小写不敏感；按每条英文中不同元音的种类数分桶。非空但无英文字母与空英文分别单列，占比按生词总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-distinct-vowel-distribution")
            Section("英文单词辅音种类数分布") {
                if englishDistinctConsonantDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(englishDistinctConsonantDistribution.rows) { row in
                        HStack {
                            Text(row.label)
                            Spacer()
                            Text("\(row.count)")
                            Text(String(format: "%.1f%%", row.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if englishDistinctConsonantDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常/无英文字母")
                            Spacer()
                            Text("\(englishDistinctConsonantDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishDistinctConsonantDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if englishDistinctConsonantDistribution.emptyCount > 0 {
                        HStack {
                            Text("空词")
                            Spacer()
                            Text("\(englishDistinctConsonantDistribution.emptyCount)")
                            Text(String(format: "%.1f%%", englishDistinctConsonantDistribution.emptyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                Text("只统计 a-z 与 A-Z，辅音为非 aeiou 的英文字母且大小写不敏感；按每条英文中不同辅音的种类数分桶。非空但无英文字母与空英文分别单列，占比按生词总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbookEnglishDistinctConsonantDistributionSection")
            Section("英文单词字母跨度分布") {
                if englishLetterSpanDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(englishLetterSpanDistribution.rows) { row in
                        HStack {
                            Text(row.label)
                            Spacer()
                            Text("\(row.count)")
                            Text(String(format: "%.1f%%", row.percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if englishLetterSpanDistribution.anomalyCount > 0 {
                        HStack {
                            Text("异常/无英文字母")
                            Spacer()
                            Text("\(englishLetterSpanDistribution.anomalyCount)")
                            Text(String(format: "%.1f%%", englishLetterSpanDistribution.anomalyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if englishLetterSpanDistribution.emptyCount > 0 {
                        HStack {
                            Text("空词")
                            Spacer()
                            Text("\(englishLetterSpanDistribution.emptyCount)")
                            Text(String(format: "%.1f%%", englishLetterSpanDistribution.emptyPercentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感；字母跨度为单词中最大与最小字母的字母表距离，按跨度分桶。非空但无英文字母与空英文分别单列，占比按生词总数计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-letter-span-distribution")
            Section("英文单词字母重复峰值分布") {
                if englishLetterRepeatPeakDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(englishLetterRepeatPeakDistribution.rows) { row in
                        HStack {
                            Text(row.label)
                            Spacer()
                            Text("\(row.count)")
                            if let percentage = row.percentage {
                                Text(String(format: "%.1f%%", percentage))
                                    .foregroundStyle(.secondary)
                                    .frame(minWidth: 52, alignment: .trailing)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if englishLetterRepeatPeakDistribution.invalidCount > 0 {
                        HStack {
                            Text("无效/未知（无英文字母）")
                            Spacer()
                            Text("\(englishLetterRepeatPeakDistribution.invalidCount)")
                            if let percentage = englishLetterRepeatPeakDistribution.invalidPercentage {
                                Text(String(format: "%.1f%%", percentage))
                                    .foregroundStyle(.secondary)
                                    .frame(minWidth: 52, alignment: .trailing)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if let peakLabel = englishLetterRepeatPeakDistribution.peakLabel {
                        Text("峰值档：\(peakLabel)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感；重复峰值为同一字母在单词中出现次数的最大值，按 1、2、3、4+ 分档。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值档并列时取较小档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-letter-repeat-peak")
            Section("英文单词字母递增段峰值分布") {
                if englishAlphabeticalRunDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(englishAlphabeticalRunDistribution.rows) { row in
                        HStack {
                            Text(row.label)
                            Spacer()
                            Text("\(row.count)")
                            if let percentage = row.percentage {
                                Text(String(format: "%.1f%%", percentage))
                                    .foregroundStyle(.secondary)
                                    .frame(minWidth: 52, alignment: .trailing)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if englishAlphabeticalRunDistribution.invalidCount > 0 {
                        HStack {
                            Text("无效/未知（无英文字母）")
                            Spacer()
                            Text("\(englishAlphabeticalRunDistribution.invalidCount)")
                            if let percentage = englishAlphabeticalRunDistribution.invalidPercentage {
                                Text(String(format: "%.1f%%", percentage))
                                    .foregroundStyle(.secondary)
                                    .frame(minWidth: 52, alignment: .trailing)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if let peakLabel = englishAlphabeticalRunDistribution.peakLabel {
                        Text("峰值档：\(peakLabel)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感；忽略空格、连字符及其他非字母字符后连续计算严格递增段，按最长段长度 1、2、3、4+ 分档。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值档并列时取较小档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-alphabetical-run")
            Section("英文单词字母递减段峰值分布") {
                if englishAlphabeticalDescendingRunDistribution.total == 0 {
                    Text("暂无数据")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(englishAlphabeticalDescendingRunDistribution.rows) { row in
                        HStack {
                            Text(row.label)
                            Spacer()
                            Text("\(row.count)")
                            if let percentage = row.percentage {
                                Text(String(format: "%.1f%%", percentage))
                                    .foregroundStyle(.secondary)
                                    .frame(minWidth: 52, alignment: .trailing)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if englishAlphabeticalDescendingRunDistribution.invalidCount > 0 {
                        HStack {
                            Text("无效/未知（无英文字母）")
                            Spacer()
                            Text("\(englishAlphabeticalDescendingRunDistribution.invalidCount)")
                            if let percentage = englishAlphabeticalDescendingRunDistribution.invalidPercentage {
                                Text(String(format: "%.1f%%", percentage))
                                    .foregroundStyle(.secondary)
                                    .frame(minWidth: 52, alignment: .trailing)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if let peakLabel = englishAlphabeticalDescendingRunDistribution.peakLabel {
                        Text("峰值档：\(peakLabel)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感；忽略空格、连字符及其他非字母字符后连续计算严格递减段，按最长段长度 1、2、3、4+ 分档。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值档并列时取较小档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-alphabetical-descending-run")
            Section("英文首个元音位置分布") {
                ForEach(englishFirstVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感；忽略空格、连字符及其他非字母字符后，按首个元音（a、e、i、o、u；y 不算元音）的位置分为第 1 至第 4 位、第 5 位及以后、无元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-vowel-position")
            Section("英文首个辅音位置分布") {
                ForEach(englishFirstConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感；忽略空格、连字符及其他非字母字符后，按首个辅音（英文字母中除 a、e、i、o、u 外的字母；y 算辅音）的位置分为第 1 至第 4 位、第 5 位及以后、无辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-consonant-position")
            Section("英文末个元音位置分布") {
                ForEach(englishLastVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感；忽略空格、连字符及其他非字母字符后，按末个元音（a、e、i、o、u；y 不算元音）距词尾的位置分为倒数第 1 至第 4 位、倒数第 5 位及以后、无元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-vowel-position")
            Section("英文末个辅音位置分布") {
                ForEach(englishLastConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感；忽略空格、连字符及其他非字母字符后，按末个辅音（英文字母中除 a、e、i、o、u 外的字母；y 算辅音）距词尾的位置分为倒数第 1 至第 4 位、倒数第 5 位及以后、无辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-consonant-position")
            Section("英文首个重复字母位置分布") {
                ForEach(englishFirstRepeatedLetterPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstRepeatedLetterPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstRepeatedLetterPositionDistribution.invalidCount)")
                        if let percentage = englishFirstRepeatedLetterPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstRepeatedLetterPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感；忽略空格、连字符及其他非字母字符后，按首个与前面字母重复的字母所在位置分为第 2 至第 5 位、第 6 位及以后、无重复字母。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-repeated-letter-position")
            Section("英文末个重复字母位置分布") {
                ForEach(englishLastRepeatedLetterPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastRepeatedLetterPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastRepeatedLetterPositionDistribution.invalidCount)")
                        if let percentage = englishLastRepeatedLetterPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastRepeatedLetterPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感；忽略空格、连字符及其他非字母字符后，从词尾往前扫，按首个与后面字母重复的字母距词尾位置分为倒数第 2 至第 5 位、倒数第 6 位及以后、无重复字母。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-repeated-letter-position")
            Section("英文首个不重复字母位置分布") {
                ForEach(englishFirstUniqueLetterPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstUniqueLetterPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstUniqueLetterPositionDistribution.invalidCount)")
                        if let percentage = englishFirstUniqueLetterPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstUniqueLetterPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感；忽略空格、连字符及其他非字母字符后，按首个在词中只出现一次的字母位置分为第 1 至第 4 位、第 5 位及以后、无不重复字母。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-unique-letter-position")
            Section("英文末个不重复字母位置分布") {
                ForEach(englishLastUniqueLetterPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastUniqueLetterPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastUniqueLetterPositionDistribution.invalidCount)")
                        if let percentage = englishLastUniqueLetterPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastUniqueLetterPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感；忽略空格、连字符及其他非字母字符后，按末个在词中只出现一次的字母距词尾位置分为倒数第 1 至第 4 位、倒数第 5 位及以后、无不重复字母。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-unique-letter-position")
            Section("英文首个双写字母位置分布") {
                ForEach(englishFirstDoubleLetterPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstDoubleLetterPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstDoubleLetterPositionDistribution.invalidCount)")
                        if let percentage = englishFirstDoubleLetterPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstDoubleLetterPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感；忽略空格、连字符及其他非字母字符后，按首个相邻相同字母对的起始位置分为第 1 至第 4 位起双写、第 5 位及以后起双写、无双写。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-double-letter-position")
            Section("英文末个双写字母位置分布") {
                ForEach(englishLastDoubleLetterPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastDoubleLetterPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastDoubleLetterPositionDistribution.invalidCount)")
                        if let percentage = englishLastDoubleLetterPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastDoubleLetterPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感；忽略空格、连字符及其他非字母字符后，按末个相邻相同字母对的起始字母距词尾位置分为倒数第 2 至第 5 位起双写、倒数第 6 位及更靠前起双写、无双写。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-double-letter-position")
            Section("英文首个元音连排位置分布") {
                ForEach(englishFirstVowelRunPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstVowelRunPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstVowelRunPositionDistribution.invalidCount)")
                        if let percentage = englishFirstVowelRunPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstVowelRunPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u（y 不算）；忽略空格、连字符及其他非字母字符后，按首个相邻双元音的起始字母位置分为第 1 至第 4 位起元音连排、第 5 位及更靠后起元音连排、无元音连排。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-vowel-run-position")
            Section("英文末个元音连排位置分布") {
                ForEach(englishLastVowelRunPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastVowelRunPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastVowelRunPositionDistribution.invalidCount)")
                        if let percentage = englishLastVowelRunPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastVowelRunPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u（y 不算）；忽略空格、连字符及其他非字母字符后，按末个相邻双元音的起始字母距词尾位置分为倒数第 2 至第 5 位起元音连排、倒数第 6 位及更靠前起元音连排、无元音连排。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-vowel-run-position")
            Section("英文首个辅音连排位置分布") {
                ForEach(englishFirstConsonantRunPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstConsonantRunPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstConsonantRunPositionDistribution.invalidCount)")
                        if let percentage = englishFirstConsonantRunPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstConsonantRunPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，其余字母（含 y）按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻双辅音的起始字母位置分为第 1 至第 4 位起辅音连排、第 5 位及更靠后起辅音连排、无辅音连排。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-consonant-run-position")
            Section("英文末个辅音连排位置分布") {
                ForEach(englishLastConsonantRunPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastConsonantRunPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastConsonantRunPositionDistribution.invalidCount)")
                        if let percentage = englishLastConsonantRunPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastConsonantRunPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，其余字母（含 y）按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻双辅音的起始字母位置分为倒数第 2 至第 5 位起辅音连排、倒数第 6 位及更靠前起辅音连排、无辅音连排。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-consonant-run-position")
            Section("英文首个三连辅音位置分布") {
                ForEach(englishFirstTripleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstTripleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstTripleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstTripleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstTripleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，其余字母（含 y）按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻三辅音的起始字母位置分为第 1 至第 4 位起三连辅音、第 5 位及更靠后起三连辅音、无三连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-triple-consonant-position")
            Section("英文末个三连辅音位置分布") {
                ForEach(englishLastTripleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastTripleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastTripleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastTripleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastTripleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，其余字母（含 y）按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻三辅音的起始字母距词尾位置分为倒数第 3 至第 6 位起三连辅音、倒数第 7 位及更靠前起三连辅音、无三连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-triple-consonant-position")
            Section("英文首个三连元音位置分布") {
                ForEach(englishFirstTripleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstTripleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstTripleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstTripleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstTripleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，其余字母（含 y）按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻三元音的起始字母位置分为第 1 至第 4 位起三连元音、第 5 位及更靠后起三连元音、无三连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-triple-vowel-position")
            Section("英文末个三连元音位置分布") {
                ForEach(englishLastTripleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastTripleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastTripleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastTripleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastTripleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，其余字母（含 y）按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻三元音的起始字母距词尾位置分为倒数第 3 至第 6 位起三连元音、倒数第 7 位及更靠前起三连元音、无三连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-triple-vowel-position")
            Section("英文首个四连辅音位置分布") {
                ForEach(englishFirstQuadrupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuadrupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuadrupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuadrupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuadrupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，其余字母（含 y）按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻四辅音的起始字母位置分为第 1 至第 4 位起四连辅音、第 5 位及更靠后起四连辅音、无四连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-quadruple-consonant-position")
            Section("英文末个四连辅音位置分布") {
                ForEach(englishLastQuadrupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuadrupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuadrupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuadrupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuadrupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，其余字母（含 y）按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻四辅音的起始字母位置距词尾的距离分为倒数第 4 至第 7 位起四连辅音、倒数第 8 位及更靠前起四连辅音、无四连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-quadruple-consonant-position")
            Section("英文首个四连元音位置分布") {
                ForEach(englishFirstQuadrupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuadrupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuadrupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuadrupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuadrupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，其余字母（含 y）按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻四元音的起始字母位置分为第 1 至第 4 位起四连元音、第 5 位及更靠后起四连元音、无四连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-quadruple-vowel-position")
            Section("英文末个四连元音位置分布") {
                ForEach(englishLastQuadrupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuadrupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuadrupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuadrupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuadrupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，其余字母（含 y）按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻四元音的起始字母位置距词尾的距离分为倒数第 4 至第 7 位起四连元音、倒数第 8 位及更靠前起四连元音、无四连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-quadruple-vowel-position")
            Section("英文首个五连辅音位置分布") {
                ForEach(englishFirstQuintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，其余字母（含 y）按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻五辅音的起始字母位置分为第 1 至第 4 位起五连辅音、第 5 位及更靠后起五连辅音、无五连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-quintuple-consonant-position")
            Section("英文末个五连辅音位置分布") {
                ForEach(englishLastQuintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，其余字母（含 y）按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻五辅音的起始字母距词尾的位置分为倒数第 5 至第 8 位起五连辅音、倒数第 9 位及更靠前起五连辅音、无五连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-quintuple-consonant-position")
            Section("英文首个五连元音位置分布") {
                ForEach(englishFirstQuintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻五元音的起始字母位置分为第 1 至第 4 位起五连元音、第 5 位及更靠后起五连元音、无五连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-quintuple-vowel-position")
            Section("英文末个五连元音位置分布") {
                ForEach(englishLastQuintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻五元音的起始字母位置距词尾距离分为倒数第 5 至第 8 位起五连元音、倒数第 9 位及更靠前起五连元音、无五连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-quintuple-vowel-position")
            Section("英文首个六连辅音位置分布") {
                ForEach(englishFirstSextupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSextupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSextupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSextupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSextupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，其余字母（含 y）按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻六辅音的起始字母位置分为第 1 至第 4 位起六连辅音、第 5 位及更靠后起六连辅音、无六连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-sextuple-consonant-position")
            Section("英文末个六连辅音位置分布") {
                ForEach(englishLastSextupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastSextupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastSextupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastSextupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastSextupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，其余字母（含 y）按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻六辅音的起始字母距词尾的位置分为倒数第 6 至第 9 位起六连辅音、倒数第 10 位及更靠前起六连辅音、无六连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-sextuple-consonant-position")
            Section("英文首个六连元音位置分布") {
                ForEach(englishFirstSextupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSextupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSextupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSextupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSextupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻六元音的起始字母位置分为第 1 至第 4 位起六连元音、第 5 位及更靠后起六连元音、无六连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-sextuple-vowel-position")
            Section("英文末个六连元音位置分布") {
                ForEach(englishLastSextupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastSextupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastSextupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastSextupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastSextupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻六元音的起始字母距词尾位置分为倒数第 6 至第 9 位起六连元音、倒数第 10 位及更靠前起六连元音、无六连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-sextuple-vowel-position")
            Section("英文首个七连辅音位置分布") {
                ForEach(englishFirstSeptupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSeptupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSeptupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSeptupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSeptupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，其余字母（含 y）按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻七辅音的起始字母位置分为第 1 至第 4 位起七连辅音、第 5 位及更靠后起七连辅音、无七连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-septuple-consonant-position")
            Section("英文末个七连辅音位置分布") {
                ForEach(englishLastSeptupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastSeptupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastSeptupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastSeptupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastSeptupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，其余字母（含 y）按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻七辅音的起始字母距词尾位置分为倒数第 7 至第 10 位起七连辅音、倒数第 11 位及更靠前起七连辅音、无七连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-septuple-consonant-position")
            Section("英文首个七连元音位置分布") {
                ForEach(englishFirstSeptupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSeptupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSeptupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSeptupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSeptupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻七元音的起始字母位置分为第 1 至第 4 位起七连元音、第 5 位及更靠后起七连元音、无七连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-septuple-vowel-position")
            Section("英文末个七连元音位置分布") {
                ForEach(englishLastSeptupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastSeptupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastSeptupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastSeptupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastSeptupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻七元音的起始字母距词尾位置分为倒数第 7 至第 10 位起七连元音、倒数第 11 位及更靠前起七连元音、无七连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-septuple-vowel-position")
            Section("英文首个八连辅音位置分布") {
                ForEach(englishFirstOctupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstOctupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstOctupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstOctupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstOctupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻八辅音的起始字母位置分为第 1 至第 4 位起八连辅音、第 5 位及更靠后起八连辅音、无八连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-octuple-consonant-position")
            Section("英文末个八连辅音位置分布") {
                ForEach(englishLastOctupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastOctupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastOctupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastOctupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastOctupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻八辅音的起始字母距词尾位置分为倒数第 8 至第 11 位起八连辅音、倒数第 12 位及更靠前起八连辅音、无八连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-octuple-consonant-position")
            Section("英文首个八连元音位置分布") {
                ForEach(englishFirstOctupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstOctupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstOctupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstOctupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstOctupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻八元音的起始字母位置分为第 1 至第 4 位起八连元音、第 5 位及更靠后起八连元音、无八连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-octuple-vowel-position")
            Section("英文末个八连元音位置分布") {
                ForEach(englishLastOctupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastOctupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastOctupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastOctupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastOctupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻八元音的起始字母距词尾位置分为倒数第 8 至第 11 位起八连元音、倒数第 12 位及更靠前起八连元音、无八连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-octuple-vowel-position")
            Section("英文首个九连辅音位置分布") {
                ForEach(englishFirstNonupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstNonupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstNonupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstNonupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstNonupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻九辅音的起始字母位置分为第 1 至第 4 位起九连辅音、第 5 位及更靠后起九连辅音、无九连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-nonuple-consonant-position")
            Section("英文末个九连辅音位置分布") {
                ForEach(englishLastNonupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastNonupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastNonupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastNonupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastNonupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻九辅音的起始字母距词尾位置分为倒数第 9 至第 12 位起九连辅音、倒数第 13 位及更靠前起九连辅音、无九连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-nonuple-consonant-position")
            Section("英文首个九连元音位置分布") {
                ForEach(englishFirstNonupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstNonupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstNonupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstNonupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstNonupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻九元音的起始字母位置分为第 1 至第 4 位起九连元音、第 5 位及更靠后起九连元音、无九连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-nonuple-vowel-position")
            Section("英文末个九连元音位置分布") {
                ForEach(englishLastNonupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastNonupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastNonupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastNonupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastNonupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻九元音起始位置距词尾的距离分为倒数第 9 至第 12 位起九连元音、倒数第 13 位及更靠前起九连元音、无九连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-nonuple-vowel-position")
            Section("英文首个十连辅音位置分布") {
                ForEach(englishFirstDecupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstDecupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstDecupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstDecupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstDecupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻十辅音的起始字母位置分为第 1 至第 4 位起十连辅音、第 5 位及更靠后起十连辅音、无十连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-decuple-consonant-position")
            Section("英文末个十连辅音位置分布") {
                ForEach(englishLastDecupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastDecupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastDecupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastDecupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastDecupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻十辅音的起始字母距词尾位置分为倒数第 10 至第 13 位起十连辅音、倒数第 14 位及更靠前起十连辅音、无十连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-decuple-consonant-position")
            Section("英文首个十连元音位置分布") {
                ForEach(englishFirstDecupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstDecupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstDecupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstDecupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstDecupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻十元音的起始字母位置分为第 1 至第 4 位起十连元音、第 5 位及更靠后起十连元音、无十连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-decuple-vowel-position")
            Section("英文末个十连元音位置分布") {
                ForEach(englishLastDecupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastDecupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastDecupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastDecupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastDecupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻十元音起始位置距词尾的距离分为倒数第 10 至第 13 位起十连元音、倒数第 14 位及更靠前起十连元音、无十连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-decuple-vowel-position")
            Section("英文首个十一连辅音位置分布") {
                ForEach(englishFirstUndecupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstUndecupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstUndecupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstUndecupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstUndecupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻十一辅音的起始字母位置分为第 1 至第 4 位起十一连辅音、第 5 位及更靠后起十一连辅音、无十一连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-undecuple-consonant-position")
            Section("英文末个十一连辅音位置分布") {
                ForEach(englishLastUndecupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastUndecupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastUndecupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastUndecupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastUndecupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻十一辅音的起始字母距词尾位置分为倒数第 11 至第 14 位起十一连辅音、倒数第 15 位及更靠前起十一连辅音、无十一连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-undecuple-consonant-position")
            Section("英文首个十一连元音位置分布") {
                ForEach(englishFirstUndecupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstUndecupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstUndecupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstUndecupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstUndecupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻十一元音的起始位置分为第 1 至第 4 位起十一连元音、第 5 位及更靠后起十一连元音、无十一连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-undecuple-vowel-position")
            Section("英文末个十一连元音位置分布") {
                ForEach(englishLastUndecupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastUndecupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastUndecupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastUndecupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastUndecupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻十一元音的起始位置分为倒数第 11 至倒数第 14 位起十一连元音、倒数第 15 位及更靠前起十一连元音、无十一连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-undecuple-vowel-position")
            Section("英文首个十二连辅音位置分布") {
                ForEach(englishFirstDuodecupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstDuodecupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstDuodecupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstDuodecupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstDuodecupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻十二辅音的起始字母位置分为第 1 至第 4 位起十二连辅音、第 5 位及更靠后起十二连辅音、无十二连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-duodecuple-consonant-position")
            Section("英文末个十二连辅音位置分布") {
                ForEach(englishLastDuodecupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastDuodecupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastDuodecupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastDuodecupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastDuodecupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻十二辅音的起始位置分为倒数第 12 至倒数第 15 位起十二连辅音、倒数第 16 位及更靠前起十二连辅音、无十二连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-duodecuple-consonant-position")
            Section("英文首个十二连元音位置分布") {
                ForEach(englishFirstDuodecupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstDuodecupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstDuodecupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstDuodecupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstDuodecupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻十二元音的起始位置分为第 1 至第 4 位起十二连元音、第 5 位及更靠后起十二连元音、无十二连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-duodecuple-vowel-position")
            Section("英文末个十二连元音位置分布") {
                ForEach(englishLastDuodecupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastDuodecupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastDuodecupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastDuodecupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastDuodecupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻十二元音的起始位置分为倒数第 12 至倒数第 15 位起十二连元音、倒数第 16 位及更靠前起十二连元音、无十二连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-duodecuple-vowel-position")
            Section("英文首个十三连辅音位置分布") {
                ForEach(englishFirstTredecupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstTredecupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstTredecupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstTredecupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstTredecupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻十三辅音的起始字母位置分为第 1 至第 4 位起十三连辅音、第 5 位及更靠后起十三连辅音、无十三连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-tredecuple-consonant-position")
            Section("英文末个十三连辅音位置分布") {
                ForEach(englishLastTredecupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastTredecupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastTredecupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastTredecupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastTredecupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻十三辅音的起始字母位置分为倒数第 13 至倒数第 16 位起十三连辅音、倒数第 17 位及更靠前起十三连辅音、无十三连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-tredecuple-consonant-position")
            Section("英文首个十三连元音位置分布") {
                ForEach(englishFirstTredecupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstTredecupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstTredecupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstTredecupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstTredecupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻十三元音的起始位置分为第 1 至第 4 位起十三连元音、第 5 位及更靠后起十三连元音、无十三连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-tredecuple-vowel-position")
            Section("英文末个十三连元音位置分布") {
                ForEach(englishLastTredecupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastTredecupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastTredecupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastTredecupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastTredecupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻十三元音的起始位置分为倒数第 13 至第 16 位起十三连元音、倒数第 17 位及更靠前起十三连元音、无十三连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-tredecuple-vowel-position")
            Section("英文首个十四连辅音位置分布") {
                ForEach(englishFirstQuattuordecupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuattuordecupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuattuordecupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuattuordecupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuattuordecupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻十四辅音的起始字母位置分为第 1 至第 4 位起十四连辅音、第 5 位及更靠后起十四连辅音、无十四连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-quattuordecuple-consonant-position")
            Section("英文末个十四连辅音位置分布") {
                ForEach(englishLastQuattuordecupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuattuordecupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuattuordecupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuattuordecupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuattuordecupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻十四辅音的起始字母位置分为倒数第 14 至倒数第 17 位起十四连辅音、倒数第 18 位及更靠前起十四连辅音、无十四连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-quattuordecuple-consonant-position")
            Section("英文首个十四连元音位置分布") {
                ForEach(englishFirstQuattuordecupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuattuordecupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuattuordecupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuattuordecupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuattuordecupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻十四元音的起始位置分为第 1 至第 4 位起十四连元音、第 5 位及更靠后起十四连元音、无十四连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-quattuordecuple-vowel-position")
            Section("英文末个十四连元音位置分布") {
                ForEach(englishLastQuattuordecupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuattuordecupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuattuordecupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuattuordecupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuattuordecupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻十四元音的起始位置分为倒数第 14 至第 17 位起十四连元音、倒数第 18 位及更靠前起十四连元音、无十四连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-quattuordecuple-vowel-position")
            Section("英文首个十五连辅音位置分布") {
                ForEach(englishFirstQuindecupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuindecupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuindecupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuindecupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuindecupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻十五辅音的起始字母位置分为第 1 至第 4 位起十五连辅音、第 5 位及更靠后起十五连辅音、无十五连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-quindecuple-consonant-position")
            Section("英文末个十五连辅音位置分布") {
                ForEach(englishLastQuindecupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuindecupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuindecupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuindecupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuindecupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻十五辅音的起始字母位置分为倒数第 15 至倒数第 18 位起十五连辅音、倒数第 19 位及更靠前起十五连辅音、无十五连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-quindecuple-consonant-position")
            Section("英文首个十五连元音位置分布") {
                ForEach(englishFirstQuindecupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstQuindecupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstQuindecupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstQuindecupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstQuindecupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻十五元音的起始位置分为第 1 至第 4 位起十五连元音、第 5 位及更靠后起十五连元音、无十五连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-quindecuple-vowel-position")
            Section("英文末个十五连元音位置分布") {
                ForEach(englishLastQuindecupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastQuindecupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastQuindecupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastQuindecupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastQuindecupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻十五元音的起始位置分为倒数第 15 至倒数第 18 位起十五连元音、倒数第 19 位及更靠前起十五连元音、无十五连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-quindecuple-vowel-position")
            Section("英文首个十六连辅音位置分布") {
                ForEach(englishFirstSexdecupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSexdecupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSexdecupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSexdecupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSexdecupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻十六辅音的起始字母位置分为第 1 至第 4 位起十六连辅音、第 5 位及更靠后起十六连辅音、无十六连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-sexdecuple-consonant-position")
            Section("英文末个十六连辅音位置分布") {
                ForEach(englishLastSexdecupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastSexdecupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastSexdecupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastSexdecupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastSexdecupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻十六辅音的起始字母位置分为倒数第 16 至第 19 位起十六连辅音、倒数第 20 位及更靠前起十六连辅音、无十六连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-sexdecuple-consonant-position")
            Section("英文首个十六连元音位置分布") {
                ForEach(englishFirstSexdecupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSexdecupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSexdecupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSexdecupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSexdecupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻十六元音的起始位置分为第 1 至第 4 位起十六连元音、第 5 位及更靠后起十六连元音、无十六连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-sexdecuple-vowel-position")
            Section("英文末个十六连元音位置分布") {
                ForEach(englishLastSexdecupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastSexdecupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastSexdecupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastSexdecupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastSexdecupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻十六元音的起始位置分为倒数第 15 至倒数第 18 位起十六连元音、倒数第 19 位及更靠前起十六连元音、无十六连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-sexdecuple-vowel-position")
            Section("英文首个十七连辅音位置分布") {
                ForEach(englishFirstSeptendecupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSeptendecupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSeptendecupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSeptendecupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSeptendecupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻十七辅音的起始字母位置分为第 1 至第 4 位起十七连辅音、第 5 位及更靠后起十七连辅音、无十七连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-septendecuple-consonant-position")
            Section("英文末个十七连辅音位置分布") {
                ForEach(englishLastSeptendecupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastSeptendecupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastSeptendecupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastSeptendecupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastSeptendecupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻十七辅音的起始字母位置分为倒数第 17 至第 20 位起十七连辅音、倒数第 21 位及更靠前起十七连辅音、无十七连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-septendecuple-consonant-position")
            Section("英文首个十七连元音位置分布") {
                ForEach(englishFirstSeptendecupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstSeptendecupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstSeptendecupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstSeptendecupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstSeptendecupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻十七元音的起始字母位置分为第 1 至第 4 位起十七连元音、第 5 位及更靠后起十七连元音、无十七连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-first-septendecuple-vowel-position")
            Section("英文末个十七连元音位置分布") {
                ForEach(englishLastSeptendecupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastSeptendecupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastSeptendecupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastSeptendecupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastSeptendecupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻十七元音的起始字母位置分为倒数第 17 至第 20 位起十七连元音、倒数第 21 位及更靠前起十七连元音、无十七连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityIdentifier("wordbook-english-last-septendecuple-vowel-position")
            Section("英文首个十八连辅音位置分布") {
                ForEach(englishFirstOctodecupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstOctodecupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstOctodecupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstOctodecupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstOctodecupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻十八辅音的起始字母位置分为第 1 至第 4 位起十八连辅音、第 5 位及更靠后起十八连辅音、无十八连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文末个十八连辅音位置分布") {
                ForEach(englishLastOctodecupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastOctodecupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastOctodecupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastOctodecupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastOctodecupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻十八辅音的起始字母位置分为倒数第 18 至第 21 位起十八连辅音、倒数第 22 位及更靠前起十八连辅音、无十八连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文首个十八连元音位置分布") {
                ForEach(englishFirstOctodecupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstOctodecupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstOctodecupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstOctodecupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstOctodecupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻十八元音的起始字母位置分为第 1 至第 4 位起十八连元音、第 5 位及更靠后起十八连元音、无十八连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文末个十八连元音位置分布") {
                ForEach(englishLastOctodecupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastOctodecupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastOctodecupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastOctodecupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastOctodecupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻十八元音的起始字母位置分为倒数第 18 至第 21 位起十八连元音、倒数第 22 位及更靠前起十八连元音、无十八连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文首个十九连辅音位置分布") {
                ForEach(englishFirstNovemdecupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstNovemdecupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstNovemdecupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstNovemdecupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstNovemdecupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻十九辅音的起始字母位置分为第 1 至第 4 位起十九连辅音、第 5 位及更靠后起十九连辅音、无十九连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文末个十九连辅音位置分布") {
                ForEach(englishLastNovemdecupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastNovemdecupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastNovemdecupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastNovemdecupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastNovemdecupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻十九辅音的起始字母位置分为倒数第 19 至第 22 位起十九连辅音、倒数第 23 位及更靠前起十九连辅音、无十九连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文首个十九连元音位置分布") {
                ForEach(englishFirstNovemdecupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstNovemdecupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstNovemdecupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstNovemdecupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstNovemdecupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻十九元音的起始字母位置分为第 1 至第 4 位起十九连元音、第 5 位及更靠后起十九连元音、无十九连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文末个十九连元音位置分布") {
                ForEach(englishLastNovemdecupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastNovemdecupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastNovemdecupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastNovemdecupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastNovemdecupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻十九元音的起始字母位置分为倒数第 19 至第 22 位起十九连元音、倒数第 23 位及更靠前起十九连元音、无十九连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文首个二十连辅音位置分布") {
                ForEach(englishFirstVigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstVigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstVigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstVigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstVigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻二十辅音的起始字母位置分为第 1 至第 4 位起二十连辅音、第 5 位及更靠后起二十连辅音、无二十连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文末个二十连辅音位置分布") {
                ForEach(englishLastVigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastVigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastVigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishLastVigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastVigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻二十辅音的起始字母位置分为倒数第 20 至第 23 位起二十连辅音、倒数第 24 位及更靠前起二十连辅音、无二十连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文首个二十连元音位置分布") {
                ForEach(englishFirstVigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstVigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstVigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishFirstVigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstVigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻二十元音的起始字母位置分为第 1 至第 4 位起二十连元音、第 5 位及更靠后起二十连元音、无二十连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文末个二十连元音位置分布") {
                ForEach(englishLastVigintupleVowelPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishLastVigintupleVowelPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishLastVigintupleVowelPositionDistribution.invalidCount)")
                        if let percentage = englishLastVigintupleVowelPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishLastVigintupleVowelPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按末个相邻二十元音的起始字母位置分为倒数第 20 至第 23 位起二十连元音、倒数第 24 位及更靠前起二十连元音、无二十连元音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("英文首个二十一连辅音位置分布") {
                ForEach(englishFirstUnvigintupleConsonantPositionDistribution.rows) { row in
                    HStack {
                        Text(row.label)
                        Spacer()
                        Text("\(row.count)")
                        if let percentage = row.percentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if englishFirstUnvigintupleConsonantPositionDistribution.invalidCount > 0 {
                    HStack {
                        Text("无效/未知（无英文字母）")
                        Spacer()
                        Text("\(englishFirstUnvigintupleConsonantPositionDistribution.invalidCount)")
                        if let percentage = englishFirstUnvigintupleConsonantPositionDistribution.invalidPercentage {
                            Text(String(format: "%.1f%%", percentage))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if let peakLabel = englishFirstUnvigintupleConsonantPositionDistribution.peakLabel {
                    Text("峰值档：\(peakLabel)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("只统计 a-z 与 A-Z，大小写不敏感，元音只算 a、e、i、o、u，y 按辅音计；忽略空格、连字符及其他非字母字符后，按首个相邻二十一辅音的起始字母位置分为第 1 至第 4 位起二十一连辅音、第 5 位及更靠后起二十一连辅音、无二十一连辅音。无英文字母的条目单列为无效/未知，占比按生词总数计算；峰值并列时取最前一档。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            englishLastUnvigintupleConsonantPositionSection
            englishFirstUnvigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-unvigintuple-vowel-position")
            englishLastUnvigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-last-unvigintuple-vowel-position")
            englishFirstDuovigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-first-duovigintuple-consonant-position")
            englishLastDuovigintupleConsonantPositionSection
            englishFirstDuovigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-duovigintuple-vowel-position")
            englishLastDuovigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-last-duovigintuple-vowel-position")
            englishFirstTrevigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-first-trevigintuple-consonant-position")
            englishLastTrevigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-last-trevigintuple-consonant-position")
            englishFirstTrevigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-trevigintuple-vowel-position")
            englishLastTrevigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-last-trevigintuple-vowel-position")
            englishFirstQuattuorvigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-first-quattuorvigintuple-consonant-position")
            englishLastQuattuorvigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-last-quattuorvigintuple-consonant-position")
            englishFirstQuattuorvigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-quattuorvigintuple-vowel-position")
            englishLastQuattuorvigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-last-quattuorvigintuple-vowel-position")
            englishFirstQuinvigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-first-quinvigintuple-consonant-position")
            englishLastQuinvigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-last-quinvigintuple-consonant-position")
            englishFirstQuinvigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-quinvigintuple-vowel-position")
            englishLastQuinvigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-last-quinvigintuple-vowel-position")
            englishFirstSexvigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-first-sexvigintuple-consonant-position")
            englishLastSexvigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-last-sexvigintuple-consonant-position")
            englishFirstSexvigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-sexvigintuple-vowel-position")
            englishLastSexvigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-last-sexvigintuple-vowel-position")
            englishFirstSeptemvigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-first-septemvigintuple-consonant-position")
            englishLastSeptemvigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-last-septemvigintuple-consonant-position")
            englishFirstSeptemvigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-septemvigintuple-vowel-position")
            englishLastSeptemvigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-last-septemvigintuple-vowel-position")
            englishFirstOctovigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-first-octovigintuple-consonant-position")
            englishLastOctovigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-last-octovigintuple-consonant-position")
            englishFirstOctovigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-octovigintuple-vowel-position")
            englishLastOctovigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-last-octovigintuple-vowel-position")
            englishFirstNovemvigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-first-novemvigintuple-consonant-position")
            englishLastNovemvigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-last-novemvigintuple-consonant-position")
            englishFirstNovemvigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-novemvigintuple-vowel-position")
            englishLastNovemvigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-last-novemvigintuple-vowel-position")
            englishFirstTrigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-first-trigintuple-consonant-position")
            englishLastTrigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-last-trigintuple-consonant-position")
            englishFirstTrigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-trigintuple-vowel-position")
            englishLastTrigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-last-trigintuple-vowel-position")
            englishFirstUntrigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-first-untrigintuple-consonant-position")
            englishLastUntrigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-last-untrigintuple-consonant-position")
            englishFirstUntrigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-untrigintuple-vowel-position")
            englishLastUntrigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-last-untrigintuple-vowel-position")
            englishFirstDuotrigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-first-duotrigintuple-consonant-position")
            englishLastDuotrigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-last-duotrigintuple-consonant-position")
            englishFirstDuotrigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-duotrigintuple-vowel-position")
            englishLastDuotrigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-last-duotrigintuple-vowel-position")
            englishFirstTritrigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-first-tritrigintuple-consonant-position")
            englishLastTritrigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-last-tritrigintuple-consonant-position")
            englishFirstTritrigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-tritrigintuple-vowel-position")
            englishLastTritrigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-last-tritrigintuple-vowel-position")
            englishFirstQuattuortrigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-first-quattuortrigintuple-consonant-position")
            englishLastQuattuortrigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-last-quattuortrigintuple-consonant-position")
            englishFirstQuattuortrigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-quattuortrigintuple-vowel-position")
            englishLastQuattuortrigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-last-quattuortrigintuple-vowel-position")
            englishFirstQuinquatrigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-first-quinquatrigintuple-consonant-position")
            englishLastQuinquatrigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-last-quinquatrigintuple-consonant-position")
            englishFirstQuinquatrigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-quinquatrigintuple-vowel-position")
            englishLastQuinquatrigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-last-quinquatrigintuple-vowel-position")
            englishFirstSextrigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-first-sextrigintuple-consonant-position")
            englishLastSextrigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-last-sextrigintuple-consonant-position")
            englishFirstSextrigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-sextrigintuple-vowel-position")
            englishLastSextrigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-last-sextrigintuple-vowel-position")
            englishFirstSeptentrigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-first-septentrigintuple-consonant-position")
            englishLastSeptentrigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-last-septentrigintuple-consonant-position")
            englishFirstSeptentrigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-septentrigintuple-vowel-position")
            englishLastSeptentrigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-last-septentrigintuple-vowel-position")
            englishFirstOctotrigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-first-octotrigintuple-consonant-position")
            englishLastOctotrigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-last-octotrigintuple-consonant-position")
            englishFirstOctotrigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-octotrigintuple-vowel-position")
            englishLastOctotrigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-last-octotrigintuple-vowel-position")
            englishFirstNovemtrigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-first-novemtrigintuple-consonant-position")
            englishLastNovemtrigintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-last-novemtrigintuple-consonant-position")
            englishFirstNovemtrigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-novemtrigintuple-vowel-position")
            englishLastNovemtrigintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-last-novemtrigintuple-vowel-position")
            englishFirstQuadragintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-first-quadragintuple-consonant-position")
            englishLastQuadragintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-last-quadragintuple-consonant-position")
            englishFirstQuadragintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-quadragintuple-vowel-position")
            englishLastQuadragintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-last-quadragintuple-vowel-position")
            englishFirstUnquadragintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-first-unquadragintuple-consonant-position")
            englishLastUnquadragintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-last-unquadragintuple-consonant-position")
            englishFirstUnquadragintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-unquadragintuple-vowel-position")
            englishLastUnquadragintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-last-unquadragintuple-vowel-position")
            englishFirstDuoquadragintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-first-duoquadragintuple-consonant-position")
            englishLastDuoquadragintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-last-duoquadragintuple-consonant-position")
            englishFirstDuoquadragintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-duoquadragintuple-vowel-position")
            englishLastDuoquadragintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-last-duoquadragintuple-vowel-position")
            englishFirstTriquadragintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-first-triquadragintuple-consonant-position")
            englishLastTriquadragintupleConsonantPositionSection
            .accessibilityIdentifier("wordbook-english-last-triquadragintuple-consonant-position")
            englishFirstTriquadragintupleVowelPositionSection
            .accessibilityIdentifier("wordbook-english-first-triquadragintuple-vowel-position")
            englishLastTriquadragintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-triquadragintuple-vowel-position")
            englishFirstQuattuorquadragintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-quattuorquadragintuple-consonant-position")
            englishLastQuattuorquadragintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-quattuorquadragintuple-consonant-position")
            englishFirstQuattuorquadragintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-quattuorquadragintuple-vowel-position")
            englishLastQuattuorquadragintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-quattuorquadragintuple-vowel-position")
            englishFirstQuinquadragintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-quinquadragintuple-consonant-position")
            englishLastQuinquadragintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-quinquadragintuple-consonant-position")
            englishFirstQuinquadragintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-quinquadragintuple-vowel-position")
            englishLastQuinquadragintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-quinquadragintuple-vowel-position")
            englishFirstSexquadragintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-sexquadragintuple-consonant-position")
            englishLastSexquadragintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-sexquadragintuple-consonant-position")
            englishFirstSexquadragintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-sexquadragintuple-vowel-position")
            englishLastSexquadragintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-sexquadragintuple-vowel-position")
            englishFirstSeptenquadragintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-septenquadragintuple-consonant-position")
            englishLastSeptenquadragintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-septenquadragintuple-consonant-position")
            englishFirstSeptenquadragintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-septenquadragintuple-vowel-position")
            englishLastSeptenquadragintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-septenquadragintuple-vowel-position")
            englishFirstOctoquadragintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-octoquadragintuple-consonant-position")
            englishLastOctoquadragintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-octoquadragintuple-consonant-position")
            englishFirstOctoquadragintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-octoquadragintuple-vowel-position")
            englishLastOctoquadragintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-octoquadragintuple-vowel-position")
            englishFirstNovemquadragintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-novemquadragintuple-consonant-position")
            englishLastNovemquadragintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-novemquadragintuple-consonant-position")
            englishFirstNovemquadragintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-novemquadragintuple-vowel-position")
            englishLastNovemquadragintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-novemquadragintuple-vowel-position")
            englishFirstQuinquagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-quinquagintuple-consonant-position")
            englishLastQuinquagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-quinquagintuple-consonant-position")
            englishFirstQuinquagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-quinquagintuple-vowel-position")
            englishLastQuinquagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-quinquagintuple-vowel-position")
            englishFirstUnquinquagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-unquinquagintuple-consonant-position")
            englishFirstDuquinquagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-duquinquagintuple-consonant-position")
            englishFirstTriquinquagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-triquinquagintuple-consonant-position")
            englishFirstQuattuorquinquagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-quattuorquinquagintuple-consonant-position")
            englishFirstQuinquinquagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-quinquinquagintuple-consonant-position")
            englishFirstSexquinquagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-sexquinquagintuple-consonant-position")
            englishFirstSeptenquinquagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-septenquinquagintuple-consonant-position")
            englishFirstOctoquinquagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-octoquinquagintuple-consonant-position")
            englishFirstNovemquinquagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-novemquinquagintuple-consonant-position")
            englishFirstSexagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-sexagintuple-consonant-position")
            englishFirstUnsexagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-unsexagintuple-consonant-position")
            englishFirstDuosexagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-duosexagintuple-consonant-position")
            englishFirstTresexagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-tresexagintuple-consonant-position")
            englishFirstQuinsexagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-quinsexagintuple-consonant-position")
            englishFirstSexsexagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-sexsexagintuple-consonant-position")
            englishFirstSeptensexagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-septensexagintuple-consonant-position")
            englishFirstNovemsexagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-novemsexagintuple-consonant-position")
            englishFirstSeptuagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-septuagintuple-consonant-position")
            englishFirstUnseptuagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-unseptuagintuple-consonant-position")
            englishFirstDuoseptuagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-duoseptuagintuple-consonant-position")
            englishFirstTreseptuagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-treseptuagintuple-consonant-position")
            englishFirstQuattuorseptuagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-quattuorseptuagintuple-consonant-position")
            englishFirstQuinquaseptuagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-quinquaseptuagintuple-consonant-position")
            englishFirstSexaseptuagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-sexaseptuagintuple-consonant-position")
            englishFirstSeptenseptuagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-septenseptuagintuple-consonant-position")
            englishFirstOctoseptuagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-octoseptuagintuple-consonant-position")
            englishFirstNovemseptuagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-novemseptuagintuple-consonant-position")
            englishFirstOctogintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-octogintuple-consonant-position")
            englishFirstUnoctogintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-unoctogintuple-consonant-position")
            englishFirstDuoctogintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-duoctogintuple-consonant-position")
            englishFirstOctosexagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-octosexagintuple-consonant-position")
            englishFirstSexsexagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-sexsexagintuple-vowel-position")
            englishFirstSeptensexagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-septensexagintuple-vowel-position")
            englishFirstOctosexagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-octosexagintuple-vowel-position")
            englishFirstNovemsexagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-novemsexagintuple-vowel-position")
            englishFirstSeptuagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-septuagintuple-vowel-position")
            englishFirstUnseptuagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-unseptuagintuple-vowel-position")
            englishFirstDuoseptuagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-duoseptuagintuple-vowel-position")
            englishFirstTreseptuagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-treseptuagintuple-vowel-position")
            englishFirstQuattuorseptuagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-quattuorseptuagintuple-vowel-position")
            englishFirstQuinquaseptuagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-quinquaseptuagintuple-vowel-position")
            englishFirstSexaseptuagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-sexaseptuagintuple-vowel-position")
            englishFirstSeptenseptuagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-septenseptuagintuple-vowel-position")
            englishFirstOctoseptuagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-octoseptuagintuple-vowel-position")
            englishFirstNovemseptuagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-novemseptuagintuple-vowel-position")
            englishFirstOctogintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-octogintuple-vowel-position")
            englishFirstUnoctogintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-unoctogintuple-vowel-position")
            englishFirstDuoctogintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-duoctogintuple-vowel-position")
            englishFirstQuattuorsexagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-quattuorsexagintuple-consonant-position")
            englishFirstSexagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-sexagintuple-vowel-position")
            englishFirstUnsexagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-unsexagintuple-vowel-position")
            englishFirstDuosexagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-duosexagintuple-vowel-position")
            englishFirstTresexagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-tresexagintuple-vowel-position")
            englishFirstQuattuorsexagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-quattuorsexagintuple-vowel-position")
            englishFirstQuinsexagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-quinsexagintuple-vowel-position")
            englishLastUnquinquagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-unquinquagintuple-consonant-position")
            englishLastDuquinquagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-duquinquagintuple-consonant-position")
            englishLastTriquinquagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-triquinquagintuple-consonant-position")
            englishLastQuattuorquinquagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-quattuorquinquagintuple-consonant-position")
            englishLastQuinquinquagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-quinquinquagintuple-consonant-position")
            englishLastSexquinquagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-sexquinquagintuple-consonant-position")
            englishLastSeptenquinquagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-septenquinquagintuple-consonant-position")
            englishLastOctoquinquagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-octoquinquagintuple-consonant-position")
            englishLastNovemquinquagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-novemquinquagintuple-consonant-position")
            englishLastSexagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-sexagintuple-consonant-position")
            englishLastUnsexagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-unsexagintuple-consonant-position")
            englishLastDuosexagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-duosexagintuple-consonant-position")
            englishLastTresexagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-tresexagintuple-consonant-position")
            englishLastQuattuorsexagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-quattuorsexagintuple-consonant-position")
            englishLastQuinsexagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-quinsexagintuple-consonant-position")
            englishLastSexsexagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-sexsexagintuple-consonant-position")
            englishLastSeptensexagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-septensexagintuple-consonant-position")
            englishLastOctosexagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-octosexagintuple-consonant-position")
            englishLastNovemsexagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-novemsexagintuple-consonant-position")
            englishLastSeptuagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-septuagintuple-consonant-position")
            englishLastUnseptuagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-unseptuagintuple-consonant-position")
            englishLastDuoseptuagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-duoseptuagintuple-consonant-position")
            englishLastTreseptuagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-treseptuagintuple-consonant-position")
            englishLastQuattuorseptuagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-quattuorseptuagintuple-consonant-position")
            englishLastQuinquaseptuagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-quinquaseptuagintuple-consonant-position")
            englishLastSexaseptuagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-sexaseptuagintuple-consonant-position")
            englishLastSeptenseptuagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-septenseptuagintuple-consonant-position")
            englishLastOctoseptuagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-octoseptuagintuple-consonant-position")
            englishLastNovemseptuagintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-novemseptuagintuple-consonant-position")
            englishLastOctogintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-octogintuple-consonant-position")
            englishLastUnoctogintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-unoctogintuple-consonant-position")
            englishLastDuoctogintupleConsonantPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-duoctogintuple-consonant-position")
            englishFirstUnquinquagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-unquinquagintuple-vowel-position")
            englishFirstDuquinquagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-duquinquagintuple-vowel-position")
            englishFirstTriquinquagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-triquinquagintuple-vowel-position")
            englishFirstQuattuorquinquagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-quattuorquinquagintuple-vowel-position")
            englishFirstQuinquinquagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-quinquinquagintuple-vowel-position")
            englishFirstSexquinquagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-sexquinquagintuple-vowel-position")
            englishFirstSeptenquinquagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-septenquinquagintuple-vowel-position")
            englishFirstOctoquinquagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-octoquinquagintuple-vowel-position")
            englishFirstNovemquinquagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-first-novemquinquagintuple-vowel-position")
            englishLastUnquinquagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-unquinquagintuple-vowel-position")
            englishLastDuquinquagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-duquinquagintuple-vowel-position")
            englishLastTriquinquagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-triquinquagintuple-vowel-position")
            englishLastQuattuorquinquagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-quattuorquinquagintuple-vowel-position")
            englishLastQuinquinquagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-quinquinquagintuple-vowel-position")
            englishLastSexquinquagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-sexquinquagintuple-vowel-position")
            englishLastSeptenquinquagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-septenquinquagintuple-vowel-position")
            englishLastOctoquinquagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-octoquinquagintuple-vowel-position")
            englishLastNovemquinquagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-novemquinquagintuple-vowel-position")
            englishLastSexagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-sexagintuple-vowel-position")
            englishLastUnsexagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-unsexagintuple-vowel-position")
            englishLastDuosexagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-duosexagintuple-vowel-position")
            englishLastTresexagintupleVowelPositionDistributionSection
            .accessibilityIdentifier("wordbook-english-last-tresexagintuple-vowel-position")
            englishLastQuattuorsexagintupleVowelPositionDistributionSection
                .accessibilityIdentifier("wordbook-english-last-quattuorsexagintuple-vowel-position")
            englishLastQuinsexagintupleVowelPositionDistributionSection
                .accessibilityIdentifier("wordbook-english-last-quinsexagintuple-vowel-position")
            englishLastSexsexagintupleVowelPositionDistributionSection
                .accessibilityIdentifier("wordbook-english-last-sexsexagintuple-vowel-position")
            englishLastSeptensexagintupleVowelPositionDistributionSection
                .accessibilityIdentifier("wordbook-english-last-septensexagintuple-vowel-position")
            englishLastOctosexagintupleVowelPositionDistributionSection
                .accessibilityIdentifier("wordbook-english-last-octosexagintuple-vowel-position")
            englishLastNovemsexagintupleVowelPositionDistributionSection
                .accessibilityIdentifier("wordbook-english-last-novemsexagintuple-vowel-position")
            englishLastSeptuagintupleVowelPositionDistributionSection
                .accessibilityIdentifier("wordbook-english-last-septuagintuple-vowel-position")
            .accessibilityIdentifier("wordbook-english-last-duovigintuple-consonant-position")
            .accessibilityIdentifier("wordbook-english-last-unvigintuple-consonant-position")
            .accessibilityIdentifier("wordbook-english-first-unvigintuple-consonant-position")
            .accessibilityIdentifier("wordbook-english-last-vigintuple-vowel-position")
            .accessibilityIdentifier("wordbook-english-first-vigintuple-vowel-position")
            .accessibilityIdentifier("wordbook-english-last-vigintuple-consonant-position")
            .accessibilityIdentifier("wordbook-english-first-vigintuple-consonant-position")
            .accessibilityIdentifier("wordbook-english-last-novemdecuple-vowel-position")
            .accessibilityIdentifier("wordbook-english-first-novemdecuple-vowel-position")
            .accessibilityIdentifier("wordbook-english-last-novemdecuple-consonant-position")
            .accessibilityIdentifier("wordbook-english-first-novemdecuple-consonant-position")
            .accessibilityIdentifier("wordbook-english-last-octodecuple-vowel-position")
            .accessibilityIdentifier("wordbook-english-first-octodecuple-vowel-position")
            .accessibilityIdentifier("wordbook-english-first-octodecuple-consonant-position")
            englishLastUnseptuagintupleVowelPositionDistributionSection
                .accessibilityIdentifier("wordbook-english-last-unseptuagintuple-vowel-position")
            englishLastDuoseptuagintupleVowelPositionDistributionSection
                .accessibilityIdentifier("wordbook-english-last-duoseptuagintuple-vowel-position")
            englishLastTreseptuagintupleVowelPositionDistributionSection
                .accessibilityIdentifier("wordbook-english-last-treseptuagintuple-vowel-position")
            englishLastQuattuorseptuagintupleVowelPositionDistributionSection
                .accessibilityIdentifier("wordbook-english-last-quattuorseptuagintuple-vowel-position")
            englishLastQuinquaseptuagintupleVowelPositionDistributionSection
                .accessibilityIdentifier("wordbook-english-last-quinquaseptuagintuple-vowel-position")
            englishLastSexaseptuagintupleVowelPositionDistributionSection
                .accessibilityIdentifier("wordbook-english-last-sexaseptuagintuple-vowel-position")
            englishLastSeptenseptuagintupleVowelPositionDistributionSection
                .accessibilityIdentifier("wordbook-english-last-septenseptuagintuple-vowel-position")
            englishLastOctoseptuagintupleVowelPositionDistributionSection
                .accessibilityIdentifier("wordbook-english-last-octoseptuagintuple-vowel-position")
            englishLastNovemseptuagintupleVowelPositionDistributionSection
                .accessibilityIdentifier("wordbook-english-last-novemseptuagintuple-vowel-position")
            englishLastOctogintupleVowelPositionDistributionSection
                .accessibilityIdentifier("wordbook-english-last-octogintuple-vowel-position")
            englishLastUnoctogintupleVowelPositionDistributionSection
                .accessibilityIdentifier("wordbook-english-last-unoctogintuple-vowel-position")
        }
        .navigationTitle("复习统计")
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("wordbookStatisticsPage")
        .onAppear {
            now = Date()
            entries = QingjianEngine.shared.wordbookEntries()
            footprint = QingjianEngine.shared.footprint()
        }
    }

    private func valueRow(_ title: String, value: Int, id: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text("\(value)").accessibilityIdentifier(id)
        }
    }

    private static func dateText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年M月d日 HH:mm"
        return formatter.string(from: date)
    }

    private static func weekdayText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 EEE"
        return formatter.string(from: date)
    }

    private static func lastSevenDays(now: Date) -> [(key: String, label: String)] {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日"
        return (0..<7).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset - 6, to: now) else {
                return nil
            }
            return (QingjianEngine.footprintDayKey(date), formatter.string(from: date))
        }
    }

    private static func forecastLabel(_ index: Int, now: Date) -> String {
        switch index {
        case 0: return "已到期（含逾期）"
        case 1: return "明天 \(forecastDate(1, now: now))"
        case 2: return "后天 \(forecastDate(2, now: now))"
        case 7: return "7 天以后"
        default: return forecastDate(index, now: now)
        }
    }

    private static func forecastDate(_ offset: Int, now: Date) -> String {
        let calendar = Calendar.current
        let date = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now)) ?? now
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日"
        return formatter.string(from: date)
    }
}

private struct ActivityShareView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}


/// 生词复习页：到期词排队，卡片先看中文、点卡片翻面看英文+音标，
/// 再点认识/不认识推进间隔。不认识的本轮末尾再出现一次。
/// 无到期词时明说，并给出下一批到期日（有的话）。不推送、不打卡。
struct ReviewView: View {
    private struct UndoStep {
        let snapshot: QingjianEngine.WordbookEntry
        let reviewedAt: Date
        let answer: Answer
        let requeued: Bool
    }

    private enum Answer {
        case known, unknown, mastered
    }

    @Environment(\.dismiss) private var dismiss
    @State private var queue: [QingjianEngine.WordbookEntry] = []
    @State private var index = 0
    @State private var flipped = false
    @State private var knownCount = 0
    @State private var unknownCount = 0
    @State private var masteredCount = 0
    @State private var requeued: Set<String> = []
    @State private var loaded = false
    @State private var nextDueAt: Date?
    @State private var totalCount = 0
    @State private var undoStep: UndoStep?

    private var current: QingjianEngine.WordbookEntry? {
        index < queue.count ? queue[index] : nil
    }

    var body: some View {
        VStack(spacing: 24) {
            if !loaded {
                ProgressView()
            } else if queue.isEmpty {
                emptyState
            } else if let entry = current {
                card(entry)
                undoButton
            } else {
                doneState
            }
        }
        .padding()
        .navigationTitle("生词复习")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            guard !loaded else { return }
            queue = QingjianEngine.shared.wordbookDueEntries()
            totalCount = QingjianEngine.shared.wordbookEntries().count
            nextDueAt = QingjianEngine.shared.wordbookNextDueAt()
            loaded = true
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Text(totalCount == 0 ? "生词本还是空的" : "今天没有到期的生词")
                .font(.title3)
                .accessibilityIdentifier("reviewEmpty")
            Text(totalCount == 0
                 ? "打字时长按候选，点☆收藏译词，收藏后 1 天到期，就能在这里复习。"
                 : nextDueText)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private var nextDueText: String {
        guard let nextDueAt else { return "生词都复习完了，想起来再来翻翻。" }
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日"
        return "下一批 \(f.string(from: nextDueAt)) 到期，到时想起来再翻，不用惦记。"
    }

    private func card(_ entry: QingjianEngine.WordbookEntry) -> some View {
        VStack(spacing: 24) {
            Text("第 \(index + 1) / \(queue.count) 个")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("reviewProgress")
            Button {
                withAnimation(.easeInOut(duration: 0.25)) { flipped.toggle() }
            } label: {
                VStack(spacing: 12) {
                    Text(entry.chinese)
                        .font(.largeTitle)
                        .accessibilityIdentifier("reviewChinese")
                    if flipped {
                        Text(entry.english)
                            .font(.title2)
                            .accessibilityIdentifier("reviewEnglish")
                        if !entry.ipa.isEmpty {
                            Text(entry.ipa)
                                .foregroundStyle(.secondary)
                                .accessibilityIdentifier("reviewIpa")
                        }
                        if !entry.pos.isEmpty {
                            Text(entry.pos)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        Text("先想想英文，点卡片翻面")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 220)
                .background(Color.secondary.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .rotation3DEffect(.degrees(flipped ? 360 : 0),
                                  axis: (x: 0, y: 1, z: 0))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("reviewCard")
            if flipped {
                HStack(spacing: 16) {
                    Button("不认识") { answer(entry, known: false) }
                        .buttonStyle(.bordered)
                        .accessibilityIdentifier("reviewUnknown")
                    Button("认识") { answer(entry, known: true) }
                        .buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("reviewKnown")
                    Button("已掌握") { markMastered(entry) }
                        .buttonStyle(.bordered)
                        .foregroundStyle(.green)
                        .accessibilityIdentifier("reviewMastered")
                }
            }
        }
    }

    private var doneState: some View {
        VStack(spacing: 12) {
            Text("这一轮复习完了")
                .font(.title3)
                .accessibilityIdentifier("reviewDone")
            Text("本轮共答 \(knownCount + unknownCount + masteredCount) 张卡：认识 \(knownCount) 个，不认识 \(unknownCount) 个，已掌握 \(masteredCount) 个。不认识的明天再看，认识的隔得更久再出现，已掌握的不再排队（生词本里长按可改回）。")
                .accessibilityIdentifier("reviewDoneSummary")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("返回") { dismiss() }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("reviewBack")
            undoButton
        }
    }

    @ViewBuilder
    private var undoButton: some View {
        if undoStep != nil {
            Button("撤销上一步", action: undoLastAnswer)
                .buttonStyle(.bordered)
                .accessibilityIdentifier("reviewUndo")
        }
    }

    private func answer(_ entry: QingjianEngine.WordbookEntry, known: Bool) {
        let engine = QingjianEngine.shared
        guard let snapshot = engine.wordbookEntries().first(where: { $0.id == entry.id }) else { return }
        let reviewedAt = Date()
        guard engine.wordbookReview(
            chinese: entry.chinese, english: entry.english, known: known, now: reviewedAt) != nil
        else { return }
        undoStep = UndoStep(snapshot: snapshot, reviewedAt: reviewedAt,
                            answer: known ? .known : .unknown,
                            requeued: !known && !requeued.contains(entry.id))
        if known {
            knownCount += 1
        } else {
            unknownCount += 1
            // 本轮末尾再出现一次（只回炉一次，不循环折磨）
            if !requeued.contains(entry.id) {
                requeued.insert(entry.id)
                queue.append(entry)
            }
        }
        flipped = false
        index += 1
    }

    private func markMastered(_ entry: QingjianEngine.WordbookEntry) {
        let engine = QingjianEngine.shared
        guard let snapshot = engine.wordbookEntries().first(where: { $0.id == entry.id }) else { return }
        let reviewedAt = Date()
        guard engine.wordbookSetMastered(
            chinese: entry.chinese, english: entry.english,
            mastered: true, recordReview: true, now: reviewedAt) != nil else { return }
        undoStep = UndoStep(snapshot: snapshot, reviewedAt: reviewedAt,
                            answer: .mastered, requeued: false)
        masteredCount += 1
        flipped = false
        index += 1
    }

    private func undoLastAnswer() {
        guard let step = undoStep,
              QingjianEngine.shared.wordbookRestore(step.snapshot,
                                                    reviewedAt: step.reviewedAt)
        else { return }
        switch step.answer {
        case .known: knownCount = max(0, knownCount - 1)
        case .unknown: unknownCount = max(0, unknownCount - 1)
        case .mastered: masteredCount = max(0, masteredCount - 1)
        }
        if step.requeued {
            if let requeuedIndex = queue.lastIndex(where: { $0.id == step.snapshot.id }) {
                queue.remove(at: requeuedIndex)
            }
            requeued.remove(step.snapshot.id)
        }
        if index > 0 { index -= 1 }
        if queue.indices.contains(index) { queue[index] = step.snapshot }
        flipped = true
        undoStep = nil
    }
}


/// 个人词库管理页：列表/搜索/添加/编辑/删除/导出导入（TSV）。
/// 文件与键盘共享 App Group，改完键盘下次出现即生效。
struct PersonalGlossaryView: View {
    @State private var entries: [(word: String, english: String)] = []
    @State private var search = ""
    @State private var newWord = ""
    @State private var newEnglish = ""
    @State private var message = ""
    @State private var editing: (word: String, english: String)?
    @State private var editWord = ""
    @State private var editEnglish = ""
    @State private var showPasteImport = false
    @State private var pasteText = ""
    @State private var showFileImport = false

    private var filtered: [(word: String, english: String)] {
        let q = search.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return entries }
        return entries.filter {
            $0.word.contains(q) || $0.english.lowercased().contains(q.lowercased())
        }
    }

    var body: some View {
        Form {
            Section("添加") {
                HStack {
                    TextField("中文词", text: $newWord)
                        .accessibilityIdentifier("manageWordField")
                        .autocorrectionDisabled()
                    TextField("英文", text: $newEnglish)
                        .accessibilityIdentifier("manageEnglishField")
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button("添加") { add() }
                        .accessibilityIdentifier("manageAddButton")
                }
                Text("同词添加会覆盖旧译文。点列表里的条目可编辑或删除。")
                    .font(.footnote)
            }
            Section("全部条目（\(entries.count)）") {
                TextField("搜中文或英文", text: $search)
                    .accessibilityIdentifier("personalSearchField")
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                if entries.isEmpty {
                    Text("还没有个人词条，在上面添加，或从下面导入。")
                        .font(.footnote)
                        .accessibilityIdentifier("manageEmpty")
                } else if filtered.isEmpty {
                    Text("没有搜到「\(search)」")
                        .font(.footnote)
                        .accessibilityIdentifier("manageNoResult")
                }
                ForEach(filtered, id: \.word) { entry in
                    Button {
                        editing = entry
                        editWord = entry.word
                        editEnglish = entry.english
                    } label: {
                        HStack {
                            Text(entry.word)
                                .foregroundStyle(.primary)
                            Spacer()
                            Text(entry.english)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityIdentifier("manageEntry_\(entry.word)")
                }
                .onDelete { offsets in
                    for i in offsets {
                        QingjianEngine.shared.personalRemove(word: filtered[i].word)
                    }
                    refresh()
                }
            }
            Section("导出导入") {
                if !entries.isEmpty {
                    if let url = QingjianEngine.shared.exportFileURL(
                        fileName: "青简个人词库.tsv",
                        text: QingjianEngine.shared.personalExportText()) {
                        ShareLink(item: url, subject: Text("青简个人词库")) {
                            Text("导出 TSV 文件")
                        }
                        .accessibilityIdentifier("personalExportButton")
                    } else {
                        Text("导出文件生成失败（临时目录不可写）。")
                            .font(.footnote)
                    }
                }
                Button("从文件导入 TSV") { showFileImport = true }
                    .accessibilityIdentifier("personalImportFileButton")
                Button("粘贴 TSV 导入") { showPasteImport = true }
                    .accessibilityIdentifier("personalImportPasteButton")
                Text("格式：每行「中文词 + 制表符 + 英文」，# 开头是注释。新词新增、同词不同译文覆盖、完全相同或文件内重复只计数，坏行跳过，导入后报对账拆分。")
                    .font(.footnote)
                if !message.isEmpty {
                    Text(message)
                        .font(.footnote)
                        .accessibilityIdentifier("manageMessage")
                }
            }
        }
        .navigationTitle("个人词库")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { refresh() }
        .sheet(item: Binding(
            get: { editing.map { EditTarget(word: $0.word, english: $0.english) } },
            set: { editing = $0.map { ($0.word, $0.english) } }
        )) { _ in
            editSheet
        }
        .sheet(isPresented: $showPasteImport) {
            pasteImportSheet
        }
        .fileImporter(
            isPresented: $showFileImport,
            allowedContentTypes: [.plainText, .text]
        ) { result in
            switch result {
            case .success(let url):
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                if let text = try? String(contentsOf: url, encoding: .utf8) {
                    importText(text)
                } else {
                    message = "没读上这个文件（要 UTF-8 文本）。"
                }
            case .failure:
                message = "没选上文件。"
            }
        }
    }

    private struct EditTarget: Identifiable {
        var word: String
        var english: String
        var id: String { word }
    }

    private var editSheet: some View {
        NavigationStack {
            Form {
                Section("编辑词条") {
                    TextField("中文词", text: $editWord)
                        .accessibilityIdentifier("editWordField")
                        .autocorrectionDisabled()
                    TextField("英文", text: $editEnglish)
                        .accessibilityIdentifier("editEnglishField")
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                Section {
                    Button("保存", role: .none) { saveEdit() }
                        .accessibilityIdentifier("editSaveButton")
                    Button("删除这条", role: .destructive) { deleteEdit() }
                        .accessibilityIdentifier("editDeleteButton")
                }
            }
            .navigationTitle("编辑词条")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium])
    }

    private var pasteImportSheet: some View {
        NavigationStack {
            Form {
                Section("粘贴 TSV") {
                    TextEditor(text: $pasteText)
                        .frame(minHeight: 160)
                        .accessibilityIdentifier("pasteImportField")
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Text("每行：中文词 + 制表符 + 英文。")
                        .font(.footnote)
                }
                Section {
                    Button("导入") {
                        importText(pasteText)
                        pasteText = ""
                        showPasteImport = false
                    }
                    .accessibilityIdentifier("pasteImportButton")
                }
            }
            .navigationTitle("粘贴导入")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("导入") {
                        importText(pasteText)
                        pasteText = ""
                        showPasteImport = false
                    }
                    .accessibilityIdentifier("pasteImportToolbarButton")
                }
            }
        }
    }

    private func refresh() {
        entries = QingjianEngine.shared.personalEntries()
    }

    private func add() {
        let word = newWord.trimmingCharacters(in: .whitespaces)
        let english = newEnglish.trimmingCharacters(in: .whitespaces)
        guard !word.isEmpty, !english.isEmpty else {
            message = "中文词和英文都要填。"
            return
        }
        if QingjianEngine.shared.personalSet(word: word, english: english) {
            message = "已加：\(word) → \(english)"
            newWord = ""
            newEnglish = ""
            refresh()
        } else {
            message = "没存上：个人词库文件不可写（App Group 不可用时键盘与主 App 不共享）。"
        }
    }

    private func saveEdit() {
        guard let old = editing else { return }
        let word = editWord.trimmingCharacters(in: .whitespaces)
        let english = editEnglish.trimmingCharacters(in: .whitespaces)
        guard !word.isEmpty, !english.isEmpty else {
            message = "中文词和英文都要填。"
            editing = nil
            return
        }
        if word != old.word {
            QingjianEngine.shared.personalRemove(word: old.word)
        }
        if QingjianEngine.shared.personalSet(word: word, english: english) {
            message = "已改：\(word) → \(english)"
        } else {
            message = "没存上：个人词库文件不可写。"
        }
        editing = nil
        refresh()
    }

    private func deleteEdit() {
        guard let old = editing else { return }
        QingjianEngine.shared.personalRemove(word: old.word)
        message = "已删：\(old.word)"
        editing = nil
        refresh()
    }

    private func importText(_ text: String) {
        let r = QingjianEngine.shared.personalImport(text: text)
        message = "导入完成：新增 \(r.added) 条，覆盖 \(r.updated) 条，重复 \(r.duplicates) 条，坏行 \(r.skipped) 行（共 \(r.totalLines) 行，空行/注释 \(r.ignoredLines) 行）"
            + (r.rejectedReason.map { "。\($0)" } ?? "")
        refresh()
    }
}
