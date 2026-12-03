#!/usr/bin/env bash
# GitHub CLI（gh）の導入。公式リリースの単体バイナリを /usr/local/bin に置く。
# ログイン（gh auth login）は対話なので、このスクリプトでは行わない（未ログインなら案内だけ出す）。
#   GH_VERSION=2.106.0  GH_SHA256=<hex>   gh のバージョンと tarball の sha256
#   （バージョンを上書きした時は、GH_SHA256 を指定した時のみ checksum を検証する）
set -euo pipefail
# shellcheck source=lib/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

# 既定バージョンの tarball の sha256（release の gh_<ver>_checksums.txt）
GH_DEFAULT_VERSION="2.106.0"
case "$ARCH_DEB" in
  amd64) GH_DEFAULT_SHA256="a476449fa9625413c54a3734eded62e9e480e49f421ff08e7f3b3879c059a033" ;;
  arm64) GH_DEFAULT_SHA256="5e8a0c51e1a8345f36bd0b8bb88604b6a5388df16f3ab3e3b9b6d794fa223a67" ;;
esac

GH_VERSION="${GH_VERSION:-$GH_DEFAULT_VERSION}"
if have_cmd gh && gh --version | head -1 | grep -qF "gh version $GH_VERSION "; then
  log "already installed, skip: gh $GH_VERSION"
else
  sha="$(resolve_sha256 "$GH_VERSION" "$GH_DEFAULT_VERSION" "$GH_DEFAULT_SHA256" "${GH_SHA256:-}" GH_SHA256)"
  dir="gh_${GH_VERSION}_linux_${ARCH_DEB}"
  install_tarball_binary \
    "https://github.com/cli/cli/releases/download/v$GH_VERSION/$dir.tar.gz" \
    "$sha" "$dir/bin/gh" "gh"
  hash -r
  log "installed: $(gh --version | head -1)"
fi

if ! gh auth status >/dev/null 2>&1; then
  log "未ログイン: gh auth login を実行してください"
fi
