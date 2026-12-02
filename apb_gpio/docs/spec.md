# apb_gpio specification

This block was written for this repository. The specification below was written before the testbench.

An 8 bit GPIO with an APB slave interface, per pin direction control and a rising edge interrupt.

## Ports

| Name | Direction | Width | Description |
|---|---|---|---|
| `PCLK` | input | 1 | APB clock |
| `PRESETn` | input | 1 | Asynchronous reset, active low |
| `PADDR` | input | 5 | Byte address, bits [1:0] are ignored |
| `PSEL`, `PENABLE`, `PWRITE` | input | 1 | APB control |
| `PWDATA` | input | 32 | Write data |
| `PRDATA` | output | 32 | Read data, valid in the access phase |
| `PREADY` | output | 1 | High in the access phase (no wait state) |
| `PSLVERR` | output | 1 | High in the access phase of an unmapped address |
| `gpio_in` | input | 8 | Pins, asynchronous to `PCLK` |
| `gpio_out` | output | 8 | Output data |
| `gpio_oe` | output | 8 | Output enable (1 = output) |
| `irq` | output | 1 | Interrupt |

## Registers

| Offset | Name | Access | Bits | Reset | Description |
|---|---|---|---|---|---|
| 0x00 | `DATA_OUT` | RW | [7:0] | 0 | Value driven on `gpio_out` |
| 0x04 | `DIR` | RW | [7:0] | 0 | Direction, 1 = output. Drives `gpio_oe` |
| 0x08 | `DATA_IN` | RO | [7:0] | 0 | `gpio_in` after 2 synchronizer flip-flops |
| 0x0C | `INT_EN` | RW | [7:0] | 0 | Interrupt enable per pin |
| 0x10 | `INT_STATUS` | RW1C | [7:0] | 0 | Pending rising edge interrupts |

Bits [31:8] of every register read as 0.

## Behavior

| Rule | Description |
|---|---|
| R1 | After reset all registers are 0, `gpio_out`, `gpio_oe` and `irq` are 0 |
| R2 | A write in the access phase (`PSEL`, `PENABLE`, `PWRITE` all 1) to `DATA_OUT`, `DIR` or `INT_EN` stores `PWDATA[7:0]` at the clock edge |
| R3 | `gpio_out` equals `DATA_OUT` and `gpio_oe` equals `DIR` |
| R4 | A read of `DATA_IN` returns `gpio_in` delayed by 2 clocks. A write to `DATA_IN` has no effect |
| R5 | A rising edge of the synchronized `gpio_in[i]` sets `INT_STATUS[i]` when `INT_EN[i]` is 1. The bit is set one clock after the synchronized value rises |
| R6 | A write of 1 to `INT_STATUS[i]` clears the bit, a write of 0 does nothing. When a clear and a new edge for the same bit happen in the same clock, the bit stays set |
| R7 | `irq` is 1 when any bit of `INT_STATUS` is 1 |
| R8 | An access to an offset above 0x10 sets `PSLVERR` in the access phase, a write has no effect and a read returns 0. A mapped access never sets `PSLVERR` |
| R9 | `PREADY` is 1 in the access phase and 0 otherwise |
