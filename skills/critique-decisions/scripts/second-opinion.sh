#!/usr/bin/env bash
# Review a proposal from a separate agent process that never saw the author's reasoning.
# usage: second-opinion.sh <artifact-path> [--cross-model]
set -euo pipefail

artifact=${1:?usage: second-opinion.sh <artifact-path> [--cross-model]}
cross=${2:-}

[[ -f $artifact ]] || { echo "no such artifact: $artifact" >&2; exit 2; }

prompt=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../prompts/critic.md
[[ -f $prompt ]] || { echo "missing reviewer prompt: $prompt" >&2; exit 2; }

root=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
outdir=$root/.critique
mkdir -p "$outdir"
chmod 700 "$outdir"
printf '*\n' > "$outdir/.gitignore"

stamp=$(date +%Y%m%dT%H%M%S)
base=$(basename "$artifact" .md)
slug=${base//[^a-zA-Z0-9._-]/-}
rel=${artifact#"$root"/}
request="Review the proposal at $rel against this repository."

run() {
  local name=$1
  local out=$outdir/$stamp-$slug-$name.md
  shift
  if "$@" > "$out" 2> "$out.err" </dev/null; then
    chmod 600 "$out" "$out.err"
    echo "$out"
  else
    chmod 600 "$out" "$out.err"
    echo "independent review failed: $name (see $out.err)" >&2
    tail -3 "$out.err" >&2
    exit 4
  fi
}

cd "$root"
command -v pi >/dev/null || { echo "pi not on PATH; no independent review possible" >&2; exit 3; }
run pi pi -p --no-session -t read --append-system-prompt "$prompt" "$request"

if [[ $cross == --cross-model ]]; then
  command -v codex >/dev/null || { echo "codex not on PATH; --cross-model unavailable" >&2; exit 3; }
  run codex codex exec --skip-git-repo-check -s read-only -C "$root" \
    "$(cat "$prompt")

$request"
fi
