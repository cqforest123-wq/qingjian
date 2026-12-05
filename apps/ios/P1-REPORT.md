# 青简 iOS 拼音-only · P1 骨架验收报告（2026-12-05，mini 实测）

## 结论先说

- **P1 骨架验收通过（模拟器）。** `xcodebuild test` 全套 2 个测试通过：
  `testSelfTestInApp`（App 进程内 FFI 自检）+ `testKeyboardEndToEnd`
  （弹键盘 → 敲 nihao → 首选 `你好` → 点选上屏 → 地球仪切走）。
- 截图证据：`P1-验收截图-nihao.png`（模拟器实拍：候选条 `ni'hao 你好 你好好 你好像 你好久 你哈 你 尼 妮`，
  输入框 marked text 为 `ni'hao`，26 键 QWERTY + 地球仪/空格/退格/换行）。
- **真机待用户**：真机弹出、真机 `phys_footprint`（P3）都需要用户的 iPhone，本阶段不做。

## 验收实测（iPhone 18 Pro 模拟器，iOS 27.2）

| 步骤 | 结果 |
|---|---|
| 模拟器弹出青简键盘 | 通过（扩展进程 pid 已起，无崩溃） |
| 敲 `nihao` 出候选 | 通过。拼音行 `ni'hao`；候选前 10：`你好 你好好 你好像 你好久 你哈 你 尼 妮 腻 泥` |
| 点选首选上屏 | 通过。输入框内容变为 `你好` |
| 地球仪切下一个键盘 | 通过。切走后青简的键消失 |
| App 内自检 | 通过。字体自检 + 引擎 nihao 全链路 |
| 宿主冒烟测试 `cargo test -p qingjian-ios` | 4/4 通过（含退格/空格/回车原样上屏、空闲退格返回 0、字体 PingFang 找到） |

## 架构（P1 定的）

- `apps/ios/core/`：Rust FFI crate `qingjian-ios`（`crate-type = staticlib`），
  照 Android `apps/android/core` 的装配接：`Dictionary::from_path(dict.qj)` +
  `Engine::new` + `BigramModel::from_path(lm-top8.qj)`，会话操作照
  `Session::push/select/backspace`（`engine.push/query/commit/take_raw`），不重写引擎。
  C ABI：`qj_create/qj_push/qj_backspace/qj_select/qj_space/qj_commit_raw/qj_is_composing/`
  `qj_preedit/qj_candidate(_count)/qj_last_commit/qj_reset/qj_font_self_test`。
- `apps/ios/Qingjian/`：xcodegen 工程（`project.yml` 为准，`.xcodeproj` 已生成并入版）。
  容器 App（`com.predestina.qingjian`，最小功能：自检 + 调试输入框）+
  键盘扩展（`com.predestina.qingjian.keyboard`，26 键 + 候选条 + 地球仪键）+
  App Group `group.com.predestina.qingjian`（entitlements 已声明）。
- 数据：A 档 `dict.qj`（15 MB）+ `lm-top8.qj`（8.1 MB），打进扩展包内，mmap 读；
  P1 为求跑通不走 App Group；App Group 共享数据是 P2 的事。
- Xcode 预构建脚本 `scripts/build-rust-sim.sh`：有 cargo 时重编静态库，没有时用
  `prebuilt/sim/` 里的预置包（该目录已 gitignore，不入版）。

## iOS 字体模块怎么实现的

- 新增 `crates/bamboo-slip/src/fonts/ios.rs`，`fonts/mod.rs` 加
  `#[cfg(target_os = "ios")] mod ios;` / `use ios as platform;`。
- 路径以 iOS 27.2 模拟器实测为准（`simctl spawn booted ls` 逐项核对）：
  - 界面字体：`/System/Library/Fonts/SFNS.ttf`，回退 `Helvetica.ttc`；
  - 中文：扫 `/System/Library/AssetsV2/com_apple_MobileAsset_Font*` 下的
    `AssetData/PingFang.ttc`（目录名带哈希，与 macOS 同一路），回退
    `FontServices/.../Reserved/PingFangUI.ttc`，再回退 `Hiragino Sans GB.ttc`；
  - Emoji：`/System/Library/Fonts/Apple Color Emoji.ttc`。
- 画不出的文件由现成的 `drawable()` 探针在 `FontLibrary::build` 里自动跳过并落到下一个回退。
- 验证：`cargo check -p qingjian-render --target aarch64-apple-ios-sim` 通过；
  模拟器 App 进程内 `qj_font_self_test()` 实测为
  `families=61 files=6 pingfang=1 ui=System Font`（与宿主 macOS 同值），
  UI 测试已断言 `pingfang=1`。
- `set_optical_size` 仍为空操作（P0 变通，cosmic-text fork 已 404），接受无 opsz。

## 遇到的新问题（都已解决，留档）

1. Rust 2024 版：`#[no_mangle]` 须写 `#[unsafe(no_mangle)]`；裸指针出参须显式生命周期
   （改成 `fn state_mut(p: &*mut State) -> Option<&mut State>`）。
2. mini 非交互 SSH 的 PATH 里没有 cargo：用 `~/.rustup/toolchains/1.96.0-aarch64-apple-darwin/bin`。
3. XcodeGen：`resources:` 不是合法 target 键（会被静默忽略），数据文件须放 `sources:` 里
   并标 `buildPhase: resources`；UI 测试目标类型是 `bundle.ui-testing`。
4. XcodeGen 默认给 App 目标加 `ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon`，空目录会报错；
   已显式置空；App 目标还须 `GENERATE_INFOPLIST_FILE: YES`。
5. UI 测试的坑（iOS 27 中文模拟器）：
   - 设置是 collection view 不是 table，`tables.cells` 永远是 0；且模拟器语言是中文，
     须用中文文案（通用/键盘/添加新键盘）；
   - 行标识匹配不上时点行内文字；`键盘` 有同名重复，改按“包含该文字的行”点；
   - 系统键盘的地球仪键不在 `keyboards` 元素内，是同级的 `app.buttons["Next keyboard"]`，
     单点在模拟器上切不过去，改长按出列表直接选“青简”；
   - 青简是扩展进程的 UI，`app.keyboards` 查不到它（count 为 0），键一律在 App 级查
     （`app.buttons["key_n"]` 等）；候选按钮无输入时 `isHidden`，不存在是正常的。
6. 扩展日志里有一条 UIKit Fault：`Invalid UIScreen coordinate space conversion`
   （rect 为键盘 view 自身尺寸，两个 UIScreen 实例之间换算）。已把 `keyWidth()` 改成优先用
   自己 view 的宽度，但 Fault 仍出现（复测日志仍有，rect 402x254），说明不是我方
   `UIScreen.main` 调用引起的，是系统在扩展进程里安置键盘 view 时的换算问题；
   模拟器上键盘渲染与点按均正常，属无害日志，真机上再看有没有。
7. `XCTAttachment(screenshot:)` 这样加的截图没进 xcresult（manifest 为空），已删掉这段代码；
   截图改走外部 `simctl io screenshot`（本报告配图的来源）。

## 已知限制（P1，不修，等 P2/P3）

- 只做竖屏；横屏不重排。只做拼音打字 + 候选 + 上屏；全拼/简拼/整句/纠错/学习是 P2 的事。
- App Group 已声明但模拟器无签名构建无法配给 provision，共享容器 P2 再验。
- 扩展里字体自检把 `bamboo-slip`（含 cosmic-text 渲染栈）也链进了扩展，
  `libqingjian_ios.a` 预链接 44 MB；最终链接会死码消除，实际进包的更小，
  但 P2 若不用 Rust 画候选条，可把该依赖从 FFI crate 摘掉。
- `prebuilt/sim/libqingjian_ios.a` 不入版（已 gitignore），全新 clone 后首次 Xcode 构建时
  预构建脚本会自动编；没装 cargo 的机器上链接会失败。
- 真机弹出、真机常驻内存（P3）待用户 iPhone。
