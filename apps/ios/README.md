# 青简 iOS 拼音-only 版 · P1 骨架

容器 App + 键盘扩展 + Rust 静态库（C ABI），26 键键盘。P1 只做到模拟器验收；
P2 才做拼音核心细节（全拼/简拼/整句/纠错/学习）。

## 目录

- `Qingjian/` — Xcode 工程（`xcodegen generate` 生成，不要手改 `.xcodeproj`）
- `Qingjian/Qingjian/` — 容器 App（最小功能：数据说明、自检、调试输入框）
- `Qingjian/Keyboard/` — 键盘扩展（26 键 + 候选条 + 地球仪键）
- `Qingjian/Shared/` — App 与扩展共用的 Swift 封装 + C ABI 头文件
- `Qingjian/QingjianUITests/` — UI 测试（模拟器验收）
- `core/` — Rust FFI crate `qingjian-ios`（`crate-type = staticlib`）
- `data/` — A 档数据：`dict.qj`（15 MB）+ `lm-top8.qj`（8.1 MB）
- `prebuilt/sim/` — 预编好的模拟器静态库（Xcode 链接用；有 cargo 时预构建脚本会重编）
- `scripts/build-rust-sim.sh` — Xcode 预构建脚本

## 内存含义（P1 模拟器阶段）

两个 `.qj` 都走 mmap（`Dictionary::from_path` / `BigramModel::from_path`），
文件体积 ≠ 常驻：只算被摸过的页。`dict.qj` 15 MB + `lm-top8.qj` 8.1 MB 是
磁盘体积；打字时摸到的工作集要等 P3 在真机上测 `phys_footprint` 才知道。
P1 为求跑通，数据直接打进扩展包内（`Keyboard` target 的 resources），
不走 App Group；App Group 只在 entitlements 里声明，P2 再接共享数据。
注意：`libqingjian_ios.a` 预链接 44 MB 是静态库归档体积（含全部 rlib 与符号），
最终链接会做死码消除，实际进包的更小；扩展真实常驻仍以 P3 真机实测为准。

## 构建

```sh
cd Qingjian && xcodegen generate
xcodebuild -scheme Qingjian -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  CODE_SIGNING_ALLOWED=NO build
```

模拟器验收（UI 测试）：

```sh
xcodebuild -scheme Qingjian -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  CODE_SIGNING_ALLOWED=NO test
```

`testKeyboardEndToEnd`：弹键盘 → 敲 nihao → 首选 `你好` → 点选上屏 →
输入框内容为 `你好` → 地球仪切走。

## 已知限制（P1）

- 只做竖屏；横屏不重排。
- App Group 已声明（`group.com.predestina.qingjian`），但模拟器无签名构建
  无法配给 provision，共享容器 P2 再验；P1 数据在扩展包内。
- 真机弹出测试需要用户的 iPhone，本阶段不做。
- 扩展里字体自检把 `bamboo-slip`（含 cosmic-text 渲染栈）也链进了扩展，
  静态库偏大；P2 若不用 Rust 画候选条，可把该依赖从 FFI crate 摘掉。
- `set_optical_size` 仍为空操作（P0 变通，cosmic-text fork 已 404），
  接受无 opsz；上游恢复后按 `P0-WORKAROUND.md` 恢复。
