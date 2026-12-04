# apb_pwm test plan

The rules P1 to P6 are in [spec.md](spec.md). One test, `pw_demo_test`, runs a directed part and then random operations. The testbench drives APB writes, reads and waits. The scoreboard advances a model of the registers, the counter and the active values one step per clock and compares `pwm`, `PREADY`, `PSLVERR` and every read at every clock.

## Checks

| Check | Where | Rules |
|---|---|---|
| `pwm` equals the model at every clock (period, duty, polarity, enable, shadowing) | scoreboard, `CLOCK` lines | P2 to P6 |
| `PRDATA` of every read equals the register model | scoreboard | P1, P2 |
| `PREADY` and `PSLVERR` | scoreboard, SVA `A_PREADY_ACCESS`, `A_SLVERR_UNMAPPED`, `A_NO_SLVERR_MAPPED` | P1 |
| No X on `pwm` after the reset | SVA `A_PWM_KNOWN` | P2 |

## Directed scenarios

| Id | Scenario | Rules |
|---|---|---|
| P1 | Reset values: read the six registers | P2 |
| P2 | Write and read back every register | P1 |
| P3 | Enable with period 7 and duties 0, 1, 3, 7, 8 and 20 on the four channels, several cycles | P4 |
| P4 | Each polarity bit, alone and together, while enabled and disabled | P3, P4, P6 |
| P5 | Change the duty and the period in the middle of a cycle: the new value is used from the next cycle | P5 |
| P6 | Disable in the middle of a cycle, change registers, enable again | P3, P6 |
| P7 | Period 0 and period 1 | P4 |
| P8 | Unmapped offsets 6 and 7, write and read | P1 |
| P9 | Random writes, reads and waits with small periods | all |

## Coverage

| Group | Content |
|---|---|
| `cg_acc` | register offset (six registers and unmapped) crossed with read or write, and a write of `PERIOD` or `DUTY` while enabled and in the middle of a cycle |
| `cg_cyc` | at the start of every cycle and for every channel: duty class (zero, partial, equal to the period, full), polarity, period class (1 clock, 2 to 4 clocks, 5 clocks or more) |

## Bug injection

| BUG | File | Change | Expected to be caught by |
|---|---|---|---|
| 1 | `apb_pwm_bug_duty.sv` | the high time is the duty plus one clock | `CLOCK` check after P3 |
| 2 | `apb_pwm_bug_shadow.sv` | a write of a `DUTY` register is used at once, not at the next cycle | `CLOCK` check after P5 |

## Pass criteria

Normal run: `UVM_ERROR` 0, simulator errors (assertion failures) 0, coverage 100 percent. Bug runs: `UVM_ERROR` above 0.
