# watchdog test plan

Rule IDs refer to [spec.md](spec.md).

| ID | Rule | Check | Stimulus | Checker | Coverage | Priority | Status | Remark |
|---|---|---|---|---|---|---|---|---|
| D-1 | D1 | Reset values | read all registers after reset | `wd_sb` model | `cx_reg_op` | P0 | Done | PASS in regression 2026-12-16 |
| D-2 | D2 | Registers store the low bits, `COUNT` is read only, enabling loads `COUNT` | writes of `FFFFFFFF`, enable and read `COUNT` | `wd_sb` | `cx_reg_op` | P0 | Done | PASS in regression 2026-12-16 |
| D-3 | D3 | Counting, expiry, reload, `wdt_reset` pulse, period `TIMEOUT + 1` | `TIMEOUT` 1 to 20, enable, no kick | `wd_sb` (cycle accurate and measured period) | `cp_fired` | P2 | Done | PASS in regression 2026-12-16 |
| D-4 | D4 | Right key reloads the counter and prevents the expiry | kicks at intervals shorter than the timeout, then stop kicking | `wd_sb` | `cp_kick` good | P0 | Done | PASS in regression 2026-12-16 |
| D-5 | D4 | Kick in the same clock as the expiry wins | kicks at 10 offsets from the expiry (collision count printed) | `wd_sb` | none | P2 | Done | PASS in regression 2026-12-16 |
| D-6 | D5 | Wrong keys set `BAD_KEY` and do not reload | keys 0x00, 0xA4, 0x5A, 0xFF, `FFFFFFA5` (low byte 0xA5 counts as a good key), with `EN` on and off | `wd_sb` | `cp_kick` bad, `cp_bad` | P0 | Done | PASS in regression 2026-12-16 |
| D-7 | D6 | Disabled watchdog does not count and ignores kicks | disable, wait, read `COUNT`, kick | `wd_sb` | none | P0 | Done | PASS in regression 2026-12-16 |
| D-8 | D7 | Write 1 clears, write 0 does nothing | clears of `FIRED` and `BAD_KEY` | `wd_sb` | `cx_reg_op` | P0 | Done | PASS in regression 2026-12-16 |
| D-9 | D8 | Unmapped offsets, `PREADY` | offsets 0x14, 0x18, 0x1C | `wd_sb`, SVA `A_SLVERR_UNMAPPED`, `A_NO_SLVERR_MAPPED`, `A_PREADY_ACCESS` | `cx_reg_op` unmapped | P0 | Done | PASS in regression 2026-12-16 |
| D-10 | all | Random mix with small values | random | all | all | P1 | Done | PASS in regression 2026-12-16 |
| D-11 | D8 | Back-to-back APB transfers, no idle clock between them | writes and reads with `idle = 0` | `wd_sb`, SVA `A_PREADY_ACCESS` | none | P1 | Done | PASS in regression 2026-12-22 |

Bug injection:

| File | Bug | Expected failure |
|---|---|---|
| `dut/bugs/apb_wdt_bug_key.sv` | any value written to `KICK` reloads the counter | D-6 |
| `dut/bugs/apb_wdt_bug_timeout.sv` | the counter is loaded with `TIMEOUT + 1` | D-2, D-3 |

## Open items

| ID | Item | Note | Priority | Status | Remark |
|---|---|---|---|---|---|
| O1 | Reset in the middle of an operation, then normal operation again | step "O1: reset while the watchdog runs with both flags set, then the same configuration again" of `wd_demo_test` | P1 | Done | PASS in regression 2026-12-22. Mutant check: `bad_key` without reset is caught in this step. |

Priority: P0 must, P1 should, P2 could (reset, data path and protocol rules P0, random mix P1, extra measurements P2).

Totals: 12 Done, 0 In progress, 0 Not started.
