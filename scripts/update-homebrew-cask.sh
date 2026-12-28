#!/bin/bash
# 更新 packaging/homebrew/deskpet.rb 的 version / sha256，使其指向已发布的 GitHub Release。
# 用法：./scripts/update-homebrew-cask.sh v0.9.0
set -euo pipefail
cd "$(dirname "$0")/.."

TAG="${1:?usage: $0 vX.Y.Z}"
VERSION="${TAG#v}"
CASK="packaging/homebrew/deskpet.rb"
URL="https://github.com/allenwei777/DeskPet/releases/download/v${VERSION}/DeskPet.dmg"
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT

echo "==> Downloading $URL"
curl -L --fail --retry 2 -o "$TMP" "$URL"
SHA="$(shasum -a 256 "$TMP" | awk '{print $1}')"

python3 - "$CASK" "$VERSION" "$SHA" <<'PY'
import re, sys
path, version, sha = sys.argv[1:4]
text = open(path, encoding="utf-8").read()
text = re.sub(r'version "[^"]+"', f'version "{version}"', text, count=1)
text = re.sub(r'sha256 "[0-9a-f]{64}"', f'sha256 "{sha}"', text, count=1)
open(path, "w", encoding="utf-8").write(text)
PY
echo "==> Updated $CASK to $VERSION ($SHA)"
