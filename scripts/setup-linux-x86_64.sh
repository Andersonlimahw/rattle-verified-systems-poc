#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$poc"
fail() { echo "$*" >&2; exit 2; }
[[ $(uname -sm) == 'Linux x86_64' ]] || fail 'Expected an x86-64 Linux host'
grep -qw avx2 /proc/cpuinfo || fail 'AVX2 unavailable'
command -v bazel >/dev/null || fail 'Install Bazelisk as bazel'
command -v gcc >/dev/null || fail 'Install gcc'
command -v rustup >/dev/null || fail 'Install rustup'
# Allow for kernel reservations on a 32 GiB machine. Check cgroup v2 as well.
memory=$(awk '/MemTotal/ {print $2 * 1024}' OFMT='%.0f' /proc/meminfo)
if [[ -r /sys/fs/cgroup/memory.max ]]; then
  limit=$(cat /sys/fs/cgroup/memory.max)
  if [[ $limit != max ]] && (( limit < memory )); then memory=$limit; fi
fi
if [[ ! -x "$upstream/rattle/build/rattle" ]]; then
  [[ ${1:-} == --bootstrap ]] || fail 'No compiler. Read README before passing --bootstrap (4-6 hours).'
  (( memory >= 31 * 1024 ** 3 )) || fail 'Provision 32 GiB for bootstrap'
else
  (( memory >= 15 * 1024 ** 3 )) || fail 'Provision 16 GiB for the build'
fi
scripts/setup-antt.sh
scripts/verify.sh
if [[ ! -x "$upstream/rattle/build/rattle" ]]; then
  (cd "$upstream/antt" && rustup target add x86_64-unknown-linux-musl)
  (cd "$upstream/rattle" && ./bootstrap.sh)
fi
bazel --output_user_root="$(dirname "$poc")/.rattle-bazel" build //:systems
./bazel-bin/systems
