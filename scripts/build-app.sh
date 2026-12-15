#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export MACOSX_DEPLOYMENT_TARGET=13.0
for arch in arm64 x86_64; do
  swift build -c release --arch "$arch"
done
app="$PWD/dist/TeXTap.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
arm_bin=$(swift build -c release --arch arm64 --show-bin-path)
intel_bin=$(swift build -c release --arch x86_64 --show-bin-path)
lipo -create "$arm_bin/TeXTap" "$intel_bin/TeXTap" -output "$app/Contents/MacOS/TeXTap"
cp TeXTap-Info.plist "$app/Contents/Info.plist"
# Renderer resolves installed resources here before the SwiftPM development fallback.
cp -R "$arm_bin/TeXTap_TeXTap.bundle" "$app/Contents/Resources/"
codesign --force --sign - "$app"
# -verify_arch consumes all following arguments as architecture names.
lipo "$app/Contents/MacOS/TeXTap" -verify_arch arm64 x86_64
codesign --verify --deep --strict "$app"
echo "Built $app (ad-hoc signed, not notarized)"
