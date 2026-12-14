# 青简 iOS 版 · 0.3.22 界面原生化与英文常显

容器 App + 键盘扩展 + Rust 静态库（C ABI），26 键键盘。P2 拼音核心
（全拼/简拼/整句/纠错/学习/退格/光标）已完成；0.2.0 接入译词
（候选下显示英文释义、点译词上屏英文，主 App 可关）、中/英切换、
123 数字页、符号页、Shift 大写（中文模式 Shift 切英文大写）与 App 图标。
译词表 `glossary-en.qj`（15 MB）与词库/语言模型同走 mmap 零拷贝，
只算被摸过的页。

0.3.0 译词二期：长按候选出详情面板，全部释义（词库最多两条，样本
常用词约 28% 有第二条）带词性与英文音标，点哪条上屏哪条英文；音标
来自随包 `english-ipa.qj`（4.4 MB，mmap，单条英文词才标）。个人词库：
主 App 增删中文→英文词条，存 App Group 学习目录 `user-glossary-en.tsv`
（引擎 `PersonalGlossary`/`LayeredTranslator`，个人优先于随包表），
键盘每次出现重读。键盘收起时清未上屏组句，避免扩展常驻拼出重复词。

0.3.8 例句：长按详情给英文译词配 Tatoeba 中英例句对（随包
`examples-en.qj` 0.78 MB，8,993 条覆盖 8,673 个中文词，mmap 首次看详情
懒装；CC BY 2.0 FR，署名在主 App「数据来源」与 .qj 元数据）。生成：
`tools/corpus/examples_en.py`（ManyThings cmn-eng 句对繁转简后按
「中文句含词 + 英文句含译词词形」匹配 glossary-en）→
`dict-convert pack examples`。查不到例句如实标注暂无，不编造。

0.3.9 生词本支持 TSV 与 Anki 制表符导出，包含释义、音标、词性、真实匹配的
Tatoeba 例句、收藏日期与复习信息；导出保留 CC BY 2.0 FR 署名。新增复习统计，
按档位、到期状态和近 7 天收藏时间直接汇总生词本现有记录，不记录连续打卡。

0.3.10 增加每日一词和学习足迹。每日一词优先从生词本中未掌握或已到期的条目按
本地日期确定性轮换；没有这类条目时，从随包英文释义词库按日期索引取词。同一日期
和同一生词本状态会得到同一条词，不使用随机数或网络。音标与例句仅在随包数据有真实
记录时显示；没有例句就不显示。

学习足迹写入学习目录的 `learning-footprint.json`，统计累计数和近 7 天汇总。查词数
只计主 App 内主动查看每日一词；键盘扩展内长按候选查词不计入。收藏与复习统计成功
写入的动作。数据仅本地保存，无推送、无连续打卡。

0.3.11 新增键盘外观设置：主题可跟随系统、浅色或深色，按键高度为 42 / 48 / 54 pt，
按键间距为 1 / 2 / 4 pt。设置写入 App Group `group.com.predestina.qingjian` 的共享
UserDefaults，键名为 `keyboardTheme`、`keyboardHeight`、`keyboardSpacing`。主 App 提供实时
预览；键盘每次出现时读取。共享容器不可用或偏好无法写入时使用跟随系统、标准高度、标准间距，
主 App 会显示保存失败提示。

0.3.12 新增模糊音开关，可分别设置平翘舌、鼻音等九组读音；设置在主 App 与键盘间共享，
精确拼音候选仍优先。

0.3.13 新增双拼方案：全拼之外可选小鹤、自然码、智能ABC、小浪、首道、拼音加加
（编号存 App Group 共享 defaults 的 `shuangpinScheme`，键盘每次出现时同步，改后即时
重查）。微软、搜狗、紫光三套的 ing 在 `;` 键上，iOS 26 键键盘组句中打不出分号，
不在 iOS 提供；引擎九套齐全，桌面端可用。

0.3.14 新增简繁输出：简体、繁体（台湾）、繁体（香港）、繁体（通用）四档
（编号存 App Group 共享 defaults 的 `traditionalVariant`，键盘每次出现时同步，
改后即时重查）。转换只发生在候选出 Core 时（引擎 OpenCC s2tw / s2hk / s2t），
只换字形不换用语；词库与学习数据仍是简体，改回简体后已学到的照样管用。

0.3.15 符号页分类扩充：123 页点 #+= 进符号页，分常用、标点、数学、货币、
箭头、其他六类（中文标点在标点类最前面，此前符号页只有一页西文符号、
连，。？！都没有）。常用页按使用次数置顶（同次数最近用的在前，
记录存 App Group 共享 defaults 的 `symbolUsage`，只存符号与次数/时间、
不存上下文；没用过时给默认中文常用标点），上次停留的分类存
`symbolCategory`，重进符号页回到原分类。主 App「符号页」一节可清除
常用记录。手写与笔画暂不提供：引擎没有手写识别模型与笔画数据，
硬凑入口只会误认，评估结论写在主 App 同节。

0.3.16 剪贴板历史：键盘底部「剪贴」打开面板，条目新的在前，点一条上屏、
✕ 删单条、标题行可清空。收录口径（如实）：键盘扩展读系统剪贴板必须开
「允许完全访问」（设置 → 通用 → 键盘 → 键盘 → 青简），没开时不收录、
面板明说原因，已收录的仍可点选上屏；键盘出现或打开面板时、且剪贴板
changeCount 变过才读一次。只收纯文本、单条不超过 2000 字（超长整条不收、
不截断）、最多 50 条，存 App Group 共享 defaults 的 `clipboardHistory`，
只存本机不联网。验证码/密码复制过也会被收录，主 App「剪贴板历史」一节
可关收录（`clipboardHistoryEnabled`，关掉只停收录）或一键清空。

0.3.17 常用短语：主 App「常用短语」一节添加整句原文（地址、问候、
固定回复），键盘底部点「短语」打开面板、点一条整句上屏并回原模式，
面板 ✕ 删单条、主 App 左滑也可删。存 App Group 共享 defaults 的
`commonPhrases`，最多 100 条、单条不超过 500 字（超长整条不收、
不截断），重复添加明说拒绝，只存本机不联网。不用「允许完全访问」
（不读系统剪贴板）。与个人词库的区别：个人词库是中文词→英文译文、
打拼音时进候选译词；常用短语是整句原文、不参与拼音候选。

0.3.18 候选排序学习管理：学习本身此前已有（引擎 `FrequencyLearner`，
选过的候选记次数、同一拼音下选过的词下次排前面、上下文 n-gram 与
自造词一起参与排序，落盘学习目录 `user.tsv` 等表，只存本机）。
本版补用户可见的管理面：主 App「候选排序学习」一节显示已学条数
（词/拼音选择/上下文/自造词/其他，读各表数据行对账，侧车不重复计）、
学习开关（`candidateLearningEnabled`，默认开；关后不再记新选择、
已学的仍参与排序，引擎 `qj_set_learning`）与一键清零（确认框，
`qj_clear_learning` 清内存各表并落盘空表，个人词库/生词本/短语/
剪贴板历史不动；清零代次 `candidateLearningGeneration` +1，键盘
下次出现时清自己内存里的旧表，免得落盘写回）。完全访问口径（如实）：
学习不用完全访问也能记，但学习目录在 App Group 共享容器，没开
「允许完全访问」的键盘进不了共享容器、只能在自己沙盒里学，主 App
的条数/开关/清零只作用于共享目录那份，节内文案明说。

0.3.19 键盘高度与布局：在 0.3.11 外观设置上扩充——按键高度五档
（特紧凑 36 / 紧凑 42 / 标准 48 / 舒适 54 / 特舒适 60 pt，原三档
rawValue 不变、旧设置原样读回）；新增按键布局 `keyboardLayout`
三档：标准（齐宽）、空格加宽（底部地球仪/123/中英/剪贴/短语/
换行键收窄，空格变宽）、二行缩进（asdf 行左右各缩进约半个键宽，
按键盘宽度算，键宽与第一行接近）。布局只影响字母页第二行与底部
功能键宽度，数字/符号/剪贴/短语面板不变。主 App 预览即时反映
高度、间距、布局（底部键宽等比缩放贴合列表宽度）并报键盘总高
估算（候选栏 + 四行 + 6 份间距）；键盘每次出现时读取应用。
共享容器不可用时回落标准高度/间距/布局，主 App 明说保存失败。

0.3.20 生词复习标记掌握：复习卡（到期队列、点卡翻面看英文+音标+
词性）翻面后除认识/不认识外可点「已掌握」——条目加 `mastered`
标记（生词本 TSV 第 8 列 1/0，旧 5/7 列文件缺列按未掌握读、写回
补齐），掌握后退出到期队列与每日一词候选，复习统计单列已掌握
（总数 = 到期 + 未到期 + 已掌握，档位分布仍合计总数），导出
TSV/Anki 多一列「已掌握」。生词本列表显示已掌握徽章，长按条目
可标记/取消；取消后到期时间不改、按原时间重新排队。复习卡标记
计一次复习足迹，列表里改不计。本轮完成页报共答卡数与认识/
不认识/已掌握拆分（不认识回炉的卡重复计数，与共答对账）。

0.3.21 词库导入导出：生词本新增文件/粘贴导入，只认自家导出格式
（TSV 表头行或 Anki `#columns:` 表头，没表头整份拒绝）；数据行须
9 列（旧导出）或 10 列，导出转义（\\ \t \r \n）导入时还原，
例句两列不存（按词现查随包表）。新词连收藏日期/档位/到期/已掌握
进来，已有（中文+英文，英文不分大小写）与文件内重复只计数不覆盖，
本机进度不被冲掉；一次落盘，失败新增改记坏行。个人词库导入同样
报对账（新增/覆盖/重复/坏行/空行注释，总行数 = 各拆分之和，
`GlossaryImportReport.reconciles`）。两边导出改临时目录真 .tsv
文件分享。Anki `#columns:` 表头补齐「已掌握」列（此前行 10 列、
表头只列 9 列）。

## 目录

- `Qingjian/` — Xcode 工程（`xcodegen generate` 生成，不要手改 `.xcodeproj`）
- `Qingjian/Qingjian/` — 容器 App（最小功能：数据说明、自检、调试输入框、学习目录查看）
- `Qingjian/Keyboard/` — 键盘扩展（26 键 + 候选条 + 光标键 + 地球仪键 + 长按删音节）
- `Qingjian/Shared/` — App 与扩展共用的 Swift 封装、键盘主题/尺寸定义 + C ABI 头文件
- `Qingjian/QingjianUITests/` — UI 测试（模拟器验收）
- `core/` — Rust FFI crate `qingjian-ios`（`crate-type = staticlib`）
- `core/tests/p2_core.rs` — P2 host 测试（真数据，全拼/简拼/整句/纠错/学习/光标）
- `data/` — A 档数据：`dict.qj`（15 MB）+ `lm-top8.qj`（8.1 MB）+ `glossary-en.qj`（15 MB 译词表）+ `english-ipa.qj`（4.4 MB 音标表）+ `examples-en.qj`（0.78 MB 例句表）
- `prebuilt/sim/` — 预编好的模拟器静态库（Xcode 链接用；有 cargo 时预构建脚本会重编）
- `scripts/build-rust-sim.sh` — Xcode 预构建脚本

## 内存含义（P1 模拟器阶段）

两个 `.qj` 都走 mmap（`Dictionary::from_path` / `BigramModel::from_path`），
文件体积 ≠ 常驻：只算被摸过的页。`dict.qj` 15 MB + `lm-top8.qj` 8.1 MB 是
磁盘体积；打字时摸到的工作集要等 P3 在真机上测 `phys_footprint` 才知道。
P1 为求跑通，数据直接打进扩展包内（`Keyboard` target 的 resources），
不走 App Group；App Group 只在 entitlements 里声明，P2 再接共享数据。
注意：`libqingjian_ios.a` 预链接 47.4 MB 是静态库归档体积（含全部 rlib 与符号），
最终链接会做死码消除，实际进包的更小；扩展真实常驻仍以 P3 真机实测为准。

## 瘦身评估（P2 结论：保留 bamboo-slip）

渲染栈（bamboo-slip + cosmic-text + tiny-skia + ttf-parser + skrifa + swash
+ harfrust + read-fonts + usvg + kurbo + bamboo-slip-i18n）合计约 12.4MB，
占静态库 26%。但 30MB 预算量的是常驻内存（phys_footprint），不是安装包大小：
扩展里只有 `qj_font_self_test` 会调 bamboo-slip，扩展从不调它（只有容器 App
的自检调），渲染栈代码页在扩展里永远不被触碰，不计入常驻内存。摘掉只能省
安装包，对 30MB 预算零帮助，故保留。详见 `P2-REPORT.md`。

## 构建

```sh
cd Qingjian && xcodegen generate
xcodebuild -scheme Qingjian -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  CODE_SIGNING_ALLOWED=NO build
```

模拟器验收（UI 测试）必须带签名跑（脚本走 build 钥匙串配方）：

```sh
apps/ios/scripts/test-sim-signed.sh
# 只跑一条：apps/ios/scripts/test-sim-signed.sh -only-testing:QingjianUITests/QingjianUITests/testPhraseLibraryAddInsertAndDelete
```

无签名（`CODE_SIGNING_ALLOWED=NO`）会剥掉 entitlements，App Group 不共享：
主 App 写入的短语/词库/剪贴板，键盘扩展读不到，相关 UI 测试必挂
（2026-12-15 实证：短语测试无签名挂、签名过）。

`testKeyboardEndToEnd`：弹键盘 → 敲 nihao → 首选 `你好` → 点选上屏 →
输入框内容为 `你好` → 地球仪切走。P2 新增：整句/简拼/纠错/光标/长按删音节/
连续打字压力（`testP2*`）。

## 已知限制（P2）

- 只做竖屏；横屏不重排。
- App Group（`group.com.predestina.qingjian`）在签名构建下模拟器可用
  （2026-12-15 短语 UI 测试实证主 App→键盘扩展共享）；无签名构建
  entitlements 被剥、退回各进程自己的存储，不共享。真机共享待装机验证。
- 真机弹出测试、30 分钟连续打字、常驻内存（phys_footprint）需要用户的 iPhone，P3 做。
- **Release 构建链接失败（P1 遗留）**：`xcodebuild -configuration Release`
  在 x86_64 切片链接失败（`_qj_select` 等符号找不到），因
  `scripts/build-rust-sim.sh` 只给 `aarch64-apple-ios-sim` 编静态库，
  Release 要编 arm64 + x86_64 双架构。修法：脚本再编 x86_64 后 `lipo` 合并，
  或 Release 只留 arm64。发版前处理。
- 纠错后拼音行显示小毛病：`nihoa` 纠回 你好 后拼音行显示 `ni'hoaao`
  （候选本身是对的），引擎 `marked_text` 在纠错输入下的分段渲染问题，待修。
- `set_optical_size` 仍为空操作（P0 变通，cosmic-text fork 已 404），
  接受无 opsz；上游恢复后按 `P0-WORKAROUND.md` 恢复。
