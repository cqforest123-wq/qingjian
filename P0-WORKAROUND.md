# 青简 P0 本地变通（仅 mini 上的测量用，不推远端）

问题：仓库根 Cargo.toml 的 [patch.crates-io] 把 cosmic-text 换成
qingjian-team/cosmic-text 的 fork（rev 9cf0d65a，加了 FontSystem::set_optical_size 的 opsz 支持）。
2026-12-05 实测：该 fork 在 GitHub 和 Gitee 上都返回 404，已不存在，cargo 无法解析，
整个 workspace 一个包都编不出来。这是上游仓库的问题，不是 mini 的问题。

变通（只改 mini 本地 clone，不提交、不推送）：
1. 注释掉 [patch.crates-io]，用 crates.io 的 cosmic-text 0.19.0（fork 的基线版本）。
2. 把两处 set_optical_size 调用改成空操作（stock 0.19.0 没有这个方法）：
   - crates/bamboo-slip/src/text/mod.rs:148-149
   - crates/qingjian-render/src/renderer/mod.rs:60
   影响：渲染时不做 opsz 光学字号微调，只影响字形在小字号下的视觉尺寸，
   不影响打字、候选、整句逻辑，也不影响静态库体积的量级。
3. 其余代码一行不动。

恢复方法：上游 fork 恢复后，把这两处改回去、取消注释 patch 即可。
