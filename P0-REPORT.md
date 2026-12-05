# 青简 iOS 拼音-only · P0 测量报告（2026-12-05，mini 上实测）

## 结论先说

- **A 档（lm.qj 重裁到 5–10MB）：Go。** top-8 裁剪后文件 8.1MB（在 5–10MB 目标内），
  top-1/top-3/top-5 首选准确率与裁剪前完全相同（9.04% / 21.81% / 27.13%），
  只是低频续词的覆盖收窄（missing 从 69 → 118/188 对）。
- **但 P0 发现两个上游/架构问题，P1 必须先解决才能往下走：**
  1. `qingjian-team/cosmic-text` fork 在 GitHub 和 Gitee 上都 404，已不存在，仓库原样编不出来。
  2. `bamboo-slip` 没有 iOS 的字体平台模块（无 `#[cfg(target_os = "ios")]`），`qingjian-render` 编不到 iOS 目标。
- **常驻内存 ≤30MB 不能在 P0 下定论。** 静态库体积已量到（见下），但扩展真实常驻要等 P1 搭出键盘扩展、在真机上测 phys_footprint 才能确认。

## 1. 静态库体积（release，aarch64-apple-ios-sim；render 为 macOS 代理值）

| crate | release .rlib | 说明 |
|---|---|---|
| qingjian-core | 10 MB | 拼音引擎 + 整句词图 + Viterbi |
| qingjian-lm | 365 KB | bigram 模型加载 |
| qingjian-dictionary | 1.6 MB | 词库加载 |
| qingjian-format | 645 KB | .qj 容器格式 |
| qingjian-code | 41 KB | 编码 |
| qingjian-render | 8.0 MB | macOS 代理值（iOS 编不出来，见问题 2） |
| bamboo-slip | 3.3 MB | macOS 代理值，渲染引擎 |

注意：.rlib 是单 crate 编译产物（含未被引用的函数），最终链接时会做死码消除，实际进包的体积会更小。
上面不是把 323MB 的 deps 全加起来（那里面有重复版本和不会进扩展的依赖）。

## 2. 真实数据文件（按 lock 文件拉取，SHA-256 已校验）

| 文件 | 实测 | 方案里的旧数字 | 备注 |
|---|---|---|---|
| dict.qj | 15 MB | 3 MB / 8.7 万条 | **实测是 5 倍**，方案数字过时了；mmap，只算被摸过的页 |
| lm.qj | 43 MB（44,806,288 字节） | 29–44 MB | 取 44MB 那档；词 139,403，bigram 4,914,205 |
| lm.qj 分节 | WORDS 1.1MB / ENTR 1.6MB / HASH 2.0MB / OFFS 0.5MB / SUCC 39.3MB | — | 后继表 SUCC 占 88%，裁剪就裁它 |

## 3. A 档裁剪（工具：tools/lm-trim，本地专用，不提交）

每词只留计数最高的 top-K 个后继（段内仍按词编号升序，保证二分查找不变），重写 lm.qj。

| top-K | bigram 对数 | 文件 | 首选准确率（50 句手写测试集，188 对） |
|---|---|---|---|
| 不裁（原文件） | 4,914,205 | 43 MB | top1 9.04% / top3 21.81% / top5 27.13%，missing 69 |
| top-8 | 375,612（7.6%） | **8.1 MB** | top1 9.04% / top3 21.81% / top5 27.13%，missing 118 |
| top-16 | 593,556（12.1%） | 9.8 MB | 同上，missing 91 |
| top-32 | 902,230（18.4%） | 12.1 MB | 同上，missing 78 |

- 推荐 A 档用 **top-8，文件 8.1MB**，在 5–10MB 目标内，首选准确率零损失。
- top-1 绝对值偏低（9%）是因为评测方法是“纯 bigram、无拼音约束下猜下一个词”，比真实输入法（有拼音约束 + 整句 Viterbi）难得多；
  关键是裁剪前后**相对值不变**，不是绝对值。
- missing 增加（69→118）的意思是：一些低频续词被裁掉了，极端情况下个别长句的冷门续词可能排不上；
  但 top-5 内的词一个没少，首选不受影响。

裁剪产物：/Volumes/1T/lm-top8.qj（8.1MB，A 档候选）、lm-top16.qj、lm-top32.qj。
评测句：tools/lm-trim/data/test-sentences.txt（50 句手写，仅用于裁剪前后对比，非真实语料）。

## 4. P0 发现的问题（P1 前置）

### 问题 1：cosmic-text fork 已消失（上游问题）
- 根 Cargo.toml 的 `[patch.crates-io]` 把 cosmic-text 换成 `github.com/qingjian-team/cosmic-text`（rev 9cf0d65a，加了 `FontSystem::set_optical_size` 的 opsz 支持）。
- 2026-12-05 实测：该 fork 在 GitHub 和 Gitee 上都返回 404，cargo 无法解析，仓库原样一个包都编不出来。
- P0 变通（仅 mini 本地，未提交）：注释掉 patch，用 crates.io 的 cosmic-text 0.19.0；
  把 `bamboo-slip/src/text/mod.rs` 的 `set_optical_size` 改成空操作（只影响小字号光学尺寸微调，不影响打字/候选/整句）。
  恢复方法见 /Volumes/1T/P0-WORKAROUND.md；备份在 Cargo.toml.orig-p0、mod.rs.orig-p0。
- 长期：要么等上游恢复 fork，要么把 opsz 支持做到别处，要么接受不用 opsz（视觉微差）。

### 问题 2：bamboo-slip 没有 iOS 字体平台模块（架构缺口）
- `bamboo-slip/src/fonts/mod.rs` 的 `platform` 只在 windows / android / linux / freebsd / macos 下有对应模块，
  没有 `#[cfg(target_os = "ios")]` 分支，`qingjian-render` 编到 aarch64-apple-ios-sim 时报
  `cannot find module or crate platform`。
- 也就是说渲染栈还没写过 iOS 的字体加载路径（iOS 上 PingFang SC / Apple Color Emoji 从哪里读、怎么 mmap）。
  这是 P1 骨架阶段要补的一块，不是 P0 能量出来的。

## 5. 环境与复现

- mini：Xcode 27.2；Rust 1.96.0（按 rust-toolchain.toml），经 Homebrew rustup 装；iOS target 已加。
- mini 直连外网不通，走 FlClash 系统代理 127.0.0.1:7890（git/cargo 均须设 https_proxy/http_proxy；cargo 的 git 依赖须开 CARGO_NET_GIT_FETCH_WITH_CLI=true）。
- 仓库与构建全在 /Volumes/1T/qingjian（系统盘只剩约 10Gi，勿用）；CARGO_HOME=/Volumes/1T/.cargo。
- 远端 fork：cqforest123-wq/qingjian，main，729ecba（与方案基线一致）。
- 本地改动（未提交、未推送）：Cargo.toml（注释 patch、加 lm-trim 成员）、Cargo.lock（随 patch 变）、
  crates/bamboo-slip/src/text/mod.rs（set_optical_size 空操作）、新增 tools/lm-trim/ 与本报告。
