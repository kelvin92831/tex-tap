#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export MACOSX_DEPLOYMENT_TARGET=13.0
app="$PWD/dist/TeXTap.app"
stage="$PWD/.build/universal"
rm -rf "$app" "$stage"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$stage"
# Newer SwiftPM build systems share one bin path across --arch values, so
# copy each architecture's outputs out before building the next one.
for arch in arm64 x86_64; do
  swift build -c release --arch "$arch"
  bin=$(swift build -c release --arch "$arch" --show-bin-path)
  mkdir -p "$stage/$arch"
  cp "$bin/TeXTap" "$stage/$arch/TeXTap"
  rm -rf "$stage/$arch/TeXTap_TeXTap.bundle"
  cp -R "$bin/TeXTap_TeXTap.bundle" "$stage/$arch/"
done
lipo -create "$stage/arm64/TeXTap" "$stage/x86_64/TeXTap" -output "$app/Contents/MacOS/TeXTap"
cp TeXTap-Info.plist "$app/Contents/Info.plist"
cp Assets/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
# Renderer resolves installed resources here before the SwiftPM development fallback.
cp -R "$stage/arm64/TeXTap_TeXTap.bundle" "$app/Contents/Resources/"
codesign --force --sign - "$app"
# Newer lipo accepts only one architecture per -verify_arch, so check each.
lipo "$app/Contents/MacOS/TeXTap" -verify_arch arm64
lipo "$app/Contents/MacOS/TeXTap" -verify_arch x86_64
codesign --verify --deep --strict "$app"
echo "Built $app (ad-hoc signed, not notarized)"
