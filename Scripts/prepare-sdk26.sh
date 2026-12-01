#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$PWD"
XCODE_SOURCE=${XCODE_SOURCE:-$(xcode-select -p)/../..}
HOST="$ROOT/.tooling/XcodeHost.app"
TC="$ROOT/.tooling/toolchains/swift-6.2.xctoolchain"
# Reuse the SDK already linked into our isolated host before consulting Xcode 16.
LINK="$HOST/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS26.0.sdk"
if [[ -z "${SDK26:-}" ]]; then
 if [[ -L "$LINK" ]]; then SDK26=$(readlink "$LINK");
 else SDK26=$(xcrun --sdk iphoneos --show-sdk-path); fi
fi
python3 - "$SDK26" <<'PY'
import json,sys,pathlib
p=pathlib.Path(sys.argv[1]); d=json.loads((p/'SDKSettings.json').read_text())
assert d['Version']=='26.0' and d['CanonicalName']=='iphoneos26.0' and 'iphoneos' in d['SupportedTargets']
print('SDK26 verified:',p)
PY
mkdir -p "$ROOT/.tooling/toolchains"
if [[ ! -d "$HOST" ]]; then cp -cR "$XCODE_SOURCE" "$HOST"; fi
LINK="$HOST/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS26.0.sdk"
if [[ -L "$LINK" ]]; then
 [[ "$(readlink "$LINK")" == "$SDK26" ]] || { echo '项目内宿主指向其他 SDK；请检查后使用独立输出目录。' >&2; exit 2; }
elif [[ ! -e "$LINK" ]]; then ln -s "$SDK26" "$LINK"; fi
if [[ ! -x "$TC/usr/bin/swiftc" ]]; then
 PKG="$ROOT/.tooling/toolchains/swift-6.2.pkg"
 if [[ ! -f "$PKG" ]]; then
  curl -fL --retry 2 'https://download.swift.org/swift-6.2-release/xcode/swift-6.2-RELEASE/swift-6.2-RELEASE-osx.pkg' -o "$PKG.part"
  mv "$PKG.part" "$PKG"
 fi
 pkgutil --check-signature "$PKG" | tee "$ROOT/.tooling/toolchains/package-signature.log"
 mkdir -p "$ROOT/.tooling/toolchains/pkg"
 (cd "$ROOT/.tooling/toolchains/pkg" && xar -xf "$PKG")
 mkdir -p "$TC"
 LC_ALL=C tar -xzf "$ROOT/.tooling/toolchains/pkg/swift-6.2-RELEASE-osx-package.pkg/Payload" -C "$TC" ./usr ./Info.plist
fi
# Check the extracted tools before removing reproducible installer duplicates.
"$TC/usr/bin/swiftc" --version
"$TC/usr/bin/clang" --version
rm -rf "$ROOT/.tooling/toolchains/pkg"
rm -f "$ROOT/.tooling/toolchains/swift-6.2.pkg" "$ROOT/.tooling/toolchains/swift-6.2.pkg.part"
printf '项目内宿主：%s\n工具链：%s\nSDK：%s\n' "$HOST" "$TC" "$SDK26"
