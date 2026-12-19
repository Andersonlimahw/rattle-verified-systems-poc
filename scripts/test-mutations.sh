#!/usr/bin/env bash
# Only run after a positive check. Each variant has a separate source tree and cache.
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$poc"
sandbox=$(mktemp -d "$poc/.tmp/mutations.XXXXXXXX")
ln -s "$upstream" "$sandbox/rattle"
check_bad() {
  local case_dir="$sandbox/$1" rc
  mkdir "$case_dir"
  cp -R model proofs specs antt-project.json "$case_dir/"
  sed "$2" specs/Lib.antt > "$case_dir/specs/Lib.antt"
  if (cd "$case_dir" && ANTT_CACHE_DIR="$case_dir/cache" antt check --no-cache -j 2 model) > "$case_dir/result" 2>&1; then
    echo "Unexpected success for $1" >&2
    exit 1
  else
    rc=$?
  fi
  if [[ $rc != 1 ]] || ! grep -Fq "NoProofFound: in \`$3\`" "$case_dir/result"; then
    cat "$case_dir/result" >&2
    exit 1
  fi
  echo "Rejected $1 ($3)"
}
check_bad wrap 's/(offset - (cap - head))/(offset - (cap - head) + 1)/' distinct
check_bad credit 's/(true, a - n, b + n)/(true, a - n, b + n + 1)/' conserved
check_bad header 's/(2 + get_or bytes/(1 + get_or bytes/' accepted
