#!/usr/bin/env bash
set -euo pipefail

APP="OMP"
PACKAGE="@oh-my-pi/pi-coding-agent"
COMMAND="omp"
BUN_VERSION="1.3.14"
DEFAULT_REGISTRY="https://registry.npmmirror.com"
PREFIX="${INSTALL_PREFIX:-$HOME/.local}"
REGISTRY="${NPM_REGISTRY:-$DEFAULT_REGISTRY}"
VERSION="latest"
ACTION="install"
DRY_RUN=false

usage() {
  cat <<'EOF'
Install or update OMP through a China-friendly npm registry.
Installs Bun 1.3.14 from its official npm package when needed.

Usage: install-omp-cn.sh [install|update] [options]

Options:
  --version <version>  Install a specific OMP version (default: latest)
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
version_ge() {
  local current=$1 minimum=$2
  local current_major current_minor current_patch minimum_major minimum_minor minimum_patch
  IFS=. read -r current_major current_minor current_patch <<<"$current"
  IFS=. read -r minimum_major minimum_minor minimum_patch <<<"$minimum"
  current_minor=${current_minor:-0}
  current_patch=${current_patch:-0}
  minimum_minor=${minimum_minor:-0}
  minimum_patch=${minimum_patch:-0}
  (( current_major > minimum_major )) ||
    (( current_major == minimum_major && current_minor > minimum_minor )) ||
    (( current_major == minimum_major && current_minor == minimum_minor && current_patch >= minimum_patch ))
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
BUN_BIN="$PREFIX/bin/bun"
printf '%s %s\nRegistry: %s\nPrefix: %s\n' "$APP" "$ACTION" "$REGISTRY" "$PREFIX"

USE_BUN=""
if command -v bun >/dev/null 2>&1; then
  CURRENT_BUN=$(bun --version 2>/dev/null || true)
  if [[ -n "$CURRENT_BUN" ]] && version_ge "${CURRENT_BUN%%-*}" "$BUN_VERSION"; then USE_BUN=$(command -v bun); fi
fi

if [[ -z "$USE_BUN" ]]; then
  if [[ "$DRY_RUN" == false ]]; then command -v npm >/dev/null 2>&1 || fail "npm is required to install Bun"; fi
  run mkdir -p "$PREFIX"
  run npm install --global --prefix "$PREFIX" --registry "$REGISTRY" "bun@$BUN_VERSION"
  USE_BUN="$BUN_BIN"
fi

run env BUN_INSTALL_GLOBAL_DIR="$PREFIX/lib/bun" BUN_INSTALL_BIN="$PREFIX/bin" "$USE_BUN" install --global --registry "$REGISTRY" "$PACKAGE@$VERSION"
[[ "$DRY_RUN" == true ]] && exit 0

BIN="$PREFIX/bin/$COMMAND"
[[ -x "$BIN" ]] || fail "$BIN was not created"
printf 'Installed: '; "$BIN" --version
case ":$PATH:" in *":$PREFIX/bin:"*) ;; *) printf 'Add this directory to PATH: %s/bin\n' "$PREFIX" ;; esac
