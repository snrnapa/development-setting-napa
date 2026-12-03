#!/usr/bin/env bash
# Node.js の導入（nvm 経由。~/.nvm に入れるので sudo 不要）。
# nvm は公式リポジトリをタグ指定で git clone し（curl | bash のインストーラは使わない）、
# ~/.bashrc に読み込み用の行を 1 回だけ追記する。Node の配布物の checksum は nvm 自身が検証する。
#   NVM_VERSION=0.41.0    nvm のバージョン（タグ v<ver>）
#   NODE_VERSION=26.14.0  Node.js のバージョン（LTS）。default エイリアスにも設定する
#   NVM_DIR=~/.nvm        nvm の置き場所
# 注意: ~/.bashrc は対話シェルでしか読まれない（Ubuntu の既定の .bashrc は非対話だと途中で return する）。
#       導入後は新しいターミナルを開くか `source ~/.bashrc` する。
set -euo pipefail
# shellcheck source=lib/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

NVM_VERSION="${NVM_VERSION:-0.41.0}"
NODE_VERSION="${NODE_VERSION:-26.14.0}"
export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"

have_cmd git  || apt_install git ca-certificates
have_cmd curl || apt_install curl ca-certificates

# --- nvm ---
current_nvm="$(git -C "$NVM_DIR" describe --tags --exact-match 2>/dev/null || true)"
if [ -s "$NVM_DIR/nvm.sh" ] && [ "$current_nvm" = "v$NVM_VERSION" ]; then
  log "already installed, skip: nvm $NVM_VERSION"
elif [ -d "$NVM_DIR/.git" ]; then
  log "updating nvm: ${current_nvm:-unknown} -> v$NVM_VERSION"
  git -C "$NVM_DIR" fetch -q --depth 1 origin "refs/tags/v$NVM_VERSION:refs/tags/v$NVM_VERSION"
  git -C "$NVM_DIR" -c advice.detachedHead=false checkout -q "v$NVM_VERSION"
elif [ -e "$NVM_DIR" ]; then
  die "$NVM_DIR exists but is not a git clone of nvm（中身を確認して退避してから再実行してください）"
else
  log "installing nvm v$NVM_VERSION -> $NVM_DIR"
  git -c advice.detachedHead=false clone -q --depth 1 --branch "v$NVM_VERSION" \
    https://github.com/nvm-sh/nvm.git "$NVM_DIR"
fi

# --- ~/.bashrc に読み込み設定（既に nvm の設定があれば何もしない）---
BASHRC="$HOME/.bashrc"
if [ -f "$BASHRC" ] && grep -qF 'nvm.sh' "$BASHRC"; then
  log "already configured, skip: $BASHRC"
else
  cat >>"$BASHRC" <<'EOF'

# >>> development-setting-napa: nvm >>>
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && . "$NVM_DIR/bash_completion"
# <<< development-setting-napa: nvm <<<
EOF
  log "added nvm loader to: $BASHRC"
fi

# --- Node.js ---
# nvm.sh は set -u / set -e の下では正しく動かないので、この区間だけ外す
set +eu
# shellcheck source=/dev/null
. "$NVM_DIR/nvm.sh" --no-use
if [ -d "$NVM_DIR/versions/node/v$NODE_VERSION" ]; then
  log "already installed, skip: node v$NODE_VERSION"
else
  nvm install "$NODE_VERSION" || die "nvm install $NODE_VERSION failed"
fi
nvm alias default "$NODE_VERSION" >/dev/null || die "nvm alias default $NODE_VERSION failed"
nvm use --silent default || die "nvm use default failed"
set -eu

log "installed: node $(node --version) / npm $(npm --version)（新しいターミナルか source ~/.bashrc で有効になる）"
