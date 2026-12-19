# Rattle verified systems PoC

What would catch a queue that overwrites unread samples, a transfer that creates money, or a parser that reads a short header? This lab puts three small [Rattle](https://github.com/anthropics/rattle) implementations next to the mathematical statements a reviewer can challenge.

**Measured result.** On Apple Silicon, AnTT accepted 7 definitions and 20 laws without holes. The macOS and Linux ARM64 core checkers each accepted 1,129 items from the same export, with no axioms reported for any of the 20 laws. Three deliberately broken models failed at the intended laws. [Inspect the results](docs/VALIDATION.md).

**Verification boundary.** The standalone AnTT laws describe the models shared with the Rattle contracts. Checking them does not verify the implementations. The full Rattle build and its linked verdict are pending on x86-64 Linux. Treat this as a research exercise. Upstream warns against deployment and verification of hostile code.

| Example | Contract under review | Source |
| --- | --- | --- |
| Telemetry ring | Preserve unread samples across wraparound and refuse a full write | [ring.rt](src/ring.rt) |
| Ledger | Accept exactly affordable, representable transfers and conserve the total | [ledger.rt](src/ledger.rt) |
| Datagram | Return the kind only for an exact length match | [frame.rt](src/frame.rt) |

Read the [use cases and worked examples](docs/USE_CASES.md), [architecture and trust assumptions](docs/ARCHITECTURE.md) and [validation record](docs/VALIDATION.md). The shortest review is [specifications](specs/Lib.antt) → [laws](proofs/Laws.antt) → [linked example](src/main.rt).

## Run on Apple Silicon

Install Git, rustup and the Xcode command line tools first. Use a trusted, writable parent directory with space for two checkouts. The script fetches the [pinned upstream revision](rattle.rev) into a sibling named `rattle` if missing. Keep symlinks intact. A fresh profile and compiler build may take several minutes.

```bash
git clone https://github.com/Andersonlimahw/rattle-verified-systems-poc.git
cd rattle-verified-systems-poc
./scripts/setup-mac-antt.sh
./scripts/test-bodies.sh
./scripts/test-mutations.sh
```

The setup script builds both checkers with the upstream Rust nightly, runs `antt check --no-cache` and replays the terms through `antt-core --kernel new`. The slower kernel requires Linux. [Replay the same core file in Lima](docs/VALIDATION.md) to exercise it on a Mac. No shell profile changes are needed.

For another check, run `./scripts/verify.sh`. For an interactive Bash session, run the following in the project root. The script prints the absolute path of the export.

```bash
source scripts/env.sh
antt check --no-cache -j 2 model
./scripts/verify.sh | tee .tmp/check.txt
core=$(sed -n 's/^Core file: //p' .tmp/check.txt)
antt-core --kernel new --allow-native-ext nat --show Rattle.systems.Laws.conserved "$core"
```

The test harness uses the same pinned nightly as the build. It compiles temporary Rust copies of the function bodies, with the contracts removed. Negative tests alter only temporary copies of the specs. Build artifacts stay in `target/`, `antt-cache/`, `.tmp/`, `.cargo-home/` and `.rustup/`. The model requires no network service or API key.

## Linux paths

**AnTT only.** With Git, rustup and a C toolchain, run `./scripts/setup-antt.sh` then `./scripts/verify.sh`. On Linux the second command selects the proved kernel.

**Full Rattle.** Use a dedicated x86-64 Linux machine with AVX2, network access, 32 GiB RAM and space for the source, both toolchains and Bazel caches. Install Git, rustup, GCC, Bash 4.4+, GNU coreutils 8.31+ and Bazelisk as `bazel`. The [upstream build guide](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/README.md) estimates four to six hours on 12 cores for bootstrap. Use your own trusted checkout. The compiler bootstrap rewrites its own stage directories. The script requires explicit opt-in to that work.

```bash
./scripts/setup-linux-x86_64.sh --bootstrap
```

If the pinned checkout already has a trusted `rattle/build/rattle` inside it, omit the flag. The script checks the model, builds the compiler if needed, runs `bazel build //:systems` and executes the smoke example. The expected exit status is zero. It uses a sibling `.rattle-bazel/` cache. Do not treat a successful setup, query or analysis as a verified build.

**Container recipe for that same host.** The image includes build prerequisites. The expensive work runs at container startup. Keep the named container to inspect intermediate results. The recipe has not been run here.

```bash
docker build -t systems-lab .
docker run --name systems-proof --memory=32g systems-lab --bootstrap
```

An emulated image does not provision the missing RAM or guarantee CPU features. Do not attempt the full build on the 18 GiB Mac used for this lab.
