# Three failure modes worth specifying

The functions are small transitions a reviewer can inspect. Each one has an executable example in [main](../src/main.rt), a [mathematical model](../specs/Lib.antt) and [laws](../proofs/Laws.antt). The implementation contracts still require a Rattle build.

## A telemetry queue that refuses to overwrite unread data

A collector drains samples more slowly than the sensor produces them. The collector owns a fixed array and two counters. The producer calls [push](../src/ring.rt) with a nonempty buffer, a head inside the array and a count from zero through capacity. These are caller obligations. A full queue returns the same count and leaves the array alone. A caller can track dropped samples by comparing counts. Pop returns a presence flag because a measured zero is meaningful.

Suppose the capacity is four, the head is three and two samples are live. Slots three and zero are occupied. A new sample belongs in slot one. The distance to the end is one, so subtract one from the logical offset two. On the other branch, add the offset only when it is smaller than the distance. This avoids overflowing an intermediate sum before a modulo operation.

- `slot_bound` and `distinct` show that valid logical offsets land inside storage and different offsets do not collide.
- `oldest` identifies offset zero with the physical head. `full` and `appended` specify both branches of `enqueue`. `count_bound` keeps occupancy within capacity.
- `written` and `preserves_live` use the list update operation to show that a write stores its value and leaves every earlier live sample readable. The latter quantifies over every index below the old count.
- `head_bound` and `fifo` show that advancing the head stays in range and shifts the interpretation of remaining entries by exactly one, including wraparound.

The model covers a single owner. Thread synchronization, atomic publication of the counters, sensor accuracy and the choice to drop or retry belong to the caller.

## A transfer whose two balances may sum past 64 bits

[transfer](../src/ledger.rt) uses minor units of one currency. It takes two distinct account balances and a requested amount. It returns a success flag and both next balances. With 90 and 10, moving 15 gives 75 and 25. Moving zero succeeds. A debit beyond available funds or a credit beyond the unsigned 64-bit maximum fails without changing either account.

The deposit guard compares the amount with the space left in the destination. Computing the prospective balance before the comparison could already overflow. Even summing two perfectly valid balances can overflow a register. The conservation statement uses mathematical naturals, and the Rust test oracle uses a wider integer.

- `conserved` covers every outcome. `fits` proves representability of both outputs given representable balances.
- `paid` rules out an implementation that rejects every transfer. `insolvent` and `overflow` specify the exact failure tuple, including both original balances.

Here the transition is deterministic and pure. Persistence, concurrent debits, authentication, duplicate requests, conversion and settlement need separate designs. This is an example for reasoning about code, not a financial service.

## An exact-length network datagram

[decode](../src/frame.rt) consumes a whole byte slice. The first byte counts payload bytes, the second identifies the kind and the rest is opaque. It accepts unknown kinds. There is no padding or concatenation.

| Hex input | Outcome | Reason |
| --- | --- | --- |
| empty or `00` | reject | Incomplete header |
| `00 00` | accept kind 0 | Empty payload is legal |
| `01 2a 63` | accept kind 42 | One declared byte, one available |
| `02 2a 63` | reject | Truncated payload |
| `00 2a 63` | reject | Unexpected trailing byte |

A generated parser can easily read the first byte before testing the size or allow a valid prefix to hide trailing data. The implementation checks the two-byte header before indexing or subtracting. The model uses total list lookups with default zero. An exact size equation rules out accidental success through a default.

- `accepted`, `complete` and `rejected` establish exact acceptance, the returned kind and a canonical failure tuple.
- `header_safe` and `payload_safe` put both header bytes and every declared payload offset inside the accepted input.

Bounds on accepted frames alone cannot prove safe control flow on rejected ones. That question belongs to the unexecuted MIR verification. The Rust harness also exercises short and malformed inputs. No payload interpretation, integrity check or stream reassembly is claimed.
