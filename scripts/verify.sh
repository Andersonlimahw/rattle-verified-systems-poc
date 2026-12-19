#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$poc"
export ANTT_CACHE_DIR
ANTT_CACHE_DIR=$(mktemp -d "$poc/antt-cache/check.XXXXXXXX")
core="$ANTT_CACHE_DIR/systems.core.antt"
antt check --no-cache -j 2 model

# macOS has no /proc/self/exe, so AnTT cannot write .oantt there. Use the
# same textual export everywhere. The core checker already defines Prim.
# In this pinned printer, paragraphs are declarations and the first quoted
# name is the declared item. Keep the library dependencies in their given
# order. Append both project modules directly, without any text filtering.
dump() { antt print --no-cache -j 2 "$@"; }
dump --standalone model/systems/Laws.antt > "$ANTT_CACHE_DIR/standalone.txt"
LC_ALL=C awk -v RS='' -F'"' '
  $2 ~ /^(std|native)\./ { print $0 "\n"; next }
  $2 !~ /^(Prim|Rattle\.systems)\./ { exit 1 }
' "$ANTT_CACHE_DIR/standalone.txt" > "$core"
dump model/systems/specs.antt >> "$core"
dump model/systems/Laws.antt >> "$core"
scripts/recheck.sh "$core"
echo "Core file: $core"
