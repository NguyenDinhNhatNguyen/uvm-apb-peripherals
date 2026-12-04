# apb_intc specification

This block was written for this repository. The specification below was written before the testbench.

An interrupt controller with 8 sources and an APB slave interface (zero wait states). Each source is level sensitive or edge sensitive. A mask register enables the sources, `irq` is the OR of the enabled ones. A fixed priority gives the number of the most urgent pending source.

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
| `src` | input | 8 | Interrupt sources, active high. Changes only after a clock edge |
| `irq` | output | 1 | Interrupt to the CPU |

## Registers

| Offset | Name | Access | Bits | Reset | Description |
|---|---|---|---|---|---|
| 0x00 | `RAW` | RO | [7:0] | 0 | Bit i is the level of `src[i]` for a level source, the latched event of source i for an edge source |
| 0x04 | `MASK` | RW | [7:0] | 0 | Bit i = 1 enables source i |
| 0x08 | `PEND` | RO | [7:0] | 0 | `RAW & MASK` |
| 0x0C | `CLEAR` | WO | [7:0] | - | Writing 1 to bit i clears the latched event of source i. Reads as 0 |
| 0x10 | `EDGE` | RW | [7:0] | 0 | Bit i = 1: source i is edge sensitive (rising edge). 0: level sensitive (high) |
| 0x14 | `ID` | RO | [3:0] | 0 | Bits [2:0] number of the pending source with the lowest number, bit 3 valid (any source pending). Bits [2:0] are 0 when bit 3 is 0 |

Bits above the register width read as 0.

## Behavior

| Rule | Description |
|---|---|
| I1 | After reset `MASK`, `EDGE`, the event latches, the previous value of `src` (used to find edges) and so `irq` are 0. A source that is high at reset gives an event at the first clock after reset |
| I2 | A write in the access phase to `MASK` or `EDGE` stores the low 8 bits at the clock edge. A write to `RAW`, `PEND` or `ID` has no effect |
| I3 | The event latch of source i is set at a clock edge where `src[i]` is 1 and was 0 at the previous clock edge. It is set for every source, whatever the value of `EDGE` |
| I4 | A write of 1 to `CLEAR[i]` clears the latch i at the clock edge. A write of 0 does nothing. If a new event of the same source happens at the same edge, the latch stays set |
| I5 | `RAW[i]` is the latch i if `EDGE[i] = 1`, and `src[i]` if `EDGE[i] = 0`. `CLEAR` clears the latch of every source, but the latch is visible only for an edge source, so for a level source `CLEAR` has no visible effect |
| I6 | `PEND = RAW & MASK`. `irq = |PEND`. `irq` follows `src` of the same clock for level sources (a combinational path) |
| I7 | `ID[3]` is 1 when `PEND != 0`, and `ID[2:0]` is the index of the lowest set bit of `PEND` (source 0 has the highest priority) |
| I8 | An access to an offset above 0x14 sets `PSLVERR` in the access phase, a write has no effect and a read returns 0. A mapped access never sets `PSLVERR` |
| I9 | `PREADY` is 1 in the access phase and 0 otherwise |

The reset is not applied again after the start of the run in the tests.
