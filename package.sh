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

# 内置示例宠物包「团子 Mochi」：随 app 离线分发，无需联网下载
RES_DIR="$APP_PATH/Contents/Resources/SamplePacks/Mochi"
rm -rf "$RES_DIR"
mkdir -p "$RES_DIR"
cp docs/sample-packs/mochi/mochi-* "$RES_DIR/"

echo "==> ad-hoc 签名 …"
codesign --force --deep --sign - "$APP_PATH"
codesign --verify --deep --strict "$APP_PATH"

echo "==> 打包 zip / dmg …"
( cd "$STAGE" && ditto -c -k --keepParent "$APP_NAME.app" "$DIST_DIR/$APP_NAME.zip" )

DMG_STAGE="$DIST_DIR/dmg-stage"
DMG_RW="$DIST_DIR/$APP_NAME-rw.dmg"
rm -rf "$DMG_STAGE" "$DMG_RW"
mkdir -p "$DMG_STAGE/.background"
cp -R "$APP_PATH" "$DMG_STAGE/$APP_NAME.app"
ln -s /Applications "$DMG_STAGE/Applications"
if [ -f "packaging/dmg-background.png" ]; then
    cp "packaging/dmg-background.png" "$DMG_STAGE/.background/background.png"
fi

# 先用可读写镜像挂载，尽可能让 Finder 记住背景与图标位置；无图形会话/无自动化权限时保持普通可拖拽 DMG。
hdiutil create -volname "$APP_NAME" -srcfolder "$DMG_STAGE" -ov -format UDRW "$DMG_RW" >/dev/null
DMG_MOUNT="$(mktemp -d /tmp/deskpet-dmg.XXXXXX)"
if hdiutil attach -nobrowse -readwrite -mountpoint "$DMG_MOUNT" "$DMG_RW" >/dev/null 2>&1; then
    /usr/bin/perl -e 'alarm 12; exec @ARGV' /usr/bin/osascript <<'APPLESCRIPT' >/dev/null 2>&1 || true
tell application "Finder"
  tell disk "DeskPet"
    open
    delay 1
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set viewOptions to the icon view options of container window
    set arrangement of viewOptions to not arranged
    set icon size of viewOptions to 96
    if exists file ".background:background.png" then
      set background picture of viewOptions to file ".background:background.png"
    end if
    set bounds of container window to {100, 100, 700, 500}
    set position of item "DeskPet.app" of container window to {150, 200}
    set position of item "Applications" of container window to {450, 200}
    close
    open
    update without registering applications
    delay 1
    close
  end tell
end tell
APPLESCRIPT
    hdiutil detach "$DMG_MOUNT" >/dev/null 2>&1 || hdiutil detach -force "$DMG_MOUNT" >/dev/null 2>&1 || true
else
    rmdir "$DMG_MOUNT" 2>/dev/null || true
fi
hdiutil convert "$DMG_RW" -format UDZO -imagekey zlib-level=9 -o "$DIST_DIR/$APP_NAME.dmg" >/dev/null
rm -rf "$DMG_STAGE" "$DMG_RW" "$DMG_MOUNT"

echo "    架构: $(lipo -archs "$APP_PATH/Contents/MacOS/$APP_NAME")"
rm -rf "$STAGE"

echo ""
echo "==> 产物："
ls -lh "$DIST_DIR/$APP_NAME.zip" "$DIST_DIR/$APP_NAME.dmg"
