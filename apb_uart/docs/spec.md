# apb_uart specification

This block was written for this repository. The register map below was agreed before the RTL was written. The rules were written with the RTL, before the testbench.

A UART with an APB3 slave interface, 8-deep TX and RX FIFOs, 5 to 8 data bits, optional even or odd parity, 1 or 2 stop bits, a programmable bit time and an interrupt.

## Ports

| Name | Direction | Width | Description |
|---|---|---|---|
| `PCLK` | input | 1 | APB clock, also the UART bit clock |
| `PRESETn` | input | 1 | Asynchronous reset, active low |
| `PADDR` | input | 5 | Byte address, bits [1:0] are ignored |
| `PSEL`, `PENABLE`, `PWRITE` | input | 1 | APB control |
| `PWDATA` | input | 32 | Write data |
| `PRDATA` | output | 32 | Read data, valid in the access phase |
| `PREADY` | output | 1 | High in the access phase (no wait state) |
| `PSLVERR` | output | 1 | High in the access phase of an unmapped offset |
| `rx` | input | 1 | Serial input, asynchronous to `PCLK`, idle high |
| `tx` | output | 1 | Serial output, idle high |
| `irq` | output | 1 | Interrupt, active high |

## Registers

| Offset | Name | Access | Bits | Reset | Description |
|---|---|---|---|---|---|
| 0x00 | `DATA` | W: push TX FIFO, R: pop RX FIFO | [7:0] | - | A write when the TX FIFO is full is dropped and sets `ISR.tx_ovf`. A read when the RX FIFO is empty returns 0 |
| 0x04 | `STATUS` | RO | [4:0] | 0x05 | [0] tx_empty, [1] tx_full, [2] rx_empty, [3] rx_full, [4] tx_busy |
| 0x08 | `CTRL` | RW | [6:0] | 0x0C | [0] tx_en, [1] rx_en, [3:2] data bits (0 = 5 to 3 = 8), [5:4] parity (0 none, 1 even, 2 odd, 3 none), [6] two stop bits |
| 0x0C | `BAUD` | RW | [15:0] | 0x0010 | `PCLK` cycles per bit. Values below 4 are not supported (not checked by the RTL) |
| 0x10 | `IER` | RW | [5:0] | 0x00 | Interrupt enable, one bit per `ISR` bit |
| 0x14 | `ISR` | [1:0] RO level, [5:2] W1C sticky | [5:0] | 0x02 | [0] rx_not_empty, [1] tx_empty, [2] parity_err, [3] frame_err, [4] rx_overrun, [5] tx_ovf |

Unused bits read as 0. `tx_empty` in `STATUS` and `ISR` means the TX FIFO is empty. A frame can still be on the line, `tx_busy` shows that.

## Behavior

| Rule | Description |
|---|---|
| R1 | `PREADY` is 1 in the access phase. An access to 0x18 or 0x1C sets `PSLVERR`, a write has no effect and a read returns 0. A mapped access never sets `PSLVERR`. Only `PADDR[4:0]` is decoded |
| R2 | After reset the registers hold the reset values of the table, both FIFOs are empty, `tx` is high and `irq` is 0 |
| R3 | A write to `CTRL`, `BAUD` or `IER` stores the bits of the table. A write to `STATUS` or to `ISR[1:0]` has no effect |
| R4 | A TX frame is: start bit 0, the data bits LSB first, the parity bit when enabled (even: the data bits and the parity bit hold an even number of 1s, odd: an odd number), then 1 or 2 stop bits at 1. Every bit lasts `BAUD` clocks. The format is taken from `CTRL` when the byte leaves the TX FIFO |
| R5 | A byte leaves the TX FIFO only when `tx_en` is 1 and no frame is on the line. A frame in progress ends normally when `tx_en` is cleared |
| R6 | A `DATA` write when the TX FIFO holds 8 bytes is dropped and sets `tx_ovf` |
| R7 | RX: `rx` goes through 2 flip-flops. When `rx_en` is 1 and the line is low, the start bit is checked again half a bit later, a high level there is ignored as a glitch. The data, parity and first stop bit are then sampled every `BAUD` clocks. The format is taken from `CTRL` at the start bit. After the first stop bit the line must be high before a new start bit is accepted. The byte goes to the RX FIFO even when it has a parity or frame error |
| R8 | A wrong parity bit sets `parity_err`. A 0 in the first stop bit sets `frame_err`. A second stop bit is not checked |
| R9 | A byte received when the RX FIFO holds 8 bytes is dropped and sets `rx_overrun` |
| R10 | A `DATA` read pops the RX FIFO and returns its oldest byte, or 0 when it is empty |
| R11 | Writing 1 to `ISR[5:2]` clears that bit, writing 0 does nothing. When a clear and a new event for the same bit happen in the same clock, the bit stays set |
| R12 | `irq = |(ISR & IER)` |
| R13 | `tx` is high when no frame is sent and during reset |
| R14 | `STATUS` shows the FIFO levels and `tx_busy` at the time of the read |

Not supported: flow control (RTS/CTS), break detection, FIFO thresholds, a change of `CTRL` or `BAUD` during a frame (the result is undefined).
