# apb_timer specification

This block was written for this repository. The specification below was written before the testbench.

A 16 bit down-counting timer with a periodic or one-shot interrupt, and a PWM generator, with an APB slave interface (zero wait states).

## Ports

| Name | Direction | Width | Description |
|---|---|---|---|
| `PCLK` | input | 1 | APB clock |
| `PRESETn` | input | 1 | Asynchronous reset, active low |
| `PADDR` | input | 5 | Byte address, bits [1:0] are ignored |
| `PSEL`, `PENABLE`, `PWRITE` | input | 1 | APB control |
| `PWDATA` | input | 32 | Write data |
| `PRDATA` | output | 32 | Read data, valid in the access phase |
| `PREADY` | output | 1 | High in the access phase |
| `PSLVERR` | output | 1 | High in the access phase of an unmapped address |
| `irq` | output | 1 | Interrupt |
| `pwm_out` | output | 1 | PWM output |

## Registers

| Offset | Name | Access | Bits | Reset | Description |
|---|---|---|---|---|---|
| 0x00 | `LOAD` | RW | [15:0] | 0 | Reload value of the counter |
| 0x04 | `CTRL` | RW | [3:0] | 0 | bit 0 `EN` timer enable, bit 1 `IRQ_EN`, bit 2 `PWM_EN`, bit 3 `ONESHOT` |
| 0x08 | `COUNT` | RO | [15:0] | 0 | Current counter value |
| 0x0C | `STATUS` | RW1C | [0] | 0 | bit 0 `EXPIRED` |
| 0x10 | `PERIOD` | RW | [15:0] | 0 | PWM period in clocks, 1 or more |
| 0x14 | `DUTY` | RW | [15:0] | 0 | PWM high time in clocks |

Bits above the register width read as 0.

## Behavior

| Rule | Description |
|---|---|
| T1 | After reset all registers, `irq` and `pwm_out` are 0 |
| T2 | A write in the access phase to `LOAD`, `CTRL`, `PERIOD` or `DUTY` stores the low bits at the clock edge. A write to `COUNT` has no effect |
| T3 | A write to `CTRL` that changes `EN` from 0 to 1 loads `COUNT` with `LOAD` at that clock edge |
| T4 | While `EN = 1` before a clock edge: if `COUNT` is not 0 it decreases by 1. If `COUNT` is 0, `EXPIRED` is set, and `COUNT` is reloaded with `LOAD` (periodic), or when `ONESHOT = 1`, `EN` is cleared and `COUNT` stays 0. A write to `CTRL` in the same clock has priority over the clearing of `EN` |
| T5 | The period of the timer is `LOAD + 1` clocks. `LOAD` of 1 or more is used in the tests. A change of `LOAD` while the timer runs takes effect at the next reload |
| T6 | A write of 1 to `STATUS[0]` clears `EXPIRED`, a write of 0 does nothing. When the timer sets `EXPIRED` in the same clock, the bit stays set |
| T7 | `irq = EXPIRED & IRQ_EN` |
| T8 | With `PWM_EN = 1` an internal counter runs from 0 to `PERIOD - 1` and wraps. `pwm_out = 1` while this counter is below `DUTY`. With `PWM_EN = 0` the internal counter is 0 and `pwm_out = 0` |
| T9 | `DUTY = 0` gives a constant low. `DUTY >= PERIOD` gives a constant high while `PWM_EN = 1` |
| T10 | An access to an offset above 0x14 sets `PSLVERR` in the access phase, a write has no effect and a read returns 0. A mapped access never sets `PSLVERR`. `PREADY` is 1 in the access phase and 0 otherwise |

`PERIOD = 0` is not used and not specified.
