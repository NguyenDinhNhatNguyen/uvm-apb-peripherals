# apb_gpio test plan

Rule IDs refer to [spec.md](spec.md).

| ID | Rule | Check | Stimulus | Checker | Coverage | Priority | Status | Remark |
|---|---|---|---|---|---|---|---|---|
| G1 | R1 | Reset values | read all registers after reset | `gp_sb` model | `cp_reg x cp_op` | P0 | Done | PASS in regression 2026-12-16 |
| G2 | R2 | Registers store the low 8 bits | walking 1, 00, FF, AA, 55, and `FFFFFFFF` (upper bits read 0) | `gp_sb` | `cp_reg x cp_op` | P0 | Done | PASS in regression 2026-12-16 |
| G3 | R3 | `gpio_out` and `gpio_oe` follow the registers | writes to `DATA_OUT`, `DIR` | `gp_sb` pin check every clock | none | P0 | Done | PASS in regression 2026-12-16 |
| G4 | R4 | `DATA_IN` shows the pins after 2 clocks, write has no effect | reads 0 to 3 clocks after a pin change (new value), reads in the same clock as a pin change (`OP_PINRD`, the access is sampled 2 clocks later and must still show the old value), write to `DATA_IN` | `gp_sb` | `cp_pins` | P0 | Done | PASS in regression 2026-12-16 |
| G5 | R5 | Rising edge sets `INT_STATUS` only when enabled | edges with `INT_EN` on and off | `gp_sb` | `cp_irq` | P0 | Done | PASS in regression 2026-12-16 |
| G6 | R6 | Write 1 clears, write 0 does nothing | clears with 1 and 0 | `gp_sb` | `cx_reg_op` | P0 | Done | PASS in regression 2026-12-16 |
| G7 | R6 | Clear and new edge in the same clock keep the bit set | pin edge followed by a clear write with gaps 0 to 5 clocks | `gp_sb` (count of such collisions is printed) | none | P2 | Done | PASS in regression 2026-12-16 |
| G8 | R7 | `irq` is the OR of `INT_STATUS` | all interrupt tests | `gp_sb` pin check every clock | `cp_irq` | P0 | Done | PASS in regression 2026-12-16 |
| G9 | R8 | Unmapped offsets give `PSLVERR`, no write effect, read 0 | offsets 0x14, 0x18, 0x1C | `gp_sb`, SVA `A_SLVERR_UNMAPPED`, `A_NO_SLVERR_MAPPED` | `cp_reg` unmapped | P0 | Done | PASS in regression 2026-12-16 |
| G10 | R9 | `PREADY` timing | all accesses | `gp_sb`, SVA `A_PREADY_ACCESS` | none | P0 | Done | PASS in regression 2026-12-16 |
| G11 | all | Random mix of reads, writes, pin toggles, waits | random ops | `gp_sb` | all | P1 | Done | PASS in regression 2026-12-16 |
| G12 | R9 | Back-to-back APB transfers, no idle clock between them | writes and reads with `idle = 0` | `gp_sb`, SVA `A_PREADY_ACCESS` | none | P1 | Done | PASS in regression 2026-12-22 |
| O1 | R1 | Reset in the middle of an operation, then normal operation again | O1: reset with registers set and an interrupt pending, then normal operation | `gp_sb` | none | P1 | Done | PASS in regression 2026-12-22. Mutant check: `status` without reset is caught in this step. |

Bug injection:

| File | Bug | Expected failure |
|---|---|---|
| `dut/bugs/apb_gpio_bug_w1c.sv` | `INT_STATUS` is cleared by writing 0 instead of 1 | G6, G7, G8 |
| `dut/bugs/apb_gpio_bug_sync.sv` | only one synchronizer flip-flop on the `DATA_IN` path | G4 |

Priority: P0 must, P1 should, P2 could (reset, data path and protocol rules P0, random mix P1, extra measurements P2).

Totals: 13 Done, 0 In progress, 0 Not started.
