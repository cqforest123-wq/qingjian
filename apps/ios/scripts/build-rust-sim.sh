#!/bin/bash
# 编 Rust 静态库（release）。按 Xcode 的 PLATFORM_NAME 选目标：
# iphoneos -> aarch64-apple-ios -> prebuilt/device/
# 其他（模拟器）-> aarch64-apple-ios-sim -> prebuilt/sim/
# 只编 arm64：Rust 1.96 已无 x86_64-apple-ios-sim 目标（rustup target add 会报
# toolchain 不支持）；模拟器的 x86_64 由 project.yml 的 EXCLUDED_ARCHS 排除，
# 全员 Apple Silicon 机器，不影响使用。
# Xcode 预构建脚本调用；cargo 不可用或构建失败时保留预置的 .a，不让 Xcode 构建挂掉。
# mini 专属：/Volumes/1T/.cargo 存在时才走 FlClash 代理与该 CARGO_HOME；其他机器用默认 cargo。
set -u
REPO_DIR="$(cd "$(dirname "$0")/../../.." && pwd)"
if [ "${PLATFORM_NAME:-iphonesimulator}" = "iphoneos" ]; then
  RUST_TARGET=aarch64-apple-ios
  LIB_DIR=device
else
  RUST_TARGET=aarch64-apple-ios-sim
  LIB_DIR=sim
fi
LIB_SRC="$REPO_DIR/target/$RUST_TARGET/release/libqingjian_ios.a"
LIB_DST="$(cd "$(dirname "$0")/.." && pwd)/prebuilt/$LIB_DIR/libqingjian_ios.a"
if [ -d /Volumes/1T/.cargo ]; then
  export CARGO_HOME=/Volumes/1T/.cargo
  export https_proxy=http://127.0.0.1:7890 http_proxy=http://127.0.0.1:7890
  export CARGO_NET_GIT_FETCH_WITH_CLI=true
fi
export PATH="$HOME/.rustup/toolchains/1.96.0-aarch64-apple-darwin/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
if ! command -v cargo >/dev/null 2>&1; then
  echo "qingjian-ios: 未找到 cargo，用预置静态库 $LIB_DST"
  exit 0
fi
if cargo build -p qingjian-ios --target "$RUST_TARGET" --release --manifest-path "$REPO_DIR/Cargo.toml"; then
  mkdir -p "$(dirname "$LIB_DST")"
  cp "$LIB_SRC" "$LIB_DST"
  echo "qingjian-ios: 静态库已更新 ($RUST_TARGET)"
else
  echo "warning: cargo 构建失败，用预置静态库（若不存在则链接会失败）"
  exit 0
fi
