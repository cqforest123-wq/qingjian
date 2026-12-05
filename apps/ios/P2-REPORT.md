# P2 报告：拼音核心（全拼、简拼、整句、纠错、学习）

- 日期：2026-12-05
- 环境：mini，Xcode 27.2，Rust 1.96.0，模拟器 iPhone 18 Pro / iOS 27.2
- 数据：A 档 `dict.qj`（15MB）+ `lm-top8.qj`（8.1MB）
- 结论：**P2 通过**。全拼 / 简拼 / 整句 / 纠错 / 学习 / 退格 / 光标，host 测试 7/7、模拟器 UI 测试 6/6（含 P1 回归 2 个）全部通过。

## 做了什么

### Rust FFI（`apps/ios/core/`）

- `lib.rs`：接 `FrequencyLearner`（`qingjian-learning`）；新增
  `qj_create_with_learn_dir(dict, lm, learn_dir)`、
  `qj_flush`、`qj_cursor_left` / `qj_cursor_right` / `qj_cursor`、
  `qj_delete_syllable`（长按退格删一整个音节）。
  `qj_create` 保留为内存学习包装。`State` 记 `cursor`（拼音行里的字符下标，
  由 `query.marked_cursor()` 刷新）。
- `Cargo.toml`：加 `qingjian-learning.workspace = true`。
- `QingjianFFI.h`：上述新函数声明。
- 纠错策略：拼写纠错默认开（`nihoa` 换位 → 你好首选）；模糊音 9 条规则保持全关
  （按用户口音偏好，留给以后做设置项，不在 P2 暴露）。

### Swift（`apps/ios/Qingjian/`）

- `Shared/Engine.swift`：启动时解学习目录——App Group 共享容器
  `group.com.predestina.qingjian/learning` 优先，拿不到（模拟器无签名构建）
  退回本进程 `Application Support/Qingjian/learning`；目录建不出来则传 nil，
  引擎退回只在内存里学。新增 `flush()`、`cursorLeft/Right()`、`cursor`、
  `deleteSyllable()`；暴露 `learnDir` / `appGroupAvailable` 供容器 App 显示。
- `Keyboard/KeyboardViewController.swift`：候选条两侧加 ‹ › 光标键；
  光标不在末尾时拼音行在光标处插可见 `|`；长按退格（0.5 秒）删一整个音节，
  按住每 0.15 秒重复；前缀选词 hold 住时不插文字（`last_commit` 为空时跳过
  `insertText`）；每次成功上屏后 `flush()`，键盘收起时再 `flush()` 一次。
  地球仪键标识改回 `key_globe`（P1 测试用它；P2 初版误写成 `globe`，
  导致 `testKeyboardEndToEnd` 一度失败，已修好重跑通过）。
- `Qingjian/ContentView.swift`：新增「学习数据」区，显示 App Group 是否可用
  与学习目录路径。

## 验收结果

### Host 测试（`apps/ios/core/tests/p2_core.rs`，真数据）

`cargo test -p qingjian-ios --test p2_core`：**7/7 通过**。P1 冒烟
`engine_smoke` 4/4 同样通过。

| 测试 | 断言 | 结果 |
|---|---|---|
| `full_pinyin_sentence` | `zhongguo` 首选 中国；`woxiangqubeijing` 首选 我想去北京，拼音行 `wo'xiang'qu'bei'jing` | 通过 |
| `jianpin` | `wm` 首选 我们；`zg` 含 中国；`zhgr` 首选 这个人；`kaif`（混拼）首选 开发 | 通过 |
| `correction_transposition` | `nihoa` 首选 你好 | 通过 |
| `hold_then_space_commits_sentence` | 选前缀词先 hold（`last_commit` 为空），拼音行变 `我想去bei'jing`；空格后整句 `我想去北京` 一次上屏 | 通过 |
| `learning_promotes_and_persists` | 选一次第 4 位的 你好久 → 再打进前二；`user.tsv` 落盘记下 你好久；新引擎同目录重读仍在前二 | 通过 |
| `learn_dir_fallback_never_crashes` | 学习目录不存在、或是个文件，都建出引擎、正常出候选、不崩 | 通过 |
| `cursor_and_backspace` | 光标左右移、退格删光标前一格、删音节、两端边界不动 | 通过 |

### 模拟器 UI 测试（`xcodebuild test`，iPhone 18 Pro）

**6/6 通过，TEST SUCCEEDED**（总用时约 297 秒）。P1 的 2 个回归用例也全过。

| 测试 | 内容 | 用时 |
|---|---|---|
| `testSelfTestInApp`（P1） | 容器 App 内字体自检 + nihao 上屏 | 10 秒 |
| `testKeyboardEndToEnd`（P1） | 真键盘敲 nihao → 首选 你好 → 上屏 → 地球仪切走 | 50 秒 |
| `testLearnDirInfoInApp`（P2） | 容器 App 显示学习目录（App Group 不可用、退回 Application Support） | 7 秒 |
| `testP2SentenceJianpinCorrection`（P2） | 真键盘：整句 `woxiangqubeijing` → 我想去北京；简拼 `wm` → 我们；纠错 `nihoa` → 你好；光标左移拼音行出 `\|`，右移消失 | 57 秒 |
| `testP2LongPressBackspace`（P2） | 真键盘：敲 `nihao`，长按退格 0.6 秒删掉 `hao` 音节剩 `ni`，补回后上屏 你好 | 44 秒 |
| `testP2StressTyping`（P2） | 连续打字 10 轮（整句 + nihao 各 10 次），场内容完整、键盘始终在（未 jetsam 切回） | 128 秒 |

### 30 分钟连续打字

- **模拟器代用通过**：`testP2StressTyping` 10 轮（20 次上屏、约 140 次按键，
  128 秒）键盘始终存活、场内容完整、无卡死。每次上屏都 `flush()` 落盘，
  未观察到可感知的卡顿。
- **真机 30 分钟 + 常驻内存（phys_footprint）仍需用户 iPhone，P3 做。**
  模拟器不执行 jetsam，无法代替真机验证。

### 学习（端到端，模拟器真键盘）

- 扩展进程在模拟器里确实把学习写到了磁盘：
  `…/PluginKitPlugin/…/Library/Application Support/Qingjian/learning/user.tsv`
  （UI 测试跑完后实测）：
  ```
  # 青简用户词频：词\t选择次数
  你好	26
  我想去北京	22
  我们	2
  ```
  次数与 UI 测试的选词次数一致（stress 两轮各 10 次 + 其余用例），
  证明选词 → 记录 → flush → 落盘整条链路在真键盘进程里通了。

## 瘦身评估：结论——保留 bamboo-slip，不摘

- Release 静态库 `prebuilt/sim/libqingjian_ios.a` = **47.4MB**（45M）。
  渲染栈（bamboo-slip + cosmic-text + tiny-skia + ttf-parser + skrifa + swash
  + harfrust + read-fonts + usvg + kurbo + bamboo-slip-i18n）合计
  **12.4MB，约 26%**。最大头是 `read_fonts` 3.4MB、`skrifa` 2.5MB、
  `swash` 1.3MB、`harfrust` 1.2MB、`bamboo_slip` 1.0MB、`cosmic_text` 0.8MB。
  （P2 加 `qingjian-learning` 0.9MB 后，.a 从 46.2MB 涨到 47.4MB。）
- 关键点：**30MB 预算量的是常驻内存（phys_footprint），不是安装包大小。**
  扩展进程里只有 `qj_font_self_test` 会调 bamboo-slip，而扩展从不调它
  （只有容器 App 的自检调）；渲染栈的代码页在扩展里永远不被触碰，
  不计入常驻内存。摘掉它只能省约 12MB 安装包，对 30MB 预算**零帮助**。
- 保留的理由：字体自检有诊断价值（证明 iOS 字体路径通，P1 已实测），
  容器 App 在用；摘掉要重写字体路径检查 + 改 UI 测试，收益为零。
- 真机常驻内存仍是 P3 的事：若实测超 30MB，先看 dict/LM 的 mmap 触碰页
  与核心代码，再考虑动渲染栈。

## App Group 验证

- **模拟器（无签名构建）：App Group 不可用，已确认。**
  `containerURL(forSecurityApplicationGroupIdentifier:)` 返回 nil；
  模拟器里所有 App Group 容器中均无 `learning` 目录 / `user.tsv`。
- 兜底生效：容器 App 与键盘扩展各自在本进程
  `Library/Application Support/Qingjian/learning` 建目录、读写正常，
  不崩。**两进程在模拟器里各学各的，不共享**——这是无签名构建的固有限制，
  不是 bug。
- **真机（签名构建）上 App Group 是否真正共享，需用户 iPhone 验证，P3 做。**
  代码已按共享容器优先写好，真机上两进程应读同一份 `user.tsv`。

## 遇到的问题

1. **Release 构建链接失败（P1 遗留，非 P2 回归）。**
   `xcodebuild -configuration Release` 在 x86_64 切片链接失败：
   `ld: symbol(s) not found for architecture x86_64`（`_qj_select`、`_qj_space` 等）。
   原因：`scripts/build-rust-sim.sh` 只给 `aarch64-apple-ios-sim`（arm64）编
   静态库；Debug 只编当前架构（arm64）所以能过，Release 要编 arm64 + x86_64
   双架构，x86_64 那份没有。修法（二选一）：脚本再给 `x86_64-apple-ios-sim`
   编一份后 `lipo` 合并；或 Release 只留 arm64。P2 未动它，留给 P3 / 发版前处理。
2. **地球仪键标识**：P2 初版把标识写成 `globe`，P1 测试找 `key_globe`，
   `testKeyboardEndToEnd` 一度失败。已改回 `key_globe`，重跑 6/6 通过。
3. **纠错后拼音行显示小毛病（不阻塞）**：`nihoa` 纠回 你好 后，
   拼音行显示 `ni'hoaao`（纠错后的残留分段），候选本身是对的。
   引擎 `marked_text` 在纠错输入下的分段渲染问题，留待以后修。
4. **简拼排序是数据特性，不是 bug**：`zhgr` 首选 这个人（中国人 不在前 10），
   两词首字母相同（zh-g-r），排名由词频/LM 定；`zg` 里 中国 在列。

## 待推

- 本地 3 笔，未推（mini 推不上去，等用户把 mini 的 SSH 公钥加到 GitHub）：
  `9364791`（P0）、`a386fd6`（P1）、P2 commit（本地 HEAD，最新一笔）。
  （报告里不写 P2 自身的 hash——写进去 amend 后 hash 会变，永远对不上。）
- 远端仍是 `729ecba`。

## 下一步（P3，真机）

- 用户 iPhone 上：真机弹键盘、30 分钟连续打字 + phys_footprint 实测、
  App Group 跨进程共享验证（App 里学的词，键盘里能排前）。
- Release x86_64 链接问题（见上第 1 条）发版前修掉。
- 纠错后拼音行 `ni'hoaao` 显示问题可顺手修。
