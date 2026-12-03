#!/usr/bin/env bash
# ffmpeg / ffprobe の導入（apt）。音声・動画の変換と、Demucs など音声処理ツールの入力の読み込みに使う。
# 依存パッケージが大きい（数百 MB）ので install-all.sh では WITH_FFMPEG=1 の時だけ実行する。
set -euo pipefail
# shellcheck source=lib/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

if have_cmd ffmpeg && have_cmd ffprobe; then
  log "already installed, skip: $(ffmpeg -version | head -1)"
else
  log "installing ffmpeg via apt ..."
  apt_install ffmpeg
  hash -r
  log "installed: $(ffmpeg -version | head -1)"
fi
