#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ai_sandbox="$repo_root/ai-sandbox/ai-sandbox"
test_root="$(mktemp -d)"
trap 'rm -rf "$test_root"' EXIT

mkdir -p "$test_root/bin" "$test_root/workspace" "$test_root/data-src"
export AI_SANDBOX_STATE_DIR="$test_root/state"
export AI_SANDBOX_HOME_STORAGE="$test_root/home"
export AI_SANDBOX_NIX_STORAGE="$test_root/nix"
export AI_SANDBOX_TMP_ROOT="$test_root/host-tmp"
export AI_SANDBOX_TEST_COMMAND_LOG="$test_root/commands.log"
export XDG_DATA_HOME="$test_root/xdg-data"
export XDG_CONFIG_HOME="$test_root/config"
export PATH="$test_root/bin:/usr/bin:/bin"

cat >"$test_root/bin/podman" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf 'podman' >>"$AI_SANDBOX_TEST_COMMAND_LOG"
printf ' <%s>' "$@" >>"$AI_SANDBOX_TEST_COMMAND_LOG"
printf '\n' >>"$AI_SANDBOX_TEST_COMMAND_LOG"
exit 0
EOF
chmod +x "$test_root/bin/podman"

data="$test_root/data-src"

expect_rejected() {
  local message="$1"
  shift
  if "$ai_sandbox" shell "$test_root/workspace" "$@" -- true \
    >"$test_root/out" 2>"$test_root/err"; then
    echo "Sandbox accepted invalid mount: $*" >&2
    exit 1
  fi
  grep -qF -- "$message" "$test_root/err"
}

# Without a container path, the host path appears at the same path inside,
# so host symlinks that point at it also resolve in the sandbox.
"$ai_sandbox" shell "$test_root/workspace" \
  --instance same-path -v "$data" -- true >/dev/null
grep -qF "<$data:$data" "$AI_SANDBOX_TEST_COMMAND_LOG"

# A relative host path is resolved; an explicit container path is kept.
: >"$AI_SANDBOX_TEST_COMMAND_LOG"
(cd "$test_root" && "$ai_sandbox" shell "$test_root/workspace" \
  --instance explicit --mount data-src:/data/joulios -- true >/dev/null)
grep -qF "<$data:/data/joulios" "$AI_SANDBOX_TEST_COMMAND_LOG"

# Nested targets inside sandbox mounts are allowed.
: >"$AI_SANDBOX_TEST_COMMAND_LOG"
"$ai_sandbox" shell "$test_root/workspace" --instance nested \
  -v "$data:/workspace/jouliosresources/downloads" -- true >/dev/null
grep -qF "<$data:/workspace/jouliosresources/downloads" \
  "$AI_SANDBOX_TEST_COMMAND_LOG"

expect_rejected 'Mount source does not exist' \
  -v "$test_root/missing"
expect_rejected 'must be an absolute path' -v "$data:relative"
expect_rejected 'Refusing to mount over sandbox or system path' \
  -v "$data:/workspace"
expect_rejected 'Refusing to mount over sandbox or system path' \
  -v "$data:/nix/store"
expect_rejected 'Refusing to mount over sandbox or system path' \
  -v "$data:/usr/local/data"
expect_rejected '--mount requires' -v

echo 'ai-sandbox extra mount tests passed'
