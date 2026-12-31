#!/usr/bin/env bash
# CA Lite macOS 一键构建脚本：生成未签名 IPA
# 用法: bash build_ipa.sh
set -euo pipefail

cd "$(dirname "$0")"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "此脚本需要 macOS + Xcode（当前系统: $(uname -s)）" >&2
  exit 1
fi

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "未找到 xcodebuild，请先安装 Xcode 并在 Xcode 中同意许可协议" >&2
  exit 1
fi

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "未找到 xcodegen，尝试通过 Homebrew 安装..."
  if ! command -v brew >/dev/null 2>&1; then
    echo "未找到 Homebrew，请先安装: https://brew.sh" >&2
    exit 1
  fi
  brew install xcodegen
fi

echo "==> 生成 Xcode 工程"
xcodegen generate

echo "==> 编译 Release (iphoneos, 不签名)"
rm -rf build
xcodebuild \
  -project CaLite.xcodeproj \
  -scheme CaLite \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  build 2>&1 | tee build.log | tail -40

APP=$(find build/Build/Products/Release-iphoneos -maxdepth 1 -name "*.app" -type d | head -1)
if [[ -z "${APP}" ]]; then
  echo "未找到编译产物 .app，请查看 build.log" >&2
  exit 1
fi

echo "==> 打包未签名 IPA"
rm -rf Payload CaLite-unsigned.ipa
mkdir -p Payload
cp -R "${APP}" Payload/
zip -qry CaLite-unsigned.ipa Payload

echo "==> 完成"
ls -lh CaLite-unsigned.ipa
echo "输出: $(pwd)/CaLite-unsigned.ipa"
