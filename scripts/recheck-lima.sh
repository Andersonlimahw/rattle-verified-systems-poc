#!/usr/bin/env bash
# Send only fresh checker artifacts and the replay script to an already running Lima guest.
# See docs/VALIDATION.md for the guest setup. No home directory mount is needed.
set -euo pipefail
cd "$(dirname "$0")/.."
core=${1:?Pass the .core.antt file printed by scripts/verify.sh}
[[ -f $core && $core == *.core.antt ]] || exit 2
guest=${2:-proof}
run_guest() { limactl shell --workdir /tmp "$guest" bash -ec "$1"; }
dest=$(run_guest 'mktemp -d /tmp/replay.XXXXXXXX')
[[ $dest =~ ^/tmp/replay\.[a-zA-Z0-9]+$ ]] || exit 2
run_guest "cat > $dest/systems.core.antt" < "$core"
run_guest 'export PATH="$HOME/antt/target/release:$PATH"; bash -s -- '"$dest/systems.core.antt" < scripts/recheck.sh
