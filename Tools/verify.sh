#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash Tools/render.sh
.build/render --steps
.build/render --socks
cp .build/walk-steps.png dist/散步落脚检查.png
cp .build/socks-散步.png dist/散步鞋袜.png
cp .build/socks-跑步.png dist/跑步鞋袜.png
.build/render --matte
cp .build/black.png dist/深色背景检查.png
cp .build/teal.png dist/蓝色背景检查.png
for size in 148 200 272; do
  PREVIEW_SIZE=$size .build/render --check | tee ".build/check-$size.txt"
  cp .build/inspection.png ".build/inspection-$size.png"
done
sips -Z 3100 .build/inspection-272.png --out dist/动作检查.png
codesign --verify --strict --deep dist/Yana.app
