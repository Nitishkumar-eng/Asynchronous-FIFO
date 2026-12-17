# ![Asynchronous FIFO · 6,144 ordered transfers](docs/overview.svg)

[![CI status](https://github.com/Nitishkumar-eng/Asynchronous-FIFO/actions/workflows/test.yml/badge.svg?branch=main)](https://github.com/Nitishkumar-eng/Asynchronous-FIFO/actions/workflows/test.yml) [![MIT](https://img.shields.io/badge/license-MIT-087f70)](LICENSE)

**[Which FIFO sizes have unbounded safety proofs?](formal/results.txt)**  
[CDC assumptions](#integration-limits) · [Run locally](#verification) · [Engineering portfolio](https://github.com/Nitishkumar-eng)

A dual-clock FIFO for passing ordered data between independent producer and consumer clocks. Defaults to eight 16-bit words. WIDTH must be positive and ADDR_BITS ≥ 1. Capacity is 2^ADDR_BITS.

[Formal harness](formal/) · [Proof results](#formal-verification) · [CDC limits](#integration-limits) · [Releases](https://github.com/Nitishkumar-eng/Asynchronous-FIFO/releases)

| Verification | Details |
|---|---|
| [Run locally](#verification) | `make test formal` after setup |
| Regression | 6,144 ordered transfers and unbounded safety proofs for depths 2 and 4 at one bit. |
| Scope | The default 8 × 16 case is bounded to 16 global steps. Physical CDC checks remain separate. |

```mermaid
flowchart LR
    W[Write pointer] -->|Address| M[Dual-port storage]
    M -->|Registered data| R[Read port]
    W -->|Gray code| S[Two rclk stages]
    S --> E[Empty logic]
    P[Read pointer] -->|Address| M
    P -->|Gray code| T[Two wclk stages]
    T --> F[Full logic]
```

A rising wclk accepts wdata when push is high and full is low. A rising rclk updates rdata when pop is high and empty is low. Otherwise rdata holds. Each side computes its next local flag using a synchronized copy of the remote pointer. Flags may remain asserted for several local cycles after the other side makes progress.

Binary pointers include an extra wrap bit. Only registered Gray pointers cross between domains. Equal next-read and synchronized write pointers indicate empty. Inverting the top two bits of the synchronized Gray read pointer tests for a full lap on the write side.

## Verification

Run **make test** with Icarus Verilog. A sequence-number scoreboard checks 2,048 accepted words per configuration, including coincident edges, stalled requests, pointer wraps and final drain. A watchdog catches failure to make progress.

| Depth | Write period | Read period |
|---:|---:|---:|
| 8 | 6 ns | 10 ns |
| 16 | 14 ns | 4 ns |
| 2 | 10 ns | 14 ns |

## Integration limits

Assert both active-low resets together to flush the queue. Release each synchronously to its local clock and keep traffic quiescent during reset. Independent midstream reset is unsupported. Verify dual-port memory inference for the target. Preserve the synchronizers, constrain Gray bus skew and maximum datapath delay to the receiving first stages against the faster clock period, and review CDC paths after implementation. RTL simulation cannot establish metastability reliability.

## Formal verification

Run `make formal` with Yosys 0.52 and Berkeley ABC. Set ABC to the executable name if needed. [Harness](formal/check.sv) · [Proof commands](formal/prove.sh) · [Captured results](formal/results.txt)

| Configuration | Method | Result |
|---|---|---|
| 2 × 1 bit | ABC PDR | Unbounded safety proof |
| 4 × 1 bit | ABC PDR | Unbounded safety proof |
| 4 × 1 bit | SAT witness at step 32 | Full reached, simultaneous read/write accepted, drained to empty |
| 8 × 16 bits (default) | Yosys SAT | Safety checked through 16 global steps |

The harness drives independent symbolic clock toggles. Both clocks can move together or stop indefinitely. Reset is asserted initially and released together before edges are enabled. A separate shift queue tracks every accepted word. Its occupancy must stay within capacity, full must block a write at capacity, empty must block a read at zero, and the registered read output must match the expected oldest word or hold its previous value. Conservative flags are allowed. PDR uses a two-state AIG after replacing undefined constants with zero. The witness is saved as build/cover.vcd.

The unbounded proofs apply only to the two reduced configurations. A global step may contain no clock edge. These digital safety checks do not establish liveness, analog metastability behavior, reset skew tolerance or physical CDC timing.
