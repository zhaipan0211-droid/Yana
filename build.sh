#!/bin/bash
set -eu
cd "$(dirname "$0")"
base=dist/Yana.app/Contents
mkdir -p "$base/MacOS" "$base/Resources/Originals" .build
cp Assets/Originals/{YanaIP,YanaIP设定卡,专注工作的可爱女孩,Rest}.png "$base/Resources/Originals/"
cp Info.plist "$base/"
for arch in arm64 x86_64; do
  swiftc -O -whole-module-optimization -target "$arch-apple-macosx13.0" -module-cache-path .build/modules Sources/*.swift -o ".build/Yana-$arch"
done
lipo -create .build/Yana-{arm64,x86_64} -output "$base/MacOS/Yana"
cp Assets/Yana.icns "$base/Resources/"
codesign --force --sign - dist/Yana.app
codesign --verify --deep --strict --verbose dist/Yana.app
ditto -c -k --keepParent dist/Yana.app dist/Yana-Mac.zip
