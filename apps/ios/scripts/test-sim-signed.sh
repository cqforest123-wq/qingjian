#!/bin/zsh
# 模拟器 UI 测试必须带签名跑：CODE_SIGNING_ALLOWED=NO 会剥掉 entitlements，
# App Group（group.com.predestina.qingjian）不共享，主 App 加的短语/词库/
# 剪贴板键盘扩展都看不到（2026-12-15 实证：无签名短语测试必挂，
# 签名构建同测试通过）。本脚本走 build 钥匙串签名配方跑全套 UI 测试，
# 额外参数透传给 xcodebuild（如 -only-testing:...）。
set -e
export DEVELOPER_DIR=${DEVELOPER_DIR:-/Volumes/1T/Xcode.app/Contents/Developer}
export PATH=$HOME/.cargo/bin:/usr/local/bin:/opt/homebrew/bin:$PATH
export https_proxy=${https_proxy:-http://127.0.0.1:7890}
export http_proxy=${http_proxy:-http://127.0.0.1:7890}
SIM_ID=${QINGJIAN_SIM_ID:-F250E532-DB3A-4B1B-9D7F-A004BB53771F}
while ! mkdir /tmp/signing.lock 2>/dev/null; do sleep 5; done
trap 'rmdir /tmp/signing.lock; security list-keychains -d user -s ~/Library/Keychains/build.keychain-db ~/Library/Keychains/login.keychain-db; xcrun simctl shutdown "$SIM_ID" 2>/dev/null || true' EXIT
security list-keychains -d user -s ~/Library/Keychains/build.keychain-db
security unlock-keychain -p "$(cat ~/.spa/build-keychain.pass)" ~/Library/Keychains/build.keychain-db
cd "$(dirname "$0")/../Qingjian"
xcodebuild -scheme Qingjian \
  -destination "platform=iOS Simulator,id=$SIM_ID" \
  -allowProvisioningUpdates "$@" test
