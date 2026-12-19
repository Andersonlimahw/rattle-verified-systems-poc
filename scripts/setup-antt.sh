#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$poc"
rev=$(cat rattle.rev)
[[ $rev =~ ^[0-9a-f]{40}$ ]] || exit 2
if [[ ! -e "$upstream" ]]; then
  git init "$upstream"
  git -C "$upstream" remote add origin https://github.com/anthropics/rattle.git
  git -C "$upstream" fetch --depth 1 origin "$rev"
  git -C "$upstream" checkout --detach "$rev"
fi
if [[ $(git -C "$upstream" rev-parse HEAD) != "$rev" ]] ||
   [[ -n $(git -C "$upstream" status --porcelain --untracked-files=no) ]]; then
  echo "Expected a clean sibling checkout of anthropics/rattle at $rev" >&2
  exit 1
fi
cd "$upstream/antt"
rustup show active-toolchain
cargo build --release -p antt -p antt-core --locked
