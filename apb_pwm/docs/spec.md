# apb_pwm specification

This block was written for this repository. The specification below was written before the testbench.

A 4 channel PWM controlled through an APB slave. The channels share one period. Each channel has its own duty and polarity. The period and duty registers are shadowed: a write is used from the start of the next PWM cycle.

## Ports

| Name | Direction | Width | Description |
|---|---|---|---|
| `PCLK` | input | 1 | Clock |
| `PRESETn` | input | 1 | Asynchronous reset, active low |
| `PADDR` | input | 5 | Byte address, bits [4:2] select the register |
| `PSEL`, `PENABLE`, `PWRITE` | input | 1 | APB control |
| `PWDATA` | input | 32 | Write data |
| `PRDATA` | output | 32 | Read data |
| `PREADY` | output | 1 | 1 in the access phase, no wait states |
| `PSLVERR` | output | 1 | 1 in the access phase of an unmapped address |
| `pwm` | output | 4 | PWM outputs |

## Registers

| Offset | Name | Access | Reset | Description |
|---|---|---|---|---|
| 0x00 | `CTRL` | RW | 0 | Bit 0 `EN` (enable), bits 4:1 `POL` (1 = output of channel 0 to 3 inverted). Other bits read 0 |
| 0x04 | `PERIOD` | RW | 0 | Bits 15:0. The PWM cycle lasts `PERIOD` + 1 clocks |
| 0x08 | `DUTY0` | RW | 0 | Bits 15:0, high time of channel 0 in clocks |
| 0x0C | `DUTY1` | RW | 0 | Same for channel 1 |
| 0x10 | `DUTY2` | RW | 0 | Same for channel 2 |
| 0x14 | `DUTY3` | RW | 0 | Same for channel 3 |

Offsets 0x18 and above are not mapped. Address bits [1:0] are ignored. A read returns the value last written (the register value, not the active value).

## Behavior

| Rule | Description |
|---|---|
| P1 | `PREADY` = `PSEL` and `PENABLE`. `PSLVERR` = `PREADY` and an unmapped offset. A write to an unmapped offset changes nothing and a read returns 0 |
| P2 | After reset all registers are 0 and `pwm` is 0 |
| P3 | `EN` = 0: the PWM counter is 0, the active period and duties follow the registers (one clock behind), and channel i outputs `POL[i]` |
| P4 | `EN` = 1: a counter runs from 0 to the active period and starts again. Channel i is `POL[i]` inverted while the counter is below the active duty of channel i, and `POL[i]` otherwise. So the high time (before the polarity) is the active duty in clocks, a duty of 0 gives a constant low, a duty of the active period + 1 or more gives a constant high |
| P5 | The active period and duties are loaded from the registers at the clock where the counter is at the active period (the first clock of the next cycle uses the new values). While `EN` = 0 they are loaded at every clock |
| P6 | `POL` and `EN` act at once, without shadowing. Setting `EN` to 1 starts the counter at 0 in the next clock, with the active values that were loaded while `EN` was 0 (a write to a register in the same clock as the write that sets `EN` is used from the second cycle) |

The reset is asynchronous on `PRESETn`. The value of `PRDATA` outside the access phase is not specified.
