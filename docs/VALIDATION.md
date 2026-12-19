# Validation record

The source for both checkers was [3237c1496bb7566637d2bacf51c67d8c984d4e56](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56). Run from the PoC directory, with that checkout beside it. The proof checks run with `--no-cache`. The build tools use private, local caches. Do not share a cache between mutually untrusted jobs.

## Native build

macOS 27.2.1, Apple Silicon, 18 GiB RAM. The local Rust toolchain is selected by upstream's `antt/rust-toolchain.toml`. Rustup, Cargo downloads and build outputs for this project live inside the checkout. No global default changed.

```bash
source scripts/env.sh
(cd ../rattle/antt && rustc -V && cargo -V)
(cd ../rattle/antt && cargo build --release -p antt -p antt-core --locked)
```

```text
rustc 1.99.0-nightly (d453bdd8f 2026-08-14)
cargo 1.99.0-nightly (eb98b54bc 2026-08-11)
    Finished `release` profile [optimized] target(s) in 20m 44s
```

## From source to two kernel checks

The pinned AnTT CLI reports version 0.0.0. The native build can check the project from scratch. On Darwin its cache loader cannot open `/proc/self/exe` to read a build ID. The normal check warned that it wrote no cache. Pointing the core checker at that empty directory failed with `antt-core: the inputs hold no item`.

The [verification script](../scripts/verify.sh) therefore uses core **text** on both platforms. With the nightly installed, run the following from the project root in Bash.

```bash
set -euo pipefail
source scripts/env.sh
antt fmt --check model/Lib.antt model/systems.antt specs/Lib.antt proofs/Laws.antt proofs/Lib.antt
./scripts/verify.sh | tee .tmp/check.txt
core=$(sed -n 's/^Core file: //p' .tmp/check.txt)
shasum -a 256 "$core"
```

1. `antt check --no-cache -j 2 model` checks the entire project. No holes, interfaces or extra axioms are allowed.
2. `antt print --no-cache -j 2 --standalone model/systems/Laws.antt` emits the dependency closure. The [core checker](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/antt/docs/core-checker.md) already supplies `Prim`. Directly rechecking that dump failed with `DuplicateDefinition` on `Prim.Native.Nat.ℕ`. The script retains only whole `std` and `native` declaration blocks in order. This step depends on the printer format at the pinned revision.
3. It appends the untouched output of `antt print --no-cache -j 2 model/systems/specs.antt` and `antt print --no-cache -j 2 model/systems/Laws.antt`. Both kernels must still accept the resulting terms. The printer warns that ordinary `antt check` on a core file lacks native extensions. We use `antt-core` with explicit `nat` support instead.
4. [recheck.sh](../scripts/recheck.sh) runs `antt-core --kernel new --allow-native-ext nat --hashes` on Darwin and substitutes `--kernel proved` on Linux. It passes all 20 names via repeated `--show` flags before the file, so a missing theorem fails the run. It filters built-in markers and dependency hash lines for readability. The hashes shown are of statements, not a digest of their dependencies.

Both runs exited zero. The SHA-256 of `systems.core.antt` was `380f34b6224bb2e0618f532bee8e9a216be7c5a784be3824e2d53bf1798e0db0` on the host and the guest. A second invocation via `./scripts/setup-mac-antt.sh` produced the same file digest. The 20 statement hashes matched across both checks. Each reported `axioms: none` for all 20. The 1,129 checked items include dependencies and internal definitions, not 1,129 project theorems. See the [native transcript](evidence/native.txt) and [Linux transcript](evidence/linux.txt) for the names, hashes, native extension use and results. The local output path is omitted.

```text
model/systems/specs.antt: 7 declaration(s) admitted, 0 rejected, 0 with holes
model/systems/Laws.antt: 20 declaration(s) admitted, 0 rejected, 0 with holes
antt-project.json: 1 library checked together: 4 module(s), 27 declaration(s) admitted, 0 not, in 0.75 s
```

Selected lines from the two runs follow.

```text
kernel: new
checked: 1129 items
native extensions enabled: nat; items that took an answer from native code: 102
passed

kernel: proved
checked: 1129 items
native extensions enabled: nat; items that took an answer from native code: 125
passed
```

## Lima replay on the same physical Mac

An explicit attempt to run the default kernel natively exited 2 with this diagnostic.

```text
antt-core: the proved kernel runs on Linux alone; use --kernel new
```

The local guest used Lima 2.2.0, VZ, Ubuntu 24.04.4 LTS, Linux 6.8.0-134-generic, aarch64, two CPUs, 4 GiB RAM and a 13 GiB virtual disk. This is enough for a separate core checker. It is far below the Rattle compiler bootstrap requirements.

Reproduce in Bash. The example assumes a new guest and a complete upstream checkout. The VM home sits beside the two repositories. Lima may cache a downloaded base image separately on the host. No host directory is mounted in the guest.

```bash
export LIMA_HOME="$(cd .. && pwd)/.rattle-lima"
limactl start --tty=false --vm-type=vz --name=proof --cpus=2 --memory=4 --disk=13 --mount-none --containerd=none --rosetta=false template:ubuntu-24.04
git -C ../rattle archive "$(cat rattle.rev)" antt/{crates,kernels,tools/agda2antt,Cargo.toml,Cargo.lock,rust-toolchain.toml,third_party,lib} |
  limactl shell --workdir /tmp proof bash -c 'cd "$HOME" && tar xf -'
limactl shell --workdir /tmp proof bash -ec '
  cd "$HOME/antt"
  sudo apt-get update -qq
  sudo DEBIAN_FRONTEND=noninteractive apt-get install --no-install-recommends -y gcc libc6-dev make curl ca-certificates
  curl -fsSLO https://static.rust-lang.org/rustup/dist/aarch64-unknown-linux-gnu/rustup-init
  curl -fsSLO https://static.rust-lang.org/rustup/dist/aarch64-unknown-linux-gnu/rustup-init.sha256
  sha256sum -c rustup-init.sha256
  chmod +x rustup-init
  ./rustup-init -y --default-toolchain none --no-modify-path
  source "$HOME/.cargo/env"
  cargo build --release --locked -p antt-core -j 2
'
```

The initial archive lacked the symlink targets in `antt/third_party`. Cargo reported E0583. Adding that directory and `antt/lib` from the same revision fixed the build. The combined command above includes them. The successful guest build ended with ``Finished `release` profile [optimized] target(s) in 2m 06s``.

On subsequent runs, start the existing guest with `limactl start proof` using the same `LIMA_HOME`. In the Bash session above, send the exported file to the running guest. The script streams the file to a private temporary directory and runs the same recheck script there.

```bash
export LIMA_HOME="$(cd .. && pwd)/.rattle-lima"
./scripts/recheck-lima.sh "$core"
limactl stop proof
```

## Negative checks

`./scripts/test-mutations.sh` introduced a one-slot wrap error, an extra unit of credit and a one-byte header in separate copies. The script checks for exit 1 and a `NoProofFound` diagnostic naming the expected law. A syntax error or a missing mount will not satisfy the test.

```text
Rejected wrap (distinct)
Rejected credit (conserved)
Rejected header (accepted)
```

## Build graph

A local Bazelisk 1.31.0 binary with a checked release digest selected Bazel 9.3.1. With `BAZELISK_HOME` on the external drive, the analysis below ran on macOS. Keep Bazel's output root outside the project. The first query with a repository cache inside it was refused.

```bash
curl -fsSL -o .tmp/bazel https://github.com/bazelbuild/bazelisk/releases/download/v1.31.0/bazelisk-darwin-arm64
echo 'c3e737c6728970d967a9b0a06d1314fe1b829224f13ffc2360b9b97dae8db0d8  .tmp/bazel' | shasum -a 256 -c -
chmod +x .tmp/bazel
.tmp/bazel --batch --output_user_root="$(cd .. && pwd)/.rattle-bazel" --host_jvm_args=-Xmx512m query //:systems
.tmp/bazel --batch --output_user_root="$(cd .. && pwd)/.rattle-bazel" --host_jvm_args=-Xmx512m build --nobuild --jobs=2 //:systems
```

The query printed `//:systems`. The analysis reported the following.

```text
INFO: Analyzed target //:systems (174 packages loaded, 8311 targets configured).
INFO: Found 1 target...
INFO: Elapsed time: 62.814s, Critical Path: 0.00s
INFO: 0 processes.
INFO: Build completed successfully, 0 total actions
```

Zero actions means the target graph resolved. Neither the compiler nor the prover for the Rattle source ran. The existing Colima profiles were stopped aarch64 guests with 8 and 2 GiB configured. No x86-64 guest was started or measured for AVX2 support. The host alone has less than the recommended bootstrap memory. The Linux setup guard refused Darwin with status 2. The Docker recipe, Linux x86-64 bootstrap, contract discharge and executable remain untested.

## Executable cross-checks

`./scripts/test-bodies.sh` compiled the four contract-stripped modules with the pinned Rust nightly and overflow checks enabled. The ring test covers all 11,968 triples of capacity (1 through 32), head and occupancy including full, then drains each queue. The ledger test checks 343 triples against checked addition and subtraction, with a 128-bit sum oracle. The parser test covers the empty input plus all 256 length bytes, three kinds and input sizes 1 through 258, for 198,145 calls.

```text

running 4 tests
test every_length_octet_at_and_around_all_sizes ... ok
test every_small_ring_state ... ok
test ledger_against_checked_arithmetic ... ok
test linked_example ... ok

test result: ok. 4 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.02s

```
