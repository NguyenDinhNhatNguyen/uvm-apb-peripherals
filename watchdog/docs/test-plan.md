# watchdog test plan

Rule IDs refer to [spec.md](spec.md).

| ID | Rule | Check | Stimulus | Checker | Coverage |
|---|---|---|---|---|---|
| D-1 | D1 | Reset values | read all registers after reset | `wd_sb` model | `cx_reg_op` |
| D-2 | D2 | Registers store the low bits, `COUNT` is read only, enabling loads `COUNT` | writes of `FFFFFFFF`, enable and read `COUNT` | `wd_sb` | `cx_reg_op` |
| D-3 | D3 | Counting, expiry, reload, `wdt_reset` pulse, period `TIMEOUT + 1` | `TIMEOUT` 1 to 20, enable, no kick | `wd_sb` (cycle accurate and measured period) | `cp_fired` |
| D-4 | D4 | Right key reloads the counter and prevents the expiry | kicks at intervals shorter than the timeout, then stop kicking | `wd_sb` | `cp_kick` good |
| D-5 | D4 | Kick in the same clock as the expiry wins | kicks at 10 offsets from the expiry (collision count printed) | `wd_sb` | none |
| D-6 | D5 | Wrong keys set `BAD_KEY` and do not reload | keys 0x00, 0xA4, 0x5A, 0xFF, `FFFFFFA5` (low byte 0xA5 counts as a good key), with `EN` on and off | `wd_sb` | `cp_kick` bad, `cp_bad` |
| D-7 | D6 | Disabled watchdog does not count and ignores kicks | disable, wait, read `COUNT`, kick | `wd_sb` | none |
| D-8 | D7 | Write 1 clears, write 0 does nothing | clears of `FIRED` and `BAD_KEY` | `wd_sb` | `cx_reg_op` |
| D-9 | D8 | Unmapped offsets, `PREADY` | offsets 0x14, 0x18, 0x1C | `wd_sb`, SVA `A_SLVERR_UNMAPPED`, `A_NO_SLVERR_MAPPED`, `A_PREADY_ACCESS` | `cx_reg_op` unmapped |
| D-10 | all | Random mix with small values | random | all | all |

Bug injection:

| File | Bug | Expected failure |
|---|---|---|
| `dut/bugs/apb_wdt_bug_key.sv` | any value written to `KICK` reloads the counter | D-6 |
| `dut/bugs/apb_wdt_bug_timeout.sv` | the counter is loaded with `TIMEOUT + 1` | D-2, D-3 |
