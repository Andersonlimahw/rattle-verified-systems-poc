#!/usr/bin/env bash
# Explicit names make a missing proof file or an empty input fail loudly.
set -euo pipefail
core=${1:?Expected the .core.antt file from scripts/verify.sh}
case $(uname -s) in
  Linux) kernel=proved ;;
  *) kernel=new ;;
esac
names=(slot_bound distinct oldest full appended count_bound written preserves_live head_bound fifo
       conserved fits paid insolvent overflow
       accepted complete rejected header_safe payload_safe)
args=()
for name in "${names[@]}"; do
  args+=(--show "Rattle.systems.Laws.$name")
done
# Hash listings are long. Keep the summary and the names we explicitly requested.
antt-core --kernel "$kernel" --allow-native-ext nat --hashes "${args[@]}" "$core" |
  awk 'NF && !/^-- built in/ && (!/^-- content hash/ || /of the statement of "Rattle\.systems\.Laws\./)'
