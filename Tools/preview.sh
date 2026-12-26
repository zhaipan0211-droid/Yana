#!/bin/bash
set -eo pipefail
cd "$(dirname "$0")/.."
.build/render --film | ffmpeg -hide_banner -loglevel error -f rawvideo -pixel_format rgba -video_size 640x640 -framerate 24 -i - -filter_complex "[0:v]fps=15,scale=480:480:flags=lanczos,split[l][r];[l]palettegen=max_colors=128[p];[r][p]paletteuse=dither=none:diff_mode=rectangle" -y Yana.gif
.build/render --breathing | ffmpeg -hide_banner -loglevel error -f rawvideo -pixel_format rgba -video_size 416x416 -framerate 20 -i - -filter_complex "[0:v]split[l][r];[l]palettegen=max_colors=192[p];[r][p]paletteuse=dither=none:diff_mode=rectangle" -y Yana-Nap.gif
for mode in daily moods; do
  dims=720x240
  if [[ $mode == moods ]]; then dims=720x480; fi
  .build/render "--$mode" | ffmpeg -hide_banner -loglevel error -f rawvideo -pixel_format rgba -video_size "$dims" -framerate 24 -i - -filter_complex "[0:v]fps=20,scale=540:-1:flags=lanczos,split[l][r];[l]palettegen=max_colors=192[p];[r][p]paletteuse=dither=none:diff_mode=rectangle" -y "dist/Yana-$mode.gif"
done
mkdir -p dist/表情包
.build/render --stickers
ditto -c -k --keepParent dist/表情包 dist/Yana-Stickers.zip
.build/render --coffee | ffmpeg -hide_banner -loglevel error -f rawvideo -pixel_format rgba -video_size 420x420 -framerate 30 -i - -filter_complex "[0:v]fps=20,split[l][r];[l]palettegen=max_colors=192[p];[r][p]paletteuse=dither=none:diff_mode=rectangle" -y dist/Yana-Coffee.gif
.build/render --walk | ffmpeg -hide_banner -loglevel error -f rawvideo -pixel_format rgba -video_size 480x324 -framerate 30 -i - -filter_complex "[0:v]split[l][r];[l]palettegen=max_colors=192[p];[r][p]paletteuse=dither=none:diff_mode=rectangle" -y dist/Yana-Stroll.gif
