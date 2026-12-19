# Source from Bash. Keep toolchains and build output on the same volume as the checkout.
poc=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
upstream=$(dirname "$poc")/rattle
export CARGO_TARGET_DIR="$poc/target" CARGO_HOME="$poc/.cargo-home"
export RUSTUP_HOME="$poc/.rustup" TMPDIR="$poc/.tmp"
export CARGO_BUILD_JOBS="${CARGO_BUILD_JOBS:-3}"
export BAZELISK_HOME="$poc/.tmp/bazelisk"
export PATH="$CARGO_TARGET_DIR/release:$PATH"
mkdir -p "$TMPDIR" "$poc/antt-cache"
