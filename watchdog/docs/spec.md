# watchdog specification

This block was written for this repository (module `apb_wdt`). The specification below was written before the testbench.

A watchdog timer with an APB slave interface (zero wait states). Software has to write the key 0xA5 to the `KICK` register before the counter reaches 0. If it does not, `wdt_reset` pulses and the counter restarts.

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
| `wdt_reset` | output | 1 | One clock pulse when the watchdog expires |

## Registers

| Offset | Name | Access | Bits | Reset | Description |
|---|---|---|---|---|---|
| 0x00 | `CTRL` | RW | [0] | 0 | `EN` watchdog enable |
| 0x04 | `TIMEOUT` | RW | [15:0] | 0 | Reload value, 1 or more |
| 0x08 | `KICK` | WO | [7:0] | | Write 0xA5 to reload the counter. Reads return 0 |
| 0x0C | `COUNT` | RO | [15:0] | 0 | Current counter value |
| 0x10 | `STATUS` | RW1C | [1:0] | 0 | bit 0 `FIRED` (the watchdog expired), bit 1 `BAD_KEY` (a wrong key was written) |

Bits above the register width read as 0.

## Behavior

| Rule | Description |
|---|---|
| D1 | After reset all registers and `wdt_reset` are 0 |
| D2 | A write to `CTRL`, `TIMEOUT` stores the low bits. A write to `COUNT` has no effect. A write to `CTRL` that changes `EN` from 0 to 1 loads `COUNT` with `TIMEOUT` at that clock edge |
| D3 | While `EN = 1` before a clock edge, `COUNT` decreases by 1 at each edge. When `COUNT` is 0, `FIRED` is set, `wdt_reset` is 1 in the next clock (for one clock), and `COUNT` is reloaded with `TIMEOUT`. The time between two expirations is `TIMEOUT + 1` clocks |
| D4 | A write of 0xA5 (low 8 bits of `PWDATA`) to `KICK` while `EN = 1` reloads `COUNT` with `TIMEOUT`. A kick in the same clock as the expiry wins: there is no expiry and no `wdt_reset` |
| D5 | A write of any other value to `KICK` sets `BAD_KEY` and does not reload the counter. This happens also while `EN = 0` |
| D6 | With `EN = 0`, `COUNT` does not change, and a kick with the right key has no effect |
| D7 | A write of 1 to a bit of `STATUS` clears that bit, a write of 0 does nothing. A new event in the same clock keeps the bit set |
| D8 | An access to an offset above 0x10 sets `PSLVERR` in the access phase, a write has no effect and a read returns 0. A mapped access never sets `PSLVERR`. `PREADY` is 1 in the access phase and 0 otherwise |

`TIMEOUT = 0` is not used and not specified.
