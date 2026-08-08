#!/usr/bin/env bash
set -euo pipefail

APP="Claude Code"
PACKAGE="@anthropic-ai/claude-code"
COMMAND="claude"
DEFAULT_REGISTRY="https://registry.npmmirror.com"
PREFIX="${INSTALL_PREFIX:-$HOME/.local}"
REGISTRY="${NPM_REGISTRY:-$DEFAULT_REGISTRY}"
VERSION="latest"
ACTION="install"
DRY_RUN=false

usage() {
  cat <<'EOF'
Install or update Claude Code through a China-friendly npm registry.
Requires Node.js 22 or newer.

Usage: install-claude-code-cn.sh [install|update] [options]

Options:
  --version <version>  Install a specific version (default: latest)
  --registry <url>    npm registry (default: https://registry.npmmirror.com)
  --prefix <path>     User install prefix (default: ~/.local)
  --dry-run           Print commands without changing the system
  -h, --help          Show this help
EOF
}

fail() { printf 'Error: %s\n' "$*" >&2; exit 1; }
run() {
  printf '+'; printf ' %q' "$@"; printf '\n'
  [[ "$DRY_RUN" == true ]] || "$@"
}
validate_registry() {
  local url=$1 port
  [[ "$url" =~ ^https://([^/:[:space:]]+)(:([0-9]+))?(/[^[:space:]]*)?$ ]] || return 1
  port=${BASH_REMATCH[3]:-443}
  (( port >= 1 && port <= 65535 ))
}

if [[ $# -gt 0 && ( "$1" == "install" || "$1" == "update" ) ]]; then ACTION="$1"; shift; fi
while [[ $# -gt 0 ]]; do
  case "$1" in
    --version) [[ $# -ge 2 ]] || fail "--version requires a value"; VERSION="$2"; shift 2 ;;
    --registry) [[ $# -ge 2 ]] || fail "--registry requires a value"; REGISTRY="${2%/}"; shift 2 ;;
    --prefix) [[ $# -ge 2 ]] || fail "--prefix requires a value"; PREFIX="$2"; shift 2 ;;
    --dry-run) DRY_RUN=true; shift ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown option: $1" ;;
  esac
done

[[ "$VERSION" =~ ^[0-9A-Za-z._+-]+$ ]] || fail "invalid version: $VERSION"
validate_registry "$REGISTRY" || fail "registry must be a valid HTTPS URL"
if [[ "$PREFIX" == "~" ]]; then PREFIX="$HOME"; elif [[ "$PREFIX" == "~/"* ]]; then PREFIX="$HOME/${PREFIX:2}"; fi
[[ -n "$PREFIX" && "$PREFIX" == /* ]] || fail "prefix must be an absolute path"
printf '%s %s\nRegistry: %s\nPrefix: %s\n' "$APP" "$ACTION" "$REGISTRY" "$PREFIX"

if [[ "$DRY_RUN" == false ]]; then
  command -v npm >/dev/null 2>&1 || fail "npm is required"
  command -v node >/dev/null 2>&1 || fail "Node.js 22 or newer is required"
  NODE_MAJOR=$(node -p 'Number(process.versions.node.split(".")[0])')
  (( NODE_MAJOR >= 22 )) || fail "Node.js 22 or newer is required; found $(node --version)"
fi
run mkdir -p "$PREFIX"
run npm install --global --prefix "$PREFIX" --registry "$REGISTRY" "$PACKAGE@$VERSION"
[[ "$DRY_RUN" == true ]] && exit 0

BIN="$PREFIX/bin/$COMMAND"
[[ -x "$BIN" ]] || fail "$BIN was not created"
printf 'Installed: '; "$BIN" --version
case ":$PATH:" in *":$PREFIX/bin:"*) ;; *) printf 'Add this directory to PATH: %s/bin\n' "$PREFIX" ;; esac
