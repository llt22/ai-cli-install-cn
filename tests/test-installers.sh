#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
TMP_ROOT=$(mktemp -d)
trap 'rm -rf "$TMP_ROOT"' EXIT

pass=0
fail=0

assert_success() {
  local name=$1
  shift
  if "$@" >"$TMP_ROOT/out" 2>"$TMP_ROOT/err"; then
    printf 'ok - %s\n' "$name"
    pass=$((pass + 1))
  else
    printf 'not ok - %s\n' "$name"
    cat "$TMP_ROOT/out" "$TMP_ROOT/err"
    fail=$((fail + 1))
  fi
}

assert_failure() {
  local name=$1
  shift
  if "$@" >"$TMP_ROOT/out" 2>"$TMP_ROOT/err"; then
    printf 'not ok - %s\n' "$name"
    cat "$TMP_ROOT/out" "$TMP_ROOT/err"
    fail=$((fail + 1))
  else
    printf 'ok - %s\n' "$name"
    pass=$((pass + 1))
  fi
}

assert_contains() {
  local name=$1
  local expected=$2
  shift 2
  if "$@" >"$TMP_ROOT/out" 2>"$TMP_ROOT/err" && cat "$TMP_ROOT/out" "$TMP_ROOT/err" | grep -Fq "$expected"; then
    printf 'ok - %s\n' "$name"
    pass=$((pass + 1))
  else
    printf 'not ok - %s\n' "$name"
    cat "$TMP_ROOT/out" "$TMP_ROOT/err"
    fail=$((fail + 1))
  fi
}
make_stub() {
  local path=$1
  shift
  cat >"$path" <<EOF
#!/usr/bin/env bash
$*
EOF
  chmod +x "$path"
}

setup_stub_bin() {
  STUB_BIN="$TMP_ROOT/stub-bin"
  STUB_LOG="$TMP_ROOT/stub.log"
  STUB_PREFIX="$TMP_ROOT/prefix"
  rm -rf "$STUB_BIN" "$STUB_PREFIX" "$STUB_LOG"
  mkdir -p "$STUB_BIN"
}

for script in install-opencode-cn.sh install-omp-cn.sh install-claude-code-cn.sh install-codex-cn.sh; do
  path="$ROOT/scripts/$script"
  assert_success "$script help" "$path" --help
  assert_failure "$script rejects unknown options" "$path" --unknown
  assert_failure "$script rejects insecure registry" "$path" --registry http://registry.example.com --dry-run
  assert_failure "$script rejects empty HTTPS host" "$path" --registry https:// --dry-run
  assert_failure "$script rejects nonnumeric registry port" "$path" --registry https://registry.example.com:abc --dry-run
  assert_failure "$script rejects zero registry port" "$path" --registry https://registry.example.com:0 --dry-run
  assert_failure "$script rejects oversized registry port" "$path" --registry https://registry.example.com:65536 --dry-run
  assert_failure "$script rejects relative prefix" "$path" --prefix relative/path --dry-run
  assert_contains "$script defaults to npmmirror" "registry.npmmirror.com" "$path" update --dry-run
  assert_contains "$script update installs latest" "@latest" "$path" update --dry-run
  assert_contains "$script expands a literal home prefix" "$HOME/tools" "$path" --prefix '~/tools' --dry-run
  assert_contains "$script accepts a pinned version" "@1.2.3" "$path" install --version 1.2.3 --dry-run
  assert_contains "$script uses a user prefix" "$HOME/.local" "$path" install --dry-run
done

assert_contains "OMP installs Bun through npm mirror" "bun@1.3.14" env PATH="/usr/bin:/bin" "$ROOT/scripts/install-omp-cn.sh" --dry-run
assert_contains "OMP configures Bun global package dir" "BUN_INSTALL_GLOBAL_DIR=" env PATH="/usr/bin:/bin" "$ROOT/scripts/install-omp-cn.sh" --dry-run
assert_contains "OMP configures Bun global bin dir" "BUN_INSTALL_BIN=" env PATH="/usr/bin:/bin" "$ROOT/scripts/install-omp-cn.sh" --dry-run

setup_stub_bin
make_stub "$STUB_BIN/bun" 'if [[ "${1:-}" == "--version" ]]; then echo 1.3.14; exit 0; fi
printf "BUN_INSTALL_GLOBAL_DIR=%s\\nBUN_INSTALL_BIN=%s\\nARGS=%s\\n" "${BUN_INSTALL_GLOBAL_DIR:-}" "${BUN_INSTALL_BIN:-}" "$*" >>"$STUB_LOG"
mkdir -p "$BUN_INSTALL_BIN"
cat >"$BUN_INSTALL_BIN/omp" <<'"'"'EOF'"'"'
#!/usr/bin/env bash
echo 17.2.11
EOF
chmod +x "$BUN_INSTALL_BIN/omp"'
make_stub "$STUB_BIN/npm" 'echo "npm should not run" >&2; exit 99'
assert_success "OMP reuses minimum supported Bun" env PATH="$STUB_BIN:/usr/bin:/bin" STUB_LOG="$STUB_LOG" "$ROOT/scripts/install-omp-cn.sh" --prefix "$STUB_PREFIX"
assert_contains "OMP writes requested global dir" "BUN_INSTALL_GLOBAL_DIR=$STUB_PREFIX/lib/bun" cat "$STUB_LOG"
assert_contains "OMP writes requested bin dir" "BUN_INSTALL_BIN=$STUB_PREFIX/bin" cat "$STUB_LOG"

setup_stub_bin
make_stub "$STUB_BIN/bun" 'if [[ "${1:-}" == "--version" ]]; then echo 1.3.13; exit 0; fi; exit 99'
make_stub "$STUB_BIN/npm" 'printf "%s\\n" "$*" >>"$STUB_LOG"
mkdir -p "$STUB_PREFIX/bin"
cat >"$STUB_PREFIX/bin/bun" <<'"'"'EOF'"'"'
#!/usr/bin/env bash
if [[ "${1:-}" == "--version" ]]; then echo 1.3.14; exit 0; fi
mkdir -p "$BUN_INSTALL_BIN"
cat >"$BUN_INSTALL_BIN/omp" <<'"'"'INNER'"'"'
#!/usr/bin/env bash
echo 17.2.11
INNER
chmod +x "$BUN_INSTALL_BIN/omp"
EOF
chmod +x "$STUB_PREFIX/bin/bun"'
assert_success "OMP replaces an outdated Bun" env PATH="$STUB_BIN:/usr/bin:/bin" STUB_LOG="$STUB_LOG" STUB_PREFIX="$STUB_PREFIX" "$ROOT/scripts/install-omp-cn.sh" --prefix "$STUB_PREFIX"
assert_contains "OMP requests pinned Bun version" "bun@1.3.14" cat "$STUB_LOG"

setup_stub_bin
make_stub "$STUB_BIN/bun" 'if [[ "${1:-}" == "--version" ]]; then echo 1.3.14; exit 0; fi; exit 0'
make_stub "$STUB_BIN/omp" 'echo old-version'
make_stub "$STUB_BIN/npm" 'exit 99'
assert_failure "OMP does not accept an old PATH command" env PATH="$STUB_BIN:/usr/bin:/bin" "$ROOT/scripts/install-omp-cn.sh" --prefix "$STUB_PREFIX"

printf '%d passed, %d failed\n' "$pass" "$fail"
[[ "$fail" -eq 0 ]]
