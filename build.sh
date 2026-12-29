#!/bin/bash
# DeskPet 构建脚本
#   途径 A：装了完整 Xcode → xcodebuild 产出 .app
#   回退：只有 Command Line Tools → swiftc 直接组装 .app（仅本地验证用）
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="DeskPet"
BUNDLE_ID="com.allenwei777.deskpet"
BUILD_DIR="$PWD/build"

# 装了 Xcode 但没切换 xcode-select 时，也能让 xcodebuild 找到它
if [ -d "/Applications/Xcode.app/Contents/Developer" ]; then
    export DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"
fi

# 每次构建都按 project.yml 刷新工程文件（新增源文件后不会漏）
if command -v xcodegen >/dev/null 2>&1; then
    xcodegen generate --quiet
fi

if xcodebuild -version >/dev/null 2>&1; then
    echo "==> 使用 xcodebuild 构建（途径 A）"
    rm -rf "$BUILD_DIR"
    xcodebuild -project DeskPet.xcodeproj -scheme DeskPet -configuration Release \
        -derivedDataPath "$BUILD_DIR" build -quiet
    APP_PATH="$BUILD_DIR/Build/Products/Release/$APP_NAME.app"
else
    echo "==> 未检测到完整 Xcode，回退 swiftc 直接构建 .app（仅本地测试用）"
    APP_PATH="$BUILD_DIR/$APP_NAME.app"
    rm -rf "$APP_PATH"
    mkdir -p "$APP_PATH/Contents/MacOS"
    BIN="$APP_PATH/Contents/MacOS/$APP_NAME"
    ARCH="$(uname -m)"
    TARGET="$ARCH-apple-macos13.0"
    LOG="/tmp/deskpet-build.log"

    compile_ok=0
    if swiftc -O -whole-module-optimization DeskPet/Sources/*.swift -o "$BIN" 2>"$LOG"; then
        compile_ok=1
    else
        # CLT 的默认 SDK 比自带 swiftc 新时会报 SDK 不匹配，退而使用旧版 SDK
        for sdk in $(ls -d /Library/Developer/CommandLineTools/SDKs/MacOSX1[0-9]*.sdk 2>/dev/null | sort -rV); do
            if swiftc -O -whole-module-optimization -sdk "$sdk" -target "$TARGET" \
                DeskPet/Sources/*.swift -o "$BIN" 2>"$LOG"; then
                echo "    (编译器与默认 SDK 不匹配，改用 SDK: $(basename "$sdk"))"
                compile_ok=1
                break
            fi
        done
    fi
    if [ "$compile_ok" -ne 1 ]; then
        cat "$LOG"
        echo "==> 编译失败，请安装完整 Xcode 后重试"
        exit 1
    fi

    # Info.plist 里的 $(...) 变量在 xcodebuild 外不会被展开，这里手动替换
    sed -e "s/\$(EXECUTABLE_NAME)/$APP_NAME/g" \
        -e "s/\$(PRODUCT_BUNDLE_IDENTIFIER)/$BUNDLE_ID/g" \
        -e "s/\$(DEVELOPMENT_LANGUAGE)/zh_CN/g" \
        DeskPet/Info.plist > "$APP_PATH/Contents/Info.plist"

    # 内置示例宠物包资源（回退构建路径手动复制；Xcode 构建由 project.yml 的 resources 负责）
    RES_DIR="$APP_PATH/Contents/Resources/SamplePacks/Mochi"
    rm -rf "$RES_DIR"
    mkdir -p "$RES_DIR"
    cp docs/sample-packs/mochi/mochi-* "$RES_DIR/"
fi

# 本机可运行的临时签名（分发给别人前再单独做签名/公证）
codesign --force --deep --sign - "$APP_PATH" >/dev/null 2>&1 || true

echo "==> 构建完成: $APP_PATH"
echo "    运行: open \"$APP_PATH\""
echo "    退出: 右键宠物 → 退出"
