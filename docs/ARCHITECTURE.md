# What the proof covers

Consider a generated patch that returns the input balances for every transfer. It conserves money perfectly. It also makes a payment service useless. Start by specifying observable outcomes for both success and failure, then ask what links that specification to the code that ships.

[Anthropic's Rattle](https://github.com/anthropics/rattle) is a research language for that second question. It couples a Rust-like systems language to [AnTT](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56/antt), a proof assistant based on Cartesian cubical type theory. The larger goal is to check code produced at scale, including by language models, while keeping the human review focused on contracts, assumptions and specifications. Both projects are unmaintained research previews.

## Two verification paths

```mermaid
flowchart TD
  S["specs/Lib.antt"] --> M["Standalone AnTT model"]
  L["proofs/Laws.antt"] --> M
  M --> A["antt check"]
  A --> O["standalone dependencies + direct core exports"]
  O --> N["antt-core new on macOS"]
  O --> P["antt-core proved on Linux"]
  S --> B["Bazel target //:systems"]
  L --> B
  R["src/*.rt and contracts"] --> B
  D["proofs/Lib.antt and default tactic"] --> B
  B -. "requires Rattle toolchain" .-> G["MIR obligations and linked verdict"]
```

**Standalone path.** The project maps the AnTT library name `Rattle` to `model/`. Its two leaf files are relative symbolic links to the very definitions and laws read by the Bazel target. This deliberately reproduces the name `Rattle.systems.specs` for imports. No compiler-generated module is faked. The standalone checker never sees the Rattle code or `proofs/Lib.antt`. The laws are universally quantified over natural numbers and lists. The `nat` extension supplies native arithmetic. Tactics such as `grind` and `omega` construct proof terms.

**Rattle path.** The Bazel rule reads the Rust-like source, its contracts and the two AnTT directories directly. The front end lowers to MIR, the intermediate language with formal semantics. Calls supply facts from their contracts. Indexing, casts and ordinary arithmetic generate proof obligations instead of inserting runtime checks. The proof generator uses ownership information and the crate's default tactic to try to close these obligations. Each `#[total]` also asks for termination and freedom from panic. The linked example specifies exit code zero. A successful standalone proof leaves the connection between the implementations and their contracts to this step.

A full build may expose open obligations. Inspect them with `bazel run //:systems.dev`, supply the missing arguments and rerun `bazel build //:systems`. Development mode and Bazel analysis alone give no verdict. Inspect any reported axioms and run the executable. Never rely on a build with proofs skipped. For a linked program without foreign code the [backend theorem](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/compiler/backend/refinement) concerns refinement down to bytes on a model of Linux and x86.

**Behavioral tests.** The bodies stay in the syntactic subset shared with Rust. A small script removes one-line contracts, ghost imports and Rattle attributes in a temporary copy, then runs Rust tests with overflow checks. These tests can catch a wrong branch or index even when the model is correct. Rust and Rattle have different semantics and toolchains. This check cannot establish refinement or memory safety of the Rattle executable.

## Trusted computing base

The TCB is everything whose failure could invalidate a conclusion even after a green check.

- **Intent.** Review the statement, definitions, preconditions and branches. A missing rejection case, overly strong premise or incorrect choice of units can survive every checker.
- **AnTT.** The front end must elaborate the intended statement. The fast kernel, serialization, native arithmetic, supporting libraries, Rust build and input artifacts matter. Each run here disables the cache and allows no axioms. The export script selects library dependencies from the pinned printer and appends the complete unfiltered project modules. Review that selection when updating the printer. Never reuse an untrusted cache. The macOS core replay uses the same kernel without the elaborator. Linux can replay terms with the slower kernel. These checks share inputs and implementation components. Upstream describes a Lean proof of a translation of the slower kernel's rules, [kept outside the repository](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/antt/docs/kernel/proved.md).
- **Rattle.** Trust extends to source lowering, contracts, logical definitions, the build system, caches, driver and bootstrap. Proof generation and the borrow checker supply evidence that AnTT checks. The self-hosted compiler binary itself links AnTT and musl and is outside the backend guarantee. Matching repeated builds helps reproducibility.
- **Execution.** The model assumes a particular processor and kernel behavior, resource availability and an environment without interference such as debugger writes. It can miss real executions. Resource exhaustion may abort a verified program. Timing, side channels and durable storage are outside these claims. Foreign calls add assumptions and change the verification boundary.

Read the [threat model and known holes](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/THREAT_MODEL.md) before interpreting any result. Treat build scripts and proof sources as trusted inputs. The parser example models arbitrary data. It does not make this toolchain suitable for hostile source code.

## Which question are you asking?

| Tool | Useful question for this example | Evidence to inspect |
| --- | --- | --- |
| [Safe Rust](https://doc.rust-lang.org/book/ch04-01-what-is-ownership.html) | Can two callers mutate the buffer through conflicting borrows? | Type and borrow checks. FIFO order and payment policy still need explicit reasoning. |
| [Kani](https://github.com/model-checking/kani) | Does any machine-sized transfer in a Rust harness overflow? | Bit-precise model checking, harness assumptions and loop unwinding bounds. |
| [Verus](https://github.com/verus-lang/verus) | Does an annotated Rust implementation meet its preconditions and postconditions? | Specifications, proof code, SMT solver results and trusted interfaces. |
| [Lean](https://lean-lang.org/doc/reference/latest/) | Does the abstract FIFO law follow for every valid capacity? | A kernel-checked theorem about the encoded model. A connection to compiled code needs its own argument. |
| [Rattle and AnTT](https://github.com/anthropics/rattle) | Do the contracts hold on MIR, and how do those guarantees carry to the target machine model? | AnTT terms plus a verified linked build under the stated assumptions. |

These are different entry points. This repository contains no comparative performance measurements or runs of Kani, Verus or Lean.
