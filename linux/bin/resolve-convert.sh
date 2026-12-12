#!/usr/bin/env bash
# Convert video files for DaVinci Resolve (Linux Free) or for YouTube upload.
# -mov (default): DNxHR HQ MOV with PCM audio, the editing format Resolve decodes.
# -mp4: H.264 MP4 with AAC audio, encoded on the NVIDIA GPU at 50 Mbps, for upload.
# Usage: resolve-convert.sh [-mov|-mp4] [-r FPS] FILE...
# Outputs are written next to each input and existing outputs are skipped.
set -euo pipefail

usage() {
  echo "usage: $0 [-mov|-mp4] [-r FPS] FILE..." >&2
  exit 2
}

format=mov
fps=""
while [ $# -gt 0 ]; do
  case $1 in
    -mov) format=mov; shift ;;
    -mp4) format=mp4; shift ;;
    -r) [ $# -ge 2 ] || usage; fps=$2; shift 2 ;;
    -*) usage ;;
    *) break ;;
  esac
done
if [ $# -eq 0 ]; then
  usage
fi

for src in "$@"; do
  base="${src%.*}"
  if [ "$format" = mp4 ]; then
    out="${base}_youtube.mp4"
  else
    out="${base}_resolve.mov"
  fi
  if [ -e "$out" ]; then
    echo "skip: $out already exists"
    continue
  fi

  rate=${fps:-$(ffprobe -v error -select_streams v:0 -show_entries stream=avg_frame_rate -of csv=p=0 "$src")}
  echo "convert: $src -> $out (${rate} fps)"

  if [ "$format" = mp4 ]; then
    ffmpeg -hide_banner -loglevel warning -stats -hwaccel auto -i "$src" \
      -map 0:v:0 -map '0:a:0?' \
      -vf "fps=$rate" \
      -c:v h264_nvenc -preset p6 -tune hq -rc vbr -b:v 50M -maxrate 60M -bufsize 100M \
      -pix_fmt yuv420p \
      -c:a aac -b:a 320k \
      -movflags +faststart \
      -f mp4 "$out"
  else
    ffmpeg -hide_banner -loglevel warning -stats -hwaccel auto -i "$src" \
      -map 0:v:0 -map '0:a:0?' \
      -vf "fps=$rate" \
      -c:v dnxhd -profile:v dnxhr_hq -pix_fmt yuv422p \
      -c:a pcm_s16le \
      -f mov "$out"
  fi

  ffprobe -v error -show_entries stream=codec_name,profile,width,height,r_frame_rate,pix_fmt -of default=nw=1 "$out"
  echo "done: $out"
done
