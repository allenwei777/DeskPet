#!/bin/bash
# DeskPet 分发包脚本：
#   1. 编译 arm64 + x86_64 通用二进制（Intel / Apple Silicon 都能跑）
#   2. 组装 .app 并做 ad-hoc 签名
#   3. 产出 dist/DeskPet.zip 和 dist/DeskPet.dmg
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="DeskPet"
BUNDLE_ID="com.allenwei777.deskpet"
DIST_DIR="$PWD/dist"
STAGE="$DIST_DIR/stage"
APP_PATH="$STAGE/$APP_NAME.app"
LOG="/tmp/deskpet-package.log"

rm -rf "$DIST_DIR"
mkdir -p "$APP_PATH/Contents/MacOS"

compile_arch() {
    local arch="$1" out="$2"
    if swiftc -O -whole-module-optimization -target "${arch}-apple-macos13.0" \
        DeskPet/Sources/*.swift -o "$out" 2>"$LOG"; then
        return 0
    fi
    # CLT 默认 SDK 与 swiftc 版本不匹配时，退用旧版 SDK
    for sdk in $(ls -d /Library/Developer/CommandLineTools/SDKs/MacOSX1[0-9]*.sdk 2>/dev/null | sort -rV); do
        if swiftc -O -whole-module-optimization -sdk "$sdk" -target "${arch}-apple-macos13.0" \
            DeskPet/Sources/*.swift -o "$out" 2>"$LOG"; then
            echo "    (使用 SDK: $(basename "$sdk"))"
            return 0
        fi
    done
    return 1
}

echo "==> 编译 arm64 …"
compile_arch arm64 "$STAGE/pet-arm64" || { cat "$LOG"; exit 1; }
echo "==> 编译 x86_64 …"
compile_arch x86_64 "$STAGE/pet-x86_64" || { cat "$LOG"; exit 1; }

lipo -create "$STAGE/pet-arm64" "$STAGE/pet-x86_64" -output "$APP_PATH/Contents/MacOS/$APP_NAME"
rm -f "$STAGE/pet-arm64" "$STAGE/pet-x86_64"

# Info.plist 占位符替换（脱离 xcodebuild 时 $(...) 不会被展开）
sed -e "s/\$(EXECUTABLE_NAME)/$APP_NAME/g" \
    -e "s/\$(PRODUCT_BUNDLE_IDENTIFIER)/$BUNDLE_ID/g" \
    -e "s/\$(DEVELOPMENT_LANGUAGE)/zh_CN/g" \
    DeskPet/Info.plist > "$APP_PATH/Contents/Info.plist"

echo "==> ad-hoc 签名 …"
codesign --force --deep --sign - "$APP_PATH"
codesign --verify --deep --strict "$APP_PATH"

echo "==> 打包 zip / dmg …"
( cd "$STAGE" && ditto -c -k --keepParent "$APP_NAME.app" "$DIST_DIR/$APP_NAME.zip" )
hdiutil create -volname "$APP_NAME" -srcfolder "$APP_PATH" -ov -format UDZO "$DIST_DIR/$APP_NAME.dmg" >/dev/null

echo "    架构: $(lipo -archs "$APP_PATH/Contents/MacOS/$APP_NAME")"
rm -rf "$STAGE"

echo ""
echo "==> 产物："
ls -lh "$DIST_DIR/$APP_NAME.zip" "$DIST_DIR/$APP_NAME.dmg"
