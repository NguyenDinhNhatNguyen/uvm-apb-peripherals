# apb_timer test plan

Rule IDs refer to [spec.md](spec.md).

| ID | Rule | Check | Stimulus | Checker | Coverage | Priority | Status | Remark |
|---|---|---|---|---|---|---|---|---|
| W1 | T1 | Reset values | read all registers after reset | `tm_sb` model | `cx_reg_op` | P0 | Done | PASS in regression 2026-12-16 |
| W2 | T2 | Registers store the low bits, `COUNT` is read only | writes of `FFFFFFFF` to every register, write to `COUNT` | `tm_sb` | `cx_reg_op` | P0 | Done | PASS in regression 2026-12-16 |
| W3 | T3, T4, T5 | Timer counts down and reloads (period `LOAD + 1`) | `LOAD` 1 to 30, enable, read `COUNT` at many times | `tm_sb` (cycle accurate) | `cp_expired` | P0 | Done | PASS in regression 2026-12-16 |
| W4 | T4 | One-shot stops and clears `EN` | `ONESHOT` with `LOAD` 4 | `tm_sb` | `cp_oneshot` | P0 | Done | PASS in regression 2026-12-16 |
| W5 | T3 | Enabling loads `COUNT`, disabling stops it | enable, disable, enable again | `tm_sb` | none | P0 | Done | PASS in regression 2026-12-16 |
| W6 | T6 | Write 1 clears, write 0 does nothing | clears with 1 and 0 | `tm_sb` | `cx_reg_op` | P0 | Done | PASS in regression 2026-12-16 |
| W7 | T6 | A new expiry and a clear in the same clock keep `EXPIRED` | clear writes at 8 different offsets from the expiry (`LOAD` 3) | `tm_sb` (collision count printed) | none | P2 | Done | PASS in regression 2026-12-16 |
| W8 | T7 | `irq` follows `EXPIRED & IRQ_EN` | `IRQ_EN` on and off with `EXPIRED` set | `tm_sb` every clock | `cp_irq` | P0 | Done | PASS in regression 2026-12-16 |
| W9 | T8, T9 | PWM period and high time | (period, duty) = (10,0), (10,3), (10,10), (10,15), (1,1), (7,4), (2,1) | `tm_sb` cycle model and the measured widths | `cp_duty_kind` | P2 | Done | PASS in regression 2026-12-16 |
| W10 | T8 | PWM changes on the fly and stops | change `DUTY`, `PERIOD`, clear `PWM_EN` while running | `tm_sb` | none | P0 | Done | PASS in regression 2026-12-16 |
| W11 | T10 | Unmapped offsets, `PREADY` | offsets 0x18, 0x1C | `tm_sb`, SVA `A_SLVERR_UNMAPPED`, `A_NO_SLVERR_MAPPED`, `A_PREADY_ACCESS` | `cx_reg_op` unmapped | P0 | Done | PASS in regression 2026-12-16 |
| W12 | all | Random mix of reads, writes and waits with small values | random | all | all | P1 | Done | PASS in regression 2026-12-16 |
| W13 | T4 | `LOAD` 0 in periodic and one-shot mode | `LOAD = 0`, `EN = 1`, both modes | `tm_sb` | none | P1 | Done | PASS in regression 2026-12-22 |
| W14 | T10 | Back-to-back APB transfers, also while the timer runs | writes and reads with `idle = 0` | `tm_sb`, SVA `A_PREADY_ACCESS` | none | P1 | Done | PASS in regression 2026-12-22 |

The measured widths of W9: while the configuration does not change between two edges of `pwm_out`, the high time must be `DUTY` (when `DUTY < PERIOD`) and the distance between two rising edges must be `PERIOD`.

Bug injection:

| File | Bug | Expected failure |
|---|---|---|
| `dut/bugs/apb_timer_bug_duty.sv` | `pwm_out` is high while the counter is below or equal to `DUTY` | W9, W10 |
| `dut/bugs/apb_timer_bug_clear.sv` | `EXPIRED` cannot be cleared by software | W6, W7, W8 |

## Open items

| ID | Item | Note | Priority | Status | Remark |
|---|---|---|---|---|---|
| O1 | Reset in the middle of an operation, then normal operation again | step "O1: reset while the timer and the PWM run, then the same configuration again" of `tm_demo_test` | P1 | Done | PASS in regression 2026-12-22. Mutant check: `count` without reset is caught in this step. |

Priority: P0 must, P1 should, P2 could (reset, data path and protocol rules P0, random mix P1, extra measurements P2).

Totals: 15 Done, 0 In progress, 0 Not started.
