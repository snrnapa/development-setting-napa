#!/usr/bin/env bash
# uv（Python のバージョン・仮想環境・パッケージ管理）の導入。公式リリースの tarball を sha256 検証して
# ~/.local/bin に uv / uvx を置く（sudo 不要。curl | sh のインストーラは使わない）。
# Python 本体は入れない。各プロジェクトで `uv sync` / `uv run` した時に、pyproject.toml の
# requires-python に合う版を uv が自動で取得する（システムの Python・pip・venv に依存しない）。
#   UV_VERSION=0.13.12  UV_SHA256=<hex>   uv のバージョンと tarball の sha256
#   （バージョンを上書きした時は、UV_SHA256 を指定した時のみ checksum を検証する）
# 注意: `uv self update` で上げると次回の実行で固定版に戻す。上げたい時は UV_VERSION を変えてコミットする。
set -euo pipefail
# shellcheck source=lib/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

# 既定バージョンの tarball の sha256（release の uv-<target>.tar.gz.sha256）
UV_DEFAULT_VERSION="0.13.12"
case "$ARCH_GNU" in
  x86_64)  UV_DEFAULT_SHA256="0bc2e0afabc7791518b20545e54bc5dec8c401b4063ce4b5060133a73210f8ee" ;;
  aarch64) UV_DEFAULT_SHA256="33566e9a9736a658745e843cae59e9d749c46b370ec1a96394a1bbae4cfc64bc" ;;
esac

UV_VERSION="${UV_VERSION:-$UV_DEFAULT_VERSION}"
UV_BIN_DIR="$HOME/.local/bin"

if [ -x "$UV_BIN_DIR/uv" ] && "$UV_BIN_DIR/uv" --version | grep -qE "^uv $UV_VERSION( |\$)"; then
  log "already installed, skip: $("$UV_BIN_DIR/uv" --version)"
else
  have_cmd curl || apt_install curl ca-certificates
  sha="$(resolve_sha256 "$UV_VERSION" "$UV_DEFAULT_VERSION" "$UV_DEFAULT_SHA256" "${UV_SHA256:-}" UV_SHA256)"
  dir="uv-${ARCH_GNU}-unknown-linux-gnu"
  url="https://github.com/astral-sh/uv/releases/download/$UV_VERSION/$dir.tar.gz"

  # trap で一時ディレクトリを消すので、呼び出し側の trap を壊さないようサブシェルで動かす
  (
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT
    log "downloading uv: $url"
    curl -fsSL -o "$tmp/pkg.tar.gz" "$url"
    if [ -n "$sha" ]; then
      echo "$sha  $tmp/pkg.tar.gz" | sha256sum -c --quiet - || die "checksum mismatch: $url"
      log "checksum ok"
    fi
    tar -xzf "$tmp/pkg.tar.gz" -C "$tmp" "$dir/uv" "$dir/uvx"
    mkdir -p "$UV_BIN_DIR"
    install -m 0755 "$tmp/$dir/uv" "$tmp/$dir/uvx" "$UV_BIN_DIR/"
  )
  log "installed: $("$UV_BIN_DIR/uv" --version) -> $UV_BIN_DIR"
fi

case ":$PATH:" in
  *":$UV_BIN_DIR:"*) ;;
  *) warn "$UV_BIN_DIR が PATH にありません（Ubuntu は再ログインで ~/.profile が追加する。急ぐなら export PATH=\"\$HOME/.local/bin:\$PATH\"）" ;;
esac
