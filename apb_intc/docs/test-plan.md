# apb_intc test plan

The rules I1 to I9 are in [spec.md](spec.md). One test, `ir_demo_test`, runs a directed part and then random operations.

## Checks

| Check | Where | Rules | Priority | Status | Remark |
|---|---|---|---|---|---|
| `irq` equals `|(RAW & MASK)` of the model at every clock | scoreboard | I1, I3 to I6 | P0 | Done | PASS in regression 2026-12-16 |
| Every APB read returns the value of the register model (including `ID`, found by a loop from source 0) | scoreboard, `READ` lines | I1, I2, I5, I7, I8 | P0 | Done | PASS in regression 2026-12-16 |
| `PREADY` and `PSLVERR` at every clock | scoreboard, SVA `A_PREADY_ACCESS`, `A_SLVERR_UNMAPPED`, `A_NO_SLVERR_MAPPED` | I8, I9 | P0 | Done | PASS in regression 2026-12-16 |
| `irq` is never X | SVA `A_IRQ_KNOWN` | I6 | P0 | Done | PASS in regression 2026-12-16 |

## Directed scenarios

| Id | Scenario | Rules | Priority | Status | Remark |
|---|---|---|---|---|---|
| I1 | Reset values | I1 | P0 | Done | PASS in regression 2026-12-16 |
| I2 | `MASK` and `EDGE` store 8 bits, writes to `RAW`, `PEND`, `ID` have no effect, `CLEAR` reads 0, unmapped offsets 6 and 7 | I2, I8 | P0 | Done | PASS in regression 2026-12-16 |
| I3 | Level sources: one source, several, all masked | I5, I6 | P0 | Done | PASS in regression 2026-12-16 |
| I4 | Edge sources: one clock pulse is latched, clear, clear of a bit not set, a new edge and a clear in the same clock, a masked event stays latched | I3, I4 | P0 | Done | PASS in regression 2026-12-16 |
| I5 | Priority: each single source, each pair of sources | I7 | P0 | Done | PASS in regression 2026-12-16 |
| I6 | Mixed level and edge sources | I5 | P0 | Done | PASS in regression 2026-12-16 |
| I7 | Random operations: source changes, writes to every offset, reads, accesses with a change of `src` in the same clock | all | P1 | Done | PASS in regression 2026-12-16 |

## Coverage

| Group | Content |
|---|---|
| `cg_access` | register (`RAW`, `MASK`, `PEND`, `CLEAR`, `EDGE`, `ID`, unmapped) crossed with read and write |
| `cg_irq` | per source and clock: level or edge, masked or enabled, input low or high |
| `cg_prio` | winner at an `ID` read (0 to 7) crossed with one or several pending sources |
| `cg_clr` | a clear that cleared a latch, a clear with a new edge in the same clock, a clear of nothing |

## Bug injection

| BUG | File | Change | Expected to be caught by |
|---|---|---|---|
| 1 | `apb_intc_bug_mask.sv` | `irq` is `|RAW`, the mask is ignored | `irq` check, I3 (masked sources) |
| 2 | `apb_intc_bug_prio.sv` | the highest source number wins | `READ` of `ID`, I5 |

## Pass criteria

Normal run: `UVM_ERROR` 0, simulator errors (assertion failures) 0, coverage 100 percent. Bug runs: `UVM_ERROR` above 0.

## Open items

| ID | Item | Note | Priority | Status | Remark |
|---|---|---|---|---|---|
| O1 | Reset in the middle of an operation, then normal operation again | step "O1: reset with a latched edge and an active level source, then normal operation" of `ir_demo_test` | P1 | Done | PASS in regression 2026-12-22. Mutant check: `lat` without reset is caught in this step. |

Priority: P0 must, P1 should, P2 could (reset, data path and protocol rules P0, random mix P1, extra measurements P2).

Totals: 12 Done, 0 In progress, 0 Not started.
