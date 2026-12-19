#!/usr/bin/env bash
# Compile the Rust-compatible subset as an extra behavioral test, never as a verdict.
set -euo pipefail
source "$(dirname "$0")/env.sh"
export RUSTUP_TOOLCHAIN=nightly-2026-08-15
cd "$(dirname "$0")/.."
mkdir -p target
dir=$(mktemp -d "$PWD/target/bodies.XXXXXXXX")
for module in main ledger ring frame; do
  sed -E '/^#!\[targets\(/d; /^#\[total\]$/d; /^ghost \{.*\};$/d; /^    (requires|ensures) .*\}$/d; s/^fn main\(/fn smoke(/' \
    "src/$module.rt" > "$dir/$module.rs"
done
cat tests/bodies.rs >> "$dir/main.rs"
rustc --edition=2024 --test -C overflow-checks=yes "$dir/main.rs" -o "$dir/test"
"$dir/test" --test-threads=1
