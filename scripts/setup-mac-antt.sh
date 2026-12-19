#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $(uname -s) == Darwin ]] || { echo "Expected macOS" >&2; exit 2; }
scripts/setup-antt.sh
scripts/verify.sh
